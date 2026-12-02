"""Build the static site in web/ : bundles solutions + examples into web/data.json and
puts the Relate WASM package in web/vendor/relate-wasm/ (downloaded from the GitHub release).
  uv run tools/build_web.py            then serve web/ (python3 -m http.server -d web 8000)
Never bundles inputs/ : AoC asks people not to publish their puzzle inputs."""
import hashlib, io, json, pathlib, re, tarfile, urllib.request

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
    for f in ("index.html", "app.js", "worker.js", "cypher-hl.js"):
        h.update((WEB / f).read_bytes())
    build = h.hexdigest()[:12]
    (WEB / "data.json").write_text(json.dumps({"relate": RELATE_VERSION, "build": build, "days": days}))
    print(f"web/data.json: {len(days)} days, build {build}")


if __name__ == "__main__":
    vendor()
    bundle()
