"""Run the Cypher test corpus on Relate (native, WASM) and, optionally, Neo4j.

  uv run corpus/run.py cases                 every finding case (corpus/cases/*.toml)
  uv run corpus/run.py cases 4.5 5.5         cases whose id starts with these
  uv run corpus/run.py aoc 2019 2020/23      AoC days on YOUR inputs, checked against YOUR accepted answers
  options: --engines native,wasm,neo4j (default native,wasm)  --mem 1500 (MB)  --timeout 300 (s)  --inputs DIR

Cases carry their expected rows. AoC days: the test is solutions/<year>/dayNN.cypher; its data is your puzzle input
(inputs/<year>/dayNN.txt) and its expectation the answers adventofcode.com accepted from you (inputs/<year>/answers.json,
read from the puzzle pages). Missing ones are fetched with AOC_SESSION (.env or environment). Inputs and answers stay
on your machine; this prints verdicts and times only.

Neo4j (optional): NEO4J_URL / NEO4J_USER / NEO4J_PASSWORD / NEO4J_DB; the database is EMPTIED before every run.
Each engine runs in its own process, killed past --mem MB of RSS or --timeout seconds.
"""
import base64, json, math, os, pathlib, re, subprocess, sys, time, tomllib, urllib.error, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
CORPUS = ROOT / "corpus"
sys.path.insert(0, str(ROOT))
import aoc  # noqa: E402  (split_statements, header_params, header_preview; sets the native hop cap)

ENGINES = ("native", "wasm")


# ---------------------------------------------------------------- engines

def env():
    e = dict(os.environ)
    f = ROOT / ".env"
    if f.exists():
        for line in f.read_text().splitlines():
            if "=" in line and not line.startswith("#"):
                k, v = line.split("=", 1)
                e.setdefault(k.strip(), v.strip())
    return e


def rss_mb(pid):
    """RSS of a process and its children, in MB (macOS / Linux ps)."""
    pids, total = [str(pid)], 0
    while pids:
        p = pids.pop()
        out = subprocess.run(["ps", "-o", "rss=", "-p", p], capture_output=True, text=True).stdout.strip()
        total += int(out or 0)
        kids = subprocess.run(["pgrep", "-P", p], capture_output=True, text=True).stdout.split()
        pids += kids
    return total // 1024


def run_process(cmd, job, mem, timeout, defaults=True):
    penv = dict(os.environ)
    if defaults:  # finding cases see Relate's own defaults, not aoc.py's raised hop cap
        penv.pop("RELATE_MAX_TRAVERSAL_DEPTH", None)
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                            cwd=ROOT, env=penv)
    proc.stdin.write(json.dumps(job)); proc.stdin.close()
    start, peak, killed = time.time(), 0, None
    while proc.poll() is None:
        peak = max(peak, rss_mb(proc.pid))
        if peak > mem:
            killed = f"KILLED at {peak} MB"
        elif time.time() - start > timeout:
            killed = f"TIMEOUT after {timeout} s"
        if killed:
            proc.kill(); proc.wait()
            break
        time.sleep(0.1)
    wall = round(time.time() - start, 2)
    if killed:
        return {"killed": killed, "peak_mb": peak, "wall": wall}
    out, err = proc.stdout.read(), proc.stderr.read()
    try:
        res = json.loads(out)
    except json.JSONDecodeError:
        res = {"results": [{"error": f"CRASH: {(err or out).strip()[-400:]}"}]}
    res |= {"peak_mb": peak, "wall": wall}
    return res


