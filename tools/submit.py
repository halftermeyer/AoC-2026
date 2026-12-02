"""Submit one answer to adventofcode.com, politely.

  uv run tools/submit.py <year> <day> <level 1|2> <answer>

- One submission at a time across every caller (a lock file), and at least MIN_GAP seconds between two.
- Honours AoC's "You gave an answer too recently ... N left to wait" by recording when to try again.
- Never sends an answer twice for the same part, and never a part that is already accepted.
- Logs every submission and AoC's reply in inputs/submissions.json (gitignored, like the session cookie).
- On a right answer, re-fetches the puzzle page (part 2's text appears) and updates inputs/<year>/answers.json.
Exit codes: 0 right, 1 wrong, 2 refused here (duplicate / already accepted), 3 throttled (try later)."""
import fcntl, html, json, pathlib, re, sys, time, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).parent.parent
LOG = ROOT / "inputs" / "submissions.json"
LOCK = ROOT / "inputs" / ".submit.lock"
MIN_GAP = 60  # seconds between two submissions, whoever sends them


def token():
    return next(l.split("=", 1)[1].strip() for l in (ROOT / ".env").read_text().splitlines()
                if l.startswith("AOC_SESSION="))


def request(url, data=None):
    req = urllib.request.Request(url, data=data, headers={
        "Cookie": f"session={token()}", "User-Agent": "github.com/halftermeyer/AoC-2026 tools/submit.py"})
    return urllib.request.urlopen(req).read().decode()


def main():
    year, day, level, answer = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), sys.argv[4].strip()
    LOG.parent.mkdir(parents=True, exist_ok=True)
    with open(LOCK, "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)  # one submitter at a time
        log = json.loads(LOG.read_text()) if LOG.exists() else {"entries": [], "retry_after": 0}
        answers_file = ROOT / "inputs" / str(year) / "answers.json"
        accepted = json.loads(answers_file.read_text()).get(str(day), []) if answers_file.exists() else []
        if len(accepted) >= level:
            print(f"refused: {year} day {day} part {level} is already accepted ({accepted[level - 1]})")
            sys.exit(2)
        if any(e["year"] == year and e["day"] == day and e["level"] == level and e["answer"] == answer
               for e in log["entries"]):
            print(f"refused: {answer} was already sent for {year} day {day} part {level}")
            sys.exit(2)
        last = max([e["t"] for e in log["entries"]] or [0])
        wait = max(last + MIN_GAP, log.get("retry_after", 0)) - time.time()
        if wait > 0:
            print(f"waiting {wait:.0f} s before submitting", flush=True)
            time.sleep(wait)
        page = request(f"https://adventofcode.com/{year}/day/{day}/answer",
                       urllib.parse.urlencode({"level": level, "answer": answer}).encode())
        text = html.unescape(re.sub(r"<[^>]+>", "", (re.findall(r"<article.*?</article>", page, re.S) or [page])[0]))
        text = " ".join(text.split())
        if "That's the right answer" in text:
            result, code = "right", 0
        elif "You gave an answer too recently" in text:
            m = re.search(r"(?:(\d+)m )?(\d+)s left to wait", text)
            secs = (int(m.group(1) or 0) * 60 + int(m.group(2))) if m else 300
            log["retry_after"] = time.time() + secs + 5
            result, code = f"throttled ({secs} s left)", 3
        elif "not the right answer" in text:
            hint = "too high" if "too high" in text else "too low" if "too low" in text else ""
            m = re.search(r"wait (one minute|\d+ minutes?)", text)
            mins = 1 if not m or m.group(1) == "one minute" else int(m.group(1).split()[0])
            log["retry_after"] = time.time() + 60 * mins + 5
            result, code = f"wrong {hint}".strip(), 1
        elif "Did you already complete it" in text:
            result, code = "already completed", 2
        else:
            result, code = "unknown: " + text[:200], 2
        if code != 3:  # a throttled call sent nothing that counts
            log["entries"].append({"t": time.time(), "year": year, "day": day, "level": level,
                                   "answer": answer, "result": result})
        LOG.write_text(json.dumps(log, indent=1))
        if code == 0:  # refresh the page (part 2 text) and the accepted answers
            pg = request(f"https://adventofcode.com/{year}/day/{day}")
            (ROOT / "inputs" / str(year) / "pages").mkdir(parents=True, exist_ok=True)
            (ROOT / "inputs" / str(year) / "pages" / f"day{day:02d}.html").write_text(pg)
            known = json.loads(answers_file.read_text()) if answers_file.exists() else {}
            known[str(day)] = re.findall(r"Your puzzle answer was <code>(.*?)</code>", pg)
            answers_file.write_text(json.dumps(known, indent=1))
        print(f"{year} day {day} part {level}: {answer} -> {result}")
        sys.exit(code)


if __name__ == "__main__":
    main()
