"""Build private/cypher-corpus-full.zip: the public corpus (web/corpus.zip's content) PLUS your puzzle inputs and the
answers adventofcode.com accepted from you, so `corpus/run.py aoc` runs every solved day at full size with no AoC
account. private/ is gitignored: Advent of Code asks people not to publish inputs, so share this file only privately.
Never includes .env, the submission log or the saved puzzle pages.
  python3 tools/build_private_corpus.py"""
import json, pathlib, re, zipfile

ROOT = pathlib.Path(__file__).parent.parent
OUT = ROOT / "private" / "cypher-corpus-full.zip"


def main():
    public = ROOT / "web" / "corpus.zip"
    if not public.exists():
        raise SystemExit("run python3 tools/build_web.py first (it builds web/corpus.zip)")
    solved = {(int(f.parent.name), int(m.group(1))) for f in (ROOT / "solutions").glob("*/day*.cypher")
              if (m := re.fullmatch(r"day(\d+)\.cypher", f.name))}
    OUT.parent.mkdir(exist_ok=True)
    n_inputs = 0
    with zipfile.ZipFile(public) as src, zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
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
                    kept[str(day)] = answers[str(day)]
                    n_inputs += 1
            if kept:
                z.writestr(f"cypher-corpus/inputs/{year}/answers.json", json.dumps(kept, indent=1))
    print(f"{OUT.relative_to(ROOT)}: {n_inputs} inputs with their accepted answers, "
          f"{OUT.stat().st_size // 1024} KB (private: do not publish)")


if __name__ == "__main__":
    main()
