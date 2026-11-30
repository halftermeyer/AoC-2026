"""Check every day of a year on your real inputs against the answers AoC accepted from you.
  uv run tools/check_all.py 2025 [days...] [--engines native,wasm]
Answers are read once from the puzzle pages (needs AOC_SESSION in .env) and cached in
inputs/<year>/answers.json. Engines: native = aoc.py (Python), wasm = tools/wasm_run.mjs (Node)."""
import json, pathlib, re, subprocess, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).parent.parent
TIMEOUT = 1200


def session():
    for l in (ROOT / ".env").read_text().splitlines():
        if l.startswith("AOC_SESSION="):
            return l.split("=", 1)[1].strip()


def answers(year, days):
    cache = ROOT / "inputs" / str(year) / "answers.json"
    known = json.loads(cache.read_text()) if cache.exists() else {}
    for d in days:
        if str(d) in known:
            continue
        req = urllib.request.Request(f"https://adventofcode.com/{year}/day/{d}", headers={
            "Cookie": f"session={session()}", "User-Agent": "github.com/halftermeyer/AoC-2026 check_all.py"})
        html = urllib.request.urlopen(req).read().decode()
        known[str(d)] = re.findall(r"Your puzzle answer was <code>(.*?)</code>", html)
        time.sleep(1)
    cache.write_text(json.dumps(known, indent=1))
    return known


def parse(out):
    found = {}
    for k, v in re.findall(r'"?(part[12])"?\s*[=:]\s*"?([^\s",}\]\x1b]+)', re.sub(r"\x1b\[[0-9;]*m", "", out)):
        found[k] = v  # the last statement reporting a part wins
    return found


def run(engine, year, day):
    cmd = (["uv", "run", "aoc.py", str(year), str(day)] if engine == "native"
           else ["node", "tools/wasm_run.mjs", str(year), str(day)])
    t = time.time()
    try:
        p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=TIMEOUT)
        out = p.stdout + p.stderr
        err = next((l.strip()[:140] for l in out.splitlines() if "ERROR" in l or "TRAP" in l), None)
    except subprocess.TimeoutExpired as e:
        out, err = (e.stdout or b"").decode() if isinstance(e.stdout, bytes) else (e.stdout or ""), f"timeout {TIMEOUT}s"
    return parse(out), err, time.time() - t


def main():
    args = sys.argv[1:]
    engines = ["native", "wasm"]
    if "--engines" in args:
        i = args.index("--engines"); engines = args[i + 1].split(","); del args[i:i + 2]
    year = int(args[0])
    days = [int(a) for a in args[1:]] or list(range(1, 13))
    want = answers(year, days)
    jobs = [(e, d) for d in days for e in engines]
    with ThreadPoolExecutor(4) as ex:
        results = dict(zip(jobs, ex.map(lambda j: run(j[0], year, j[1]), jobs)))
    print(f"{'day':>3} {'engine':7} {'part1':10} {'part2':10} {'time':>7}  notes")
    for d in days:
        exp = want.get(str(d), [])
        for e in engines:
            got, err, secs = results[(e, d)]
            cells = []
            for k, x in zip(("part1", "part2"), exp + [None] * (2 - len(exp))):
                g = got.get(k)
                cells.append("-" if x is None and g is None else "n/a" if x is None
                             else "OK" if g == x else "MISSING" if g is None else "WRONG")
            notes = err or "; ".join(f"{k} got {got.get(k)} want {x}" for k, x, c in
                                     zip(("part1", "part2"), exp, cells) if c == "WRONG")
            print(f"{d:>3} {e:7} {cells[0]:10} {cells[1]:10} {secs:6.1f}s  {notes}", flush=True)


if __name__ == "__main__":
    main()
