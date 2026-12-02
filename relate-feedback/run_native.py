# uv run python run_native.py file.cypher [paramsJSON]  -- same statements on native Relate (Python wheel)
import json, re, sys, time, relate
conn = relate.connect(":memory:")
params = json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}
for i, s in enumerate([s.strip() for s in re.split(r";[ \t]*$", open(sys.argv[1]).read(), flags=re.M)
                       if re.sub(r"//[^\n]*", "", s).strip()], 1):
    t = time.time()
    try: rows = conn.execute(s, params).fetchall(); out = rows[:3]
    except Exception as e: out = f"ERROR {type(e).__name__}: {e}"
    print(f"[{i}] {time.time() - t:.2f}s", out)
