"""Check the adventofcode.com session in .env (AOC_SESSION), and save a puzzle page.

  uv run tools/aoc_status.py                 is the session valid? (exit 0 yes, 1 no cookie, 2 expired/invalid)
  uv run tools/aoc_status.py 2026 5          ... and save inputs/2026/pages/day05.html, print the puzzle's text parts
                                             (part 2 appears once part 1 is accepted) and the accepted answers

A valid session sees its own puzzle input; an expired one gets "Please log in". To renew it: log in on
adventofcode.com in your browser, copy the `session` cookie and set AOC_SESSION=<value> in .env (never in chat)."""
import html, json, pathlib, re, sys, urllib.error, urllib.request

ROOT = pathlib.Path(__file__).parent.parent
UA = "github.com/halftermeyer/AoC-2026 tools/aoc_status.py"


def token():
    env = ROOT / ".env"
    if env.exists():
        for line in env.read_text().splitlines():
            if line.startswith("AOC_SESSION=") and line.split("=", 1)[1].strip():
                return line.split("=", 1)[1].strip()


def get(url, tok):
    req = urllib.request.Request(url, headers={"Cookie": f"session={tok}", "User-Agent": UA})
    try:
        return urllib.request.urlopen(req).read().decode()
    except urllib.error.HTTPError as e:
        return f"HTTP {e.code} " + e.read().decode(errors="ignore")


def main():
    tok = token()
    if not tok:
        print("no AOC_SESSION in .env: log in on adventofcode.com, copy the `session` cookie into .env")
        sys.exit(1)
    year, day = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 2 else (2015, 1)
    # a logged-in session gets its input; otherwise AoC answers "Puzzle inputs differ by user. Please log in"
    probe = get(f"https://adventofcode.com/{year}/day/{day}/input", tok)
    if "Please log in" in probe or probe.startswith("HTTP 400") or probe.startswith("HTTP 500"):
        print("AOC_SESSION is expired or invalid: log in on adventofcode.com again and update it in .env")
        sys.exit(2)
    if probe.startswith("HTTP 404"):
        print(f"session OK, but {year} day {day} is not unlocked yet")
        sys.exit(0)
    print("session OK")
    if len(sys.argv) > 2:
        page = get(f"https://adventofcode.com/{year}/day/{day}", tok)
        pages = ROOT / "inputs" / str(year) / "pages"
        pages.mkdir(parents=True, exist_ok=True)
        (pages / f"day{day:02d}.html").write_text(page)
        parts = re.findall(r"<article.*?</article>", page, re.S)
        answers = re.findall(r"Your puzzle answer was <code>(.*?)</code>", page)
        print(f"saved inputs/{year}/pages/day{day:02d}.html: {len(parts)} part(s) visible, accepted answers: {answers}")
        af = ROOT / "inputs" / str(year) / "answers.json"
        known = json.loads(af.read_text()) if af.exists() else {}
        if answers and known.get(str(day)) != answers:
            known[str(day)] = answers
            af.write_text(json.dumps(known, indent=1))
        for i, a in enumerate(parts, 1):
            print(f"\n===== part {i} =====\n" + html.unescape(re.sub(r"<[^>]+>", "", a)).strip())


if __name__ == "__main__":
    main()
