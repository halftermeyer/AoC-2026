"""Download the Relate WASM package (the same release the web page uses) into corpus/engines/relate-wasm/.
  python3 corpus/engines/fetch_wasm.py [version]      (default 1.6.0)
Only needed outside the AoC-2026 repo: inside it, wasm.mjs uses web/vendor/relate-wasm (tools/build_web.py)."""
import io, pathlib, sys, tarfile, urllib.request

version = sys.argv[1] if len(sys.argv) > 1 else "1.6.0"
dest = pathlib.Path(__file__).parent / "relate-wasm"
url = f"https://github.com/relatedb/relate/releases/download/v{version}/relate-relate-wasm-{version}.tgz"
print("downloading", url)
with tarfile.open(fileobj=io.BytesIO(urllib.request.urlopen(url).read())) as tar:
    for m in tar.getmembers():
        if m.isfile() and m.name.startswith("package/"):
            out = dest / m.name.removeprefix("package/")
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_bytes(tar.extractfile(m).read())
(dest / ".version").write_text(version)
print("saved to", dest)
