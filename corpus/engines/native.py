"""Relate native (Python wheel) adapter. Reads {"statements": [...], "params": {...}, "preview": str|null} on stdin,
runs each statement in a fresh in-memory database, prints {"results": [{"rows": [...]} | {"error": "..."}, "secs": s]}."""
import json, sys, time
import relate

job = json.load(sys.stdin)
conn = relate.connect(":memory:", preview=job.get("preview"))
out = []
for stmt in job["statements"]:
    t = time.perf_counter()
    try:
        rows = [dict(r) for r in conn.execute(stmt, job.get("params") or {}).fetchall()]
        res = {"rows": rows}
    except Exception as e:  # noqa: BLE001 - every engine error is a result here
        res = {"error": f"{type(e).__name__}: {e}"}
    res["secs"] = round(time.perf_counter() - t, 3)
    out.append(res)
    if "error" in res:
        break
print(json.dumps({"results": out}, default=str))
