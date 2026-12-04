"""Check files about to be published for puzzle-input content (Advent of Code asks people not to publish inputs).

  python3 tools/leak_check.py FILE...        exit 0 = clean, 1 = matches to review (printed)

Reports, for every input in inputs/: any input line of 16+ characters found in a file, and any 30-character run of
a long single-line input (Intcode programs, digit strings). Short generic lines (puzzle phrasing, example lines that
also happen to be in an input) are matches to review by eye, not necessarily leaks."""
import pathlib, sys

ROOT = pathlib.Path(__file__).parent.parent


def main():
    files = [pathlib.Path(f) for f in sys.argv[1:] if pathlib.Path(f).is_file()]
    inputs = sorted((ROOT / "inputs").rglob("day*.txt"))
    hits = 0
    for f in files:
        text = f.read_text(errors="ignore")
        for inp in inputs:
            raw = inp.read_text(errors="ignore")
            lines = raw.splitlines()
            for line in set(lines):
                if len(line) >= 16 and line in text:
                    hits += 1
                    print(f"{f}: line of {inp.relative_to(ROOT)}: {line[:60]!r}")
            flat = raw.strip()
            if len(lines) <= 2 and len(flat) > 200:
                for i in range(0, len(flat) - 30, 15):
                    if flat[i:i + 30] in text:
                        hits += 1
                        print(f"{f}: 30-character run of {inp.relative_to(ROOT)}")
                        break
    print(f"{len(files)} files checked against {len(inputs)} inputs: {hits} match(es)")
    sys.exit(1 if hits else 0)


if __name__ == "__main__":
    main()
