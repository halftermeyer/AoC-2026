"""Build the static site in web/ : bundles solutions + examples into web/data.json and
puts the Relate WASM package in web/vendor/relate-wasm/ (downloaded from the GitHub release).
  uv run tools/build_web.py            then serve web/ (python3 -m http.server -d web 8000)
Never bundles inputs/ : AoC asks people not to publish their puzzle inputs."""
import io, json, pathlib, re, tarfile, urllib.request

RELATE_VERSION = "1.4.0"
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
        year, day = int(f.parent.name), int(re.search(r"\d+", f.stem).group())
        ex = f.parent / "examples" / f"day{day:02d}.txt"
        ex2 = f.parent / "examples" / f"day{day:02d}-2.txt"
        days.append({"year": year, "day": day, "code": f.read_text(),
                     "example": ex.read_text().rstrip("\n") if ex.exists() else "",
                     "example2": ex2.read_text().rstrip("\n") if ex2.exists() else None})
    (WEB / "data.json").write_text(json.dumps({"relate": RELATE_VERSION, "days": days}))
    print(f"web/data.json: {len(days)} days")


if __name__ == "__main__":
    vendor()
    bundle()