class Neo4j:
    def __init__(self, e):
        self.url, self.db = e["NEO4J_URL"].rstrip("/"), e.get("NEO4J_DB", "neo4j")
        self.auth = "Basic " + base64.b64encode(f"{e['NEO4J_USER']}:{e['NEO4J_PASSWORD']}".encode()).decode()

    def q(self, stmt, params=None, timeout=300):
        req = urllib.request.Request(f"{self.url}/db/{self.db}/query/v2",
                                     data=json.dumps({"statement": stmt, "parameters": params or {}}).encode(),
                                     headers={"Content-Type": "application/json", "Accept": "application/json",
                                              "Authorization": self.auth})
        try:
            body = json.loads(urllib.request.urlopen(req, timeout=timeout).read())
        except urllib.error.HTTPError as e:
            body = json.loads(e.read() or b"{}")
        if body.get("errors"):
            err = body["errors"][0]
            return {"error": f"{err.get('code', '')}: {err.get('message', '')}".strip()}
        d = body["data"]
        return {"rows": [dict(zip(d["fields"], v)) for v in d["values"]]}

    def reset(self):
        """Empty the scratch database: constraints, indexes, then data."""
        for kind in ("CONSTRAINT", "INDEX"):
            res = self.q(("SHOW INDEXES YIELD name, type WHERE type <> 'LOOKUP'" if kind == "INDEX"
                          else "SHOW CONSTRAINTS YIELD name") + " RETURN name")
            if "error" in res:
                raise RuntimeError(f"neo4j reset: {res['error']}")
            names = res["rows"]
            for r in names:
                self.q(f"DROP {kind} `{r['name']}` IF EXISTS")
        self.q("MATCH (n) CALL (n) { DETACH DELETE n } IN TRANSACTIONS OF 10000 ROWS")

    def terminate_others(self):
        self.q("SHOW TRANSACTIONS YIELD transactionId, currentQuery, database "
               "WHERE database = $db AND NOT currentQuery STARTS WITH 'SHOW TRANSACTIONS' "
               "TERMINATE TRANSACTIONS transactionId", {"db": self.db})

    def run(self, job, timeout):
        self.reset()
        out, start = [], time.time()
        for stmt in job["statements"]:
            t = time.time()
            try:
                res = self.q(stmt, job.get("params"), timeout=max(1, timeout - (t - start)))
            except (TimeoutError, urllib.error.URLError) as e:
                self.terminate_others()
                return {"killed": f"TIMEOUT after {timeout} s ({e})", "wall": round(time.time() - start, 2)}
            res["secs"] = round(time.time() - t, 3)
            out.append(res)
            if "error" in res:
                break
        self.reset()
        return {"results": out, "wall": round(time.time() - start, 2), "peak_mb": None}


def make_runners(names, mem, timeout, defaults=True):
    e, runners = env(), {}
    for n in names:
        if n == "native":
            runners[n] = lambda job: run_process([sys.executable, str(CORPUS / "engines/native.py")], job, mem,
                                                 timeout, defaults)
        elif n == "wasm":
            runners[n] = lambda job: run_process(["node", str(CORPUS / "engines/wasm.mjs")], job, mem, timeout)
        elif n == "neo4j":
            if "NEO4J_URL" not in e:
                sys.exit("neo4j: set NEO4J_URL / NEO4J_USER / NEO4J_PASSWORD / NEO4J_DB (a scratch database)")
            neo = Neo4j(e)
            runners[n] = lambda job, neo=neo: neo.run(job, timeout)
    return runners


# ---------------------------------------------------------------- comparing

def same(a, b):
    if isinstance(a, bool) or isinstance(b, bool):
        return a is b or a == b
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        if isinstance(a, int) and isinstance(b, int):
            return a == b
        return math.isclose(a, b, rel_tol=1e-9, abs_tol=1e-12) or (math.isnan(a) and math.isnan(b))
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(same(x, y) for x, y in zip(a, b))
    if isinstance(a, dict) and isinstance(b, dict):
        return a.keys() == b.keys() and all(same(a[k], b[k]) for k in a)
    return a == b


def same_rows(a, b, ordered):
    if ordered:
        return same(a, b)
    key = lambda r: json.dumps(r, sort_keys=True, default=str)  # noqa: E731
    return same(sorted(a, key=key), sorted(b, key=key))


