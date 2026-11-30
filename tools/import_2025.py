"""One-off: turn the AoC-2025 README (Neo4j Browser style) into solutions/2025/dayNN.cypher files.
  uv run tools/import_2025.py path/to/AoC-2025/README.md
:params blocks become the example file + @example-params; GDS blocks and the README's
alternative Day 7 block are kept but commented out (Relate has no GDS).
Day 9 was then edited by hand (see its comments): re-running this overwrites it."""
import pathlib, re, sys
import relate

ROOT = pathlib.Path(__file__).parent.parent
REAL_PARAMS = {8: "{iter: 1000}"}  # what the README says to use on the real input
conn = relate.connect()
src = open(sys.argv[1]).read()
parts = re.split(r"^## Day (\d+)\s*$", src, flags=re.M)[1:]
out = ROOT / "solutions" / "2025"
(out / "examples").mkdir(parents=True, exist_ok=True)

for i in range(0, len(parts), 2):
    day, body = int(parts[i]), parts[i + 1]
    data, extra, stmts, notes = None, {}, [], []
    for b in re.findall(r"```cypher\n(.*?)```", body, flags=re.S):
        code = re.sub(r"^(\s*//[^\n]*\n)+", "", b).strip()
        m = re.match(r":params?\s*(.*)", code, flags=re.S)
        if m:
            mp = conn.execute("RETURN " + m.group(1).strip() + " AS m").fetchone()["m"]
            if "data" in mp:
                if data is None:
                    data = mp.pop("data")
                else:
                    notes.append("// NOTE: the README has a second example for part 2; only the first is kept.")
                    mp.pop("data")
            extra |= mp
            continue
        b = b.strip().rstrip(";")
        if "gds." in b or "part 1 only so better run next one" in b or "{0,1000}" in b:
            why = ("needs GDS (not in Relate)" if "gds." in b else
                   "heuristic search superseded by the next statement; needs 1000 hops "
                   "(over Relate's 500 default, and the browser build cannot raise it)" if "{0,1000}" in b else
                   "alternative to the next statement")
            stmts.append(f"// --- disabled: {why}\n" + "\n".join("// " + l for l in b.splitlines()))
        else:
            stmts.append(b + ";")
    header = [f"// Advent of Code 2025 - Day {day}  (ported from github.com/halftermeyer/AoC-2025)",
              f"// https://adventofcode.com/2025/day/{day}", *notes]
    if extra:
        lit = conn.execute("RETURN $m AS m", {"m": extra}).fetchone()["m"]
        header.append("// @example-params " + "{" + ", ".join(
            f"{k}: {conn.execute('RETURN toString($v) AS s', {'v': v}).fetchone()['s'] if not isinstance(v, (list, dict)) else repr(v).replace(chr(39), chr(34))}"
            for k, v in lit.items()) + "}")
        if day in REAL_PARAMS:
            header.append(f"// @params {REAL_PARAMS[day]}")
        elif day == 11:
            header.append("// @params {stopovers: " + repr(extra["stopovers"]).replace("'", '"') + "}")
            header.append("// NOTE: stopovers are specific to the real input: part 2 on the example prints 0.")
    (out / f"day{day:02d}.cypher").write_text("\n".join(header) + "\n\n" + "\n\n".join(stmts) + "\n")
    (out / "examples" / f"day{day:02d}.txt").write_text((data or "") + "\n")
    print(f"day {day:2d}: {len(stmts)} statements, params {sorted(extra)}")
