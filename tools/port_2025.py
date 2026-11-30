"""Run every Cypher block of the AoC-2025 README (Neo4j) on Relate and report what ports as-is.
Usage: uv run tools/port_2025.py path/to/AoC-2025/README.md [day]"""
import re, sys, time, relate

src = open(sys.argv[1]).read()
only = int(sys.argv[2]) if len(sys.argv) > 2 else None
days = re.split(r'^## Day (\d+)\s*$', src, flags=re.M)[1:]
for i in range(0, len(days), 2):
    day, body = int(days[i]), days[i + 1]
    if only and day != only:
        continue
    blocks = re.findall(r'```cypher\n(.*?)```', body, flags=re.S)
    c = relate.connect()
    c.statement_timeout = 120 if hasattr(c, 'statement_timeout') else None
    params = {}
    print(f'=== Day {day}: {len(blocks)} blocks')
    for b in blocks:
        if 'part 1 only so better run next one' in b:  # README offers an alternative to the next block
            continue
        b = re.sub(r'^(\s*//[^\n]*\n)+', '', b).strip()
        m = re.match(r':params?\s*(.*)', b, flags=re.S)
        if m:
            txt = m.group(1).strip()
            if txt.startswith('{'):
                params.update(c.execute('RETURN ' + txt + ' AS m').fetchone()['m'])
            else:  # :param name => value
                k, v = txt.split('=>', 1)
                params[k.strip()] = c.execute('RETURN ' + v.strip().rstrip(';') + ' AS v').fetchone()['v']
            continue
        for stmt in [s for s in re.split(r';\s*$', b, flags=re.M) if s.strip()]:
            head = ' '.join(stmt.split())[:70]
            t = time.time()
            try:
                rows = c.execute(stmt, params).fetchall()
                print(f'  OK  {time.time()-t:6.2f}s {head!r}\n        -> {rows[:2]}{" …" if len(rows) > 2 else ""}')
            except Exception as e:
                print(f'  ERR {time.time()-t:6.2f}s {head!r}\n        -> {type(e).__name__}: {str(e)[:200]}')