def last(res):
    """The last statement's outcome: ('rows', rows) | ('error', msg) | ('killed', msg)."""
    if "killed" in res:
        return "killed", res["killed"]
    r = res["results"][-1] if res.get("results") else {"error": "no statement"}
    return ("error", r["error"]) if "error" in r else ("rows", r["rows"])


# ---------------------------------------------------------------- finding cases

def load_cases(prefixes):
    cases = []
    for f in sorted((CORPUS / "cases").glob("*.toml")):
        c = tomllib.loads(f.read_text())
        c["file"] = f.name
        if not prefixes or any(c["id"].startswith(p) for p in prefixes):
            cases.append(c)
    return cases


def verdict(case, res):
    exp = case.get("expect", {})
    what, val = last(res)
    if what == "killed":
        return ("MEM" if val.startswith("KILLED") else "TIMEOUT"), val
    if "error" in exp:
        ok = what == "error" and exp["error"].lower() in val.lower()
        return ("PASS" if ok else "FAIL"), (val if what == "error" else f"no error, rows {json.dumps(val)[:200]}")
    if what == "error":
        return "ERROR", val
    if "rows" not in exp and "max_seconds" not in exp and "max_mb" not in exp:
        return "RAN", "rows " + json.dumps(val, default=str)[:400]  # no expectation yet: show the rows to write one
    if "rows" in exp and not same_rows(val, exp["rows"], case.get("ordered", False)):
        return "FAIL", f"got {json.dumps(val, default=str)[:200]}"
    secs = res["results"][-1].get("secs", 0)
    if exp.get("max_seconds") and secs > exp["max_seconds"]:
        return "SLOW", f"{secs} s > {exp['max_seconds']} s"
    if exp.get("max_mb") and res.get("peak_mb") and res["peak_mb"] > exp["max_mb"]:
        return "MEM", f"{res['peak_mb']} MB > {exp['max_mb']} MB"
    return "PASS", f"{secs} s" + (f", {res['peak_mb']} MB" if res.get("peak_mb") else "")


def run_cases(prefixes, runners):
    tally = {}
    for case in load_cases(prefixes):
        job = {"statements": [*case.get("setup", []), case["query"]], "params": case.get("params", {}),
               "preview": case.get("preview") or None}
        cells = []
        for name, fn in runners.items():
            v, detail = verdict(case, fn(job))
            tally[v] = tally.get(v, 0) + 1
            was = case.get("known", {}).get(name)
            ver = case.get("known", {}).get("relate", "1.5.0")
            changed = f"  << was {was} on Relate {ver}" if was and was != v and name != "neo4j" else ""
            if changed:
                tally["changed"] = tally.get("changed", 0) + 1
            cells.append(f"{name}={v}" + (f" ({detail[:160]})" if detail else "") + changed)
        print(f"{case['id']}  [{case.get('owner', 'relate')}/{case.get('kind', 'result')}]\n    " + "\n    ".join(cells),
              flush=True)
    print("total:", ", ".join(f"{k} {v}" for k, v in sorted(tally.items())))


# ---------------------------------------------------------------- AoC days

def aoc_session(e):
    return e.get("AOC_SESSION")


def aoc_get(url, e):
    req = urllib.request.Request(url, headers={"Cookie": f"session={aoc_session(e)}",
                                               "User-Agent": "github.com/halftermeyer/AoC-2026 corpus/run.py"})
    time.sleep(1)  # be gentle with adventofcode.com
    return urllib.request.urlopen(req).read().decode()


