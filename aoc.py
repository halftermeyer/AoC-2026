"""Advent of Code in pure Cypher, on Relate (embedded, no server).

  uv run aoc.py 1                 run 2026 day 1 on inputs/2026/day01.txt
  uv run aoc.py 1 -e              ... on the example (solutions/2026/examples/day01.txt)
  uv run aoc.py 1 -e 2            ... on a second example (solutions/2026/examples/day01-2.txt)
  uv run aoc.py 2025 8 -e         run a 2025 day
  uv run aoc.py 1 --db .db/d01    keep the graph on disk (inspect it with `relate -d .db/d01`)
  uv run aoc.py 2 -v local-callables   run an exploratory variant (solutions/2026/day02.local-callables.cypher)
  uv run aoc.py new 3             scaffold solutions/2026/day03.cypher + empty example
  uv run aoc.py fetch 3           download your input (needs AOC_SESSION in .env)

A day file is plain Cypher. Statements end with `;` at the end of a line.
`$data` is the puzzle input (trailing newline stripped). Optional header lines:
  // @params         {iter: 1000}   extra parameters (Cypher map literal) for the real input
  // @example-params {iter: 10}     extra parameters for the example
  // @example2-params {...}         extra parameters for example 2 (examples/dayNN-2.txt)
  // @preview local-callables        Relate preview features this file needs (comma-separated)
  // @relate 1.5.0                  the only Relate version this file runs on (its previews are gone later)
Variants (dayNN.<name>.cypher) are exploratory alternatives: other models, preview features.
Each statement's rows are printed; columns named part1 / part2 are highlighted.
"""
import argparse, os, pathlib, re, sys, time, urllib.request

os.environ.setdefault("RELATE_MAX_TRAVERSAL_DEPTH", "2000")  # default cap is 500 hops
import relate  # noqa: E402

ROOT = pathlib.Path(__file__).parent
DEFAULT_YEAR = 2026
TEMPLATE = """// Advent of Code {year} - Day {day}
// https://adventofcode.com/{year}/day/{day}
// $data = puzzle input. Statements end with ';' at end of line.
// @example-params {{}}
// @params {{}}

CYPHER 25
LET lines = [l IN split($data, '\\n') WHERE l <> '']
RETURN size(lines) AS part1;
"""


def paths(year, day, variant=None):
    sol = ROOT / "solutions" / str(year)
    return (sol / f"day{day:02d}{'.' + variant if variant else ''}.cypher",
            sol / "examples" / f"day{day:02d}.txt",
            ROOT / "inputs" / str(year) / f"day{day:02d}.txt")


def split_statements(src):
    return [s.strip() for s in re.split(r";[ \t]*$", src, flags=re.M)
            if re.sub(r"//[^\n]*", "", s).strip()]


def header_params(conn, src, key):
    m = re.search(rf"^//\s*@{key}\s+(\{{.*\}})\s*$", src, flags=re.M)
    return conn.execute(f"RETURN {m.group(1)} AS m").fetchone()["m"] if m else {}


def header_preview(src):
    m = re.search(r"^//\s*@preview\s+([\w,\s-]+?)\s*$", src, flags=re.M)
    return ",".join(x.strip() for x in m.group(1).split(",") if x.strip()) if m else None


