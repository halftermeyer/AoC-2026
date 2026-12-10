"""Build the static site in web/ : bundles solutions + examples into web/data.json and
puts the Relate WASM package in web/vendor/relate-wasm/ (downloaded from the GitHub release).
  uv run tools/build_web.py            then serve web/ (python3 -m http.server -d web 8000)
Never bundles inputs/ : AoC asks people not to publish their puzzle inputs."""
import hashlib, io, json, pathlib, re, tarfile, urllib.request, zipfile

RELATE_VERSION = "1.5.0"
ROOT = pathlib.Path(__file__).parent.parent
WEB = ROOT / "web"


def vendor():
    dest = WEB / "vendor" / "relate-wasm"
    stamp = dest / ".version"
    if stamp.exists() and stamp.read_text() == RELATE_VERSION:
        return
    url = (f"https://github.com/relatedb/relate/releases/download/v{RELATE_VERSION}/"
           f"relate-relate-wasm-{RELATE_VERSION}.tgz")
    print("downloading", url)
    blob = urllib.request.urlopen(url).read()
    dest.mkdir(parents=True, exist_ok=True)
    with tarfile.open(fileobj=io.BytesIO(blob)) as tar:
        for m in tar.getmembers():
            if m.isfile() and m.name.startswith("package/"):
                out = dest / m.name.removeprefix("package/")
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_bytes(tar.extractfile(m).read())
    stamp.write_text(RELATE_VERSION)


def bundle():
    days = []
    for f in sorted((ROOT / "solutions").glob("*/day*.cypher")):
        m = re.fullmatch(r"day(\d+)\.cypher", f.name)
        if not m:
            continue  # a variant: bundled with its day below
        year, day = int(f.parent.name), int(m.group(1))
        ex = f.parent / "examples" / f"day{day:02d}.txt"
        ex2 = f.parent / "examples" / f"day{day:02d}-2.txt"
        # exploratory variants: dayNN.<name>.cypher (other models, preview features)
        variants = [{"name": v.name.split(".")[1], "code": v.read_text()}
                    for v in sorted(f.parent.glob(f"day{day:02d}.*.cypher"))]
        days.append({"year": year, "day": day, "code": f.read_text(), "variants": variants,
                     "example": ex.read_text().rstrip("\n") if ex.exists() else "",
                     "example2": ex2.read_text().rstrip("\n") if ex2.exists() else None})
    # build id: changes whenever the page, the worker, the solutions or the engine change. The page loads
    # worker.js and the engine with ?v=<build>, so a browser never runs a new page with a cached old worker.
    h = hashlib.sha256(RELATE_VERSION.encode() + json.dumps(days, sort_keys=True).encode())
    for f in ("index.html", "app.js", "worker.js", "cypher-hl.js", "tour.html", "tour.js", "tour-2026.js"):
        h.update((WEB / f).read_bytes())
    build = h.hexdigest()[:12]
    (WEB / "data.json").write_text(json.dumps({"relate": RELATE_VERSION, "build": build, "days": days}))
    print(f"web/data.json: {len(days)} days, build {build}")


def corpus_zip():
    """web/corpus.zip: the Relate / Neo4j test corpus with what its runner needs (the solutions and their public
    examples, aoc.py). Never inputs/; the Relate wheel and WASM package come from corpus/setup.sh."""
    files = [ROOT / n for n in ("aoc.py", "relate-feedback/FEEDBACK-2015-2023.md", "relate-feedback/FEEDBACK.md")]
    files += [f for f in sorted((ROOT / "corpus").rglob("*")) if f.is_file() and "relate-wasm" not in f.parts
              and "__pycache__" not in f.parts and f.name != ".DS_Store"]
    files += [f for f in sorted((ROOT / "solutions").rglob("*")) if f.is_file() and f.suffix in (".cypher", ".txt")]
    with zipfile.ZipFile(WEB / "corpus.zip", "w", zipfile.ZIP_DEFLATED) as z:
        for f in files:
            info = zipfile.ZipInfo(f"cypher-corpus/{f.relative_to(ROOT)}", date_time=(2026, 1, 1, 0, 0, 0))
            if f.suffix == ".sh":
                info.external_attr = 0o755 << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, f.read_bytes())
    print(f"web/corpus.zip: {len(files)} files, {(WEB / 'corpus.zip').stat().st_size // 1024} KB")


if __name__ == "__main__":
    vendor()
    bundle()
    corpus_zip()