def aoc_data(y, d, inputs_dir, e):
    """Your input and your accepted answers, fetched once from adventofcode.com if missing."""
    inp, af = inputs_dir / str(y) / f"day{d:02d}.txt", inputs_dir / str(y) / "answers.json"
    known = json.loads(af.read_text()) if af.exists() else {}
    if (not inp.exists() or str(d) not in known) and not aoc_session(e):
        return None, None
    if not inp.exists():
        inp.parent.mkdir(parents=True, exist_ok=True)
        inp.write_text(aoc_get(f"https://adventofcode.com/{y}/day/{d}/input", e))
    if str(d) not in known:
        known[str(d)] = re.findall(r"Your puzzle answer was <code>(.*?)</code>",
                                   aoc_get(f"https://adventofcode.com/{y}/day/{d}", e))
        af.write_text(json.dumps(known, indent=1))
    return inp, known[str(d)]


def answers(res):
    """part1 / part2: the last value seen in a first row, per column (as tools/check_all.py reads them)."""
    found = {}
    for r in res.get("results", []):
        for row in r.get("rows", [])[:1]:
            for k in ("part1", "part2"):
                if k in row:
                    found[k] = row[k]
    return found


def run_aoc(targets, inputs_dir, runners):
    e, tally = env(), {}
    conn = aoc.relate.connect(":memory:")  # only to evaluate the header parameter maps
    for f in sorted((ROOT / "solutions").glob("*/day*.cypher")):
        m = re.fullmatch(r"day(\d+)\.cypher", f.name)
        if not m:
            continue
        y, d = int(f.parent.name), int(m.group(1))
        if targets and not any(t == str(y) or t == f"{y}/{d}" for t in targets):
            continue
        inp, accepted = aoc_data(y, d, inputs_dir, e)
        if inp is None:
            print(f"{y}/{d:02d}  skipped: no input or answers (set AOC_SESSION to fetch yours)")
            continue
        if not accepted:
            print(f"{y}/{d:02d}  skipped: no accepted answer on adventofcode.com yet")
            continue
        src = f.read_text()
        params = {"data": inp.read_text().rstrip("\n")} | aoc.header_params(conn, src, "params")
        params |= {k: None for k in set(re.findall(r"\$([A-Za-z_]\w*)", src)) if k not in params}
        job = {"statements": aoc.split_statements(src), "params": params, "preview": aoc.header_preview(src)}
        cells = []
        for name, fn in runners.items():
            res = fn(job)
            what, val = last(res)
            if what == "killed":
                v = "MEM" if val.startswith("KILLED") else "TIMEOUT"
            elif what == "error":
                v = "ERROR"
            else:
                got = answers(res)
                v = "PASS" if all(str(got.get(f"part{i + 1}")) == str(a) for i, a in enumerate(accepted)) else "FAIL"
            tally[v] = tally.get(v, 0) + 1
            # no values: they are computed from a private input
            note = re.sub(r"-?\d[\d.e+-]*", "#", val)[:160] if what in ("error", "killed") else ""
            cells.append(f"{name}={v} {res.get('wall')} s" + (f" {res['peak_mb']} MB" if res.get("peak_mb") else "")
                         + (f" ({note})" if note else ""))
        print(f"{y}/{d:02d}  " + "  ".join(cells), flush=True)
    print("total:", ", ".join(f"{k} {v}" for k, v in sorted(tally.items())))


# ---------------------------------------------------------------- main

def main():
    args = sys.argv[1:]

    def opt(name, default):
        if name in args:
            i = args.index(name); v = args[i + 1]; del args[i:i + 2]; return v
        return default
    engines = opt("--engines", ",".join(ENGINES)).split(",")
    mem, timeout = int(opt("--mem", "1500")), int(opt("--timeout", "300"))
    inputs_dir = pathlib.Path(opt("--inputs", str(ROOT / "inputs")))
    if not args or args[0] not in ("cases", "aoc"):
        sys.exit(__doc__)
    runners = make_runners(engines, mem, timeout, defaults=args[0] == "cases")
    if args[0] == "cases":
        run_cases(args[1:], runners)
    else:
        run_aoc(args[1:], inputs_dir, runners)


if __name__ == "__main__":
    main()