def run(year, day, example, db, timeout, variant=None):
    code, ex, inp = paths(year, day, variant)
    if not code.exists():
        sys.exit(f"missing {code.relative_to(ROOT)}")
    if example and example > 1:
        ex = ex.with_name(f"{ex.stem}-{example}.txt")
    data_file = ex if example else inp
    if not data_file.exists():
        sys.exit(f"missing {data_file.relative_to(ROOT)}"
                 + ("" if example else f"  (try: uv run aoc.py fetch {day})"))
    src = code.read_text()
    need = re.search(r"^//\s*@relate\s+(\d+\.\d+\.\d+)\s*$", src, flags=re.M)
    if need and need.group(1) != relate.__version__:
        sys.exit(f"{code.name} needs Relate {need.group(1)} (installed: {relate.__version__})")
    preview = header_preview(src)
    conn = relate.connect(db or ":memory:", preview=preview)
    if timeout:
        conn.statement_timeout = timeout
    params = {"data": data_file.read_text().rstrip("\n")}
    params |= header_params(conn, src, ("example-params" if example == 1 else f"example{example}-params")
                            if example else "params")
    # a parameter the code uses but nobody set is bound to null (a solution can coalesce it)
    params |= {k: None for k in re.findall(r"\$([A-Za-z_]\w*)", src) if k not in params}
    print(f"== {year} day {day}{' (' + variant + ')' if variant else ''} on {data_file.relative_to(ROOT)}"
          + (f"  [preview: {preview}]" if preview else ""))
    total = time.time()
    for i, stmt in enumerate(split_statements(src), 1):
        t = time.time()
        try:
            rows = conn.execute(stmt, params).fetchall()
        except Exception as e:
            print(f"[{i}] ERROR {type(e).__name__}: {e}\n--- statement ---\n{stmt}")
            sys.exit(1)
        dt = time.time() - t
        answers = {k: v for r in rows[:1] for k, v in dict(r).items() if k in ("part1", "part2")}
        if answers:
            print(f"[{i}] {dt:6.2f}s  " + "  ".join(f"\033[1;32m{k} = {v}\033[0m" for k, v in answers.items()))
        else:
            preview = [dict(r) for r in rows[:3]]
            print(f"[{i}] {dt:6.2f}s  {len(rows)} row(s) {preview}{' …' if len(rows) > 3 else ''}")
    print(f"== total {time.time() - total:.2f}s")


def new(year, day):
    code, ex, _ = paths(year, day)
    code.parent.mkdir(parents=True, exist_ok=True)
    ex.parent.mkdir(parents=True, exist_ok=True)
    if code.exists():
        sys.exit(f"{code.relative_to(ROOT)} already exists")
    code.write_text(TEMPLATE.format(year=year, day=day))
    ex.touch()
    print(f"created {code.relative_to(ROOT)} and {ex.relative_to(ROOT)} (paste the example there)")


def fetch(year, day):
    env = ROOT / ".env"
    token = os.environ.get("AOC_SESSION") or next(
        (l.split("=", 1)[1].strip() for l in env.read_text().splitlines()
         if l.startswith("AOC_SESSION=")), None) if env.exists() else os.environ.get("AOC_SESSION")
    if not token:
        sys.exit("set AOC_SESSION=<your adventofcode.com session cookie> in .env")
    _, _, inp = paths(year, day)
    req = urllib.request.Request(
        f"https://adventofcode.com/{year}/day/{day}/input",
        headers={"Cookie": f"session={token}",
                 "User-Agent": "github.com/halftermeyer/AoC-2026 aoc.py"})
    inp.parent.mkdir(parents=True, exist_ok=True)
    inp.write_bytes(urllib.request.urlopen(req).read())
    print(f"saved {inp.relative_to(ROOT)}")


def main():
    args = sys.argv[1:]
    cmd = args.pop(0) if args and args[0] in ("new", "fetch") else "run"
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("nums", nargs="+", type=int, help="[year] day")
    p.add_argument("-e", "--example", nargs="?", const=1, default=0, type=int,
                   help="run on the example (or on example N: examples/dayNN-N.txt)")
    p.add_argument("--db", help="store path instead of :memory: (reused as is: delete it to start fresh)")
    p.add_argument("--timeout", type=float, help="statement timeout in seconds")
    p.add_argument("-v", "--variant", help="run solutions/<year>/dayNN.<VARIANT>.cypher")
    a = p.parse_args(args)
    year, day = (a.nums if len(a.nums) == 2 else (DEFAULT_YEAR, a.nums[0]))
    {"run": lambda: run(year, day, a.example, a.db, a.timeout, a.variant),
     "new": lambda: new(year, day),
     "fetch": lambda: fetch(year, day)}[cmd]()


if __name__ == "__main__":
    main()
