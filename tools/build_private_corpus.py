"""Build two private zips (private/ is gitignored: Advent of Code asks people not to publish inputs, share them only
privately). Never includes .env, the submission log or the saved puzzle pages.
- private/cypher-corpus-full.zip: the public corpus (web/corpus.zip's content) PLUS your puzzle inputs and the answers
  adventofcode.com accepted from you, so `corpus/run.py aoc` runs every solved day at full size with no AoC account.
- private/aoc-cypher-inputs.zip: the Cypher solutions (with their examples), the inputs and the accepted answers,
  with a README on how to run a day: no runner, for any engine or test suite.
  python3 tools/build_private_corpus.py"""
import json, pathlib, re, zipfile

ROOT = pathlib.Path(__file__).parent.parent
OUT = ROOT / "private" / "cypher-corpus-full.zip"
DATA = ROOT / "private" / "aoc-cypher-inputs.zip"
DATA_README = """# Advent of Code in Cypher: solutions, puzzle inputs and accepted answers (private: do not publish)

{n} Advent of Code days ({years}) solved in pure CYPHER 25, with one account's puzzle inputs and the answers
adventofcode.com accepted for them. Advent of Code asks people not to publish their inputs: keep this internal.

    solutions/<year>/dayNN.cypher          the solution (pure CYPHER 25: no APOC, no GDS)
    solutions/<year>/examples/dayNN.txt    the puzzle's example (dayNN-2.txt: a second example)
    inputs/<year>/dayNN.txt                the puzzle input, as downloaded
    inputs/<year>/answers.json             {{"<day>": ["<part 1 answer>", "<part 2 answer>"]}} (strings, as AoC shows
                                           them; day 25 has only part 1)

## Running a day on any engine

- Statements end with `;` at the end of a line: run them in order, in one empty database.
- `$data` is the input file's content without its trailing newline.
- Header lines give extra parameters, as Cypher map literals: `// @params {{...}}` for the real input,
  `// @example-params {{...}}` for the example (`@example2-params` for dayNN-2.txt). Any other `$name` the code
  uses is bound to null.
- The answers are the `part1` / `part2` columns: the last value seen in the first row of any statement.
- Written for Relate (relatedb.ai) and Neo4j 2025.06+. Some statements use `CALL {{ ... }} IN TRANSACTIONS`, which
  needs an implicit (auto-commit) transaction on Neo4j. A few long walks need a hop cap above Relate's default 500
  (`RELATE_MAX_TRAVERSAL_DEPTH=2000`).

Puzzles: https://adventofcode.com/<year>/day/<day>. Repo, with a runner that does all of the above on Relate and
Neo4j: https://github.com/halftermeyer/AoC-2026 (corpus/).
Some answers are not numbers: a few days draw letters (e.g. "HZCZU"), and 2017 day 10 part 2 is a hex string.
"""


def main():
    public = ROOT / "web" / "corpus.zip"
    if not public.exists():
        raise SystemExit("run python3 tools/build_web.py first (it builds web/corpus.zip)")
    solved = {(int(f.parent.name), int(m.group(1))) for f in (ROOT / "solutions").glob("*/day*.cypher")
              if (m := re.fullmatch(r"day(\d+)\.cypher", f.name))}
    OUT.parent.mkdir(exist_ok=True)
    n_inputs, years = 0, set()
    with zipfile.ZipFile(public) as src, zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z, \
            zipfile.ZipFile(DATA, "w", zipfile.ZIP_DEFLATED) as d:
        for info in src.infolist():
            z.writestr(info, src.read(info))
        for ydir in sorted((ROOT / "inputs").iterdir()):
            if not ydir.is_dir():
                continue
            year = int(ydir.name)
            answers = json.loads((ydir / "answers.json").read_text()) if (ydir / "answers.json").exists() else {}
            kept = {}
            for f in sorted(ydir.glob("day*.txt")):
                day = int(f.stem[3:])
                if (year, day) in solved and answers.get(str(day)):
                    z.write(f, f"cypher-corpus/inputs/{year}/{f.name}")
                    d.write(f, f"aoc-cypher/inputs/{year}/{f.name}")
                    kept[str(day)] = answers[str(day)]
                    n_inputs += 1
                    years.add(year)
            if kept:
                z.writestr(f"cypher-corpus/inputs/{year}/answers.json", json.dumps(kept, indent=1))
                d.writestr(f"aoc-cypher/inputs/{year}/answers.json", json.dumps(kept, indent=1))
        for f in sorted((ROOT / "solutions").rglob("*")):
            if f.is_file() and f.suffix in (".cypher", ".txt") and (
                    re.fullmatch(r"day\d+\.cypher", f.name) or f.parent.name == "examples"):
                d.write(f, f"aoc-cypher/{f.relative_to(ROOT)}")
        d.writestr("aoc-cypher/README.md",
                   DATA_README.format(n=n_inputs, years=f"{min(years)}-{max(years)}"))
    for f in (OUT, DATA):
        print(f"{f.relative_to(ROOT)}: {n_inputs} inputs with their accepted answers, "
              f"{f.stat().st_size // 1024} KB (private: do not publish)")


if __name__ == "__main__":
    main()
