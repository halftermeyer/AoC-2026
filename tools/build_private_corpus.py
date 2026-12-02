"""Build two private zips (private/ is gitignored: Advent of Code asks people not to publish inputs, share them only
privately). Never includes .env, the submission log or the saved puzzle pages.
- private/cypher-corpus-full.zip: the public corpus (web/corpus.zip's content) PLUS your puzzle inputs and the answers
  adventofcode.com accepted from you, so `corpus/run.py aoc` runs every solved day at full size with no AoC account.
- private/aoc-inputs-answers.zip: only the inputs and accepted answers, with a README, for any engine or test suite.
  python3 tools/build_private_corpus.py"""
import json, pathlib, re, zipfile

ROOT = pathlib.Path(__file__).parent.parent
OUT = ROOT / "private" / "cypher-corpus-full.zip"
DATA = ROOT / "private" / "aoc-inputs-answers.zip"
DATA_README = """# Advent of Code puzzle inputs and accepted answers (private: do not publish)

One Advent of Code account's inputs for {n} days ({years}), with the answers adventofcode.com accepted for them.
Advent of Code asks people not to publish their inputs: keep this internal.

    inputs/<year>/dayNN.txt     the puzzle input, as downloaded (trailing newline included)
    inputs/<year>/answers.json  {{"<day>": ["<part 1 answer>", "<part 2 answer>"]}}  (strings, as AoC shows them;
                                day 25 has only part 1)

Puzzles: https://adventofcode.com/<year>/day/<day>. Cypher solutions for every day, and a runner that checks them
against these answers on Relate and Neo4j: https://github.com/halftermeyer/AoC-2026 (solutions/, corpus/).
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
                    d.write(f, f"aoc-inputs-answers/inputs/{year}/{f.name}")
                    kept[str(day)] = answers[str(day)]
                    n_inputs += 1
                    years.add(year)
            if kept:
                z.writestr(f"cypher-corpus/inputs/{year}/answers.json", json.dumps(kept, indent=1))
                d.writestr(f"aoc-inputs-answers/inputs/{year}/answers.json", json.dumps(kept, indent=1))
        d.writestr("aoc-inputs-answers/README.md",
                   DATA_README.format(n=n_inputs, years=f"{min(years)}-{max(years)}"))
    for f in (OUT, DATA):
        print(f"{f.relative_to(ROOT)}: {n_inputs} inputs with their accepted answers, "
              f"{f.stat().st_size // 1024} KB (private: do not publish)")


if __name__ == "__main__":
    main()
