// Advent of Code 2025 - Day 11  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/11
// Example = the part 1 example (from you). Example 2 = the part 2 example (from svr, through fft and dac),
// with no stopovers set: pick them in the Graph tab (expected part 2: 2).
// @example-params {stopovers: [["svr"], ["wfb", "zys", "fks", "way", "ohn"], ["fft"], ["wsv", "xdm", "tcq", "ixb", "egi"], ["fss", "dxk", "xpd"], ["yln", "hoz", "fgq", "ufw", "nrj"], ["dac"], ["elb", "ifr", "you"], ["out"]]}
// @params {stopovers: [["svr"], ["wfb", "zys", "fks", "way", "ohn"], ["fft"], ["wsv", "xdm", "tcq", "ixb", "egi"], ["fss", "dxk", "xpd"], ["yln", "hoz", "fgq", "ufw", "nrj"], ["dac"], ["elb", "ifr", "you"], ["out"]]}
// NOTE: stopovers are specific to the real input: part 2 on the example prints 0.
// The statements before part 2 show how they were chosen (layers + waists); on the page, edit
// them in the Parameters box, or pick them by clicking in the Graph tab. With no stopovers
// (unset or []) the graph and its analysis are still built, and part 2 is left empty.

CREATE INDEX device_id
FOR (d:Device) ON (d.id);

CYPHER 25
LET u_list = [l IN split($data, '\n') | split(l, ':')[0]]
LET vs_list = [l IN split($data, '\n') | split(split(l, ': ')[1], ' ')]
UNWIND range(0, size(u_list)-1) AS ix
WITH u_list[ix] AS u, vs_list[ix] AS vs
UNWIND vs AS v
MERGE (a:Device {id: u})
MERGE (b:Device {id: v})
MERGE (a)-[:CONNECTS_TO]->(b)
RETURN count(*) AS _

NEXT

MATCH  (you:Device {id: "you"})-[:CONNECTS_TO]->*(out:Device {id: "out"})
RETURN count(*) AS part1;

// ---------- How the stopovers are chosen (analysis only: no effect on the answers) ----------
// 1. Keep the devices that lie on some svr -> out path: flood forward from svr, backward from out.
MATCH (s:Device {id: "svr"}), (o:Device {id: "out"})
SET s.from_svr = true, o.to_out = true;

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  OPTIONAL MATCH (a WHERE a.from_svr)-[:CONNECTS_TO]->(b WHERE b.from_svr IS NULL)
  SET b.from_svr = true
  WITH count(DISTINCT b) AS fwd
  OPTIONAL MATCH (a WHERE a.to_out IS NULL)-[:CONNECTS_TO]->(b WHERE b.to_out)
  SET a.to_out = true
  WITH fwd, count(DISTINCT a) AS bwd
  RETURN CASE fwd + bwd WHEN 0 THEN 1/0 ELSE fwd + bwd END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS flood_rounds;

// 2. layer = length of the longest svr -> device path (devices on svr -> out paths only).
//    Along any path the layer strictly increases.
MATCH (d:Device WHERE d.from_svr AND d.to_out)
SET d:OnPath, d.layer = CASE d.id WHEN "svr" THEN 0 END;

UNWIND range(1, 1_000_000) AS loopx
CALL (loopx) {
  // a device gets its layer once all its predecessors have one (patterns start from b: faster on Relate)
  OPTIONAL MATCH (b:OnPath WHERE b.layer IS NULL)
  WHERE NOT EXISTS { (b)<-[:CONNECTS_TO]-(a:OnPath) WHERE a.layer IS NULL }
  CALL (b) {
    MATCH (b)<-[:CONNECTS_TO]-(a:OnPath)
    RETURN max(a.layer) + 1 AS layer
  }
  SET b.layer = layer
  WITH count(b) AS n
  RETURN CASE n WHEN 0 THEN 1/0 ELSE n END AS n
} IN TRANSACTIONS OF 1 ROW
  ON ERROR BREAK
  REPORT STATUS AS s
FILTER s.committed = true
RETURN count(*) AS layer_rounds;

// 3. Tag the stopovers you chose ($stopovers) so the Graph tab highlights them.
UNWIND range(0, size(coalesce($stopovers, [])) - 1) AS ix
UNWIND coalesce($stopovers, [])[ix] AS id
MATCH (d:Device {id: id})
SET d:Stopover, d.stopover_ix = ix
RETURN count(*) AS stopover_devices;

// 4. Waists: a layer that no edge jumps over is crossed by every svr -> out path,
//    so its devices are a valid stopover. Narrow waists make cheap stopovers.
MATCH (d:OnPath)
WITH DISTINCT d.layer AS layer
CALL (layer) {
  MATCH (a:OnPath)-[:CONNECTS_TO]->(b:OnPath)
  WHERE a.layer < layer < b.layer
  RETURN count(*) AS jumped_by
}
WITH layer WHERE jumped_by = 0
MATCH (d:OnPath {layer: layer})
SET d:Waist
RETURN count(DISTINCT layer) AS waist_layers;

CYPHER 25
MATCH (d:OnPath)
WITH d.layer AS layer, collect(d) AS ds
RETURN layer, size(ds) AS width, all(d IN ds WHERE d:Waist) AS waist,
       [d IN ds WHERE d:Stopover | d.stopover_ix][0] AS your_stopover,
       [d IN ds | d.id] AS devices
ORDER BY layer;

// 5. Suggested stopovers: every waist at most 5 devices wide, plus the layers of fft and dac
//    (part 2 only counts paths through both). Copy it into the Parameters box to try it.
CYPHER 25
LET max_width = 5
MATCH (d:OnPath)
WITH max_width, d.layer AS layer, collect(d.id) AS ids, all(d IN collect(d) WHERE d:Waist) AS waist
WITH layer, CASE WHEN 'fft' IN ids THEN ['fft'] WHEN 'dac' IN ids THEN ['dac']
                 WHEN waist AND size(ids) <= max_width THEN ids END AS stop
WHERE stop IS NOT NULL
ORDER BY layer
RETURN collect(stop) AS suggested_stopovers;

// ---------- Part 2: count paths stopover to stopover, then multiply ----------
UNWIND range(0, size(coalesce($stopovers, []))-1) AS ix
WITH coalesce($stopovers, [])[ix] AS from_stopover, coalesce($stopovers, [])[ix+1] AS to_stopover,  coalesce(coalesce($stopovers, [])[ix+2],[]) AS next_stopover
CALL (from_stopover, to_stopover, next_stopover) {
    MATCH  path = (d1:Device WHERE d1.id IN from_stopover)
  (()-[:CONNECTS_TO]->(x WHERE NOT x.id IN from_stopover + to_stopover + next_stopover))*()
  -[:CONNECTS_TO]->(d2:Device WHERE d2.id IN to_stopover)
    WITH d1, d2, count(path) AS num_paths
    MERGE (d1)-[:SHORTCUT_TO {num_paths: num_paths}]->(d2)
} IN TRANSACTIONS OF 1 ROWS;

MATCH  path = (svr:Device {id: "svr"})-[rs:SHORTCUT_TO]->*(out:Device {id: "out"})
WITH sum(reduce(
  acc = 1,
  r IN rs | acc * r.num_paths
)) AS total
// no stopovers chosen yet (empty or unset $stopovers): no part 2 answer rather than a false 0
RETURN CASE WHEN size(coalesce($stopovers, [])) > 0 THEN total END AS part2;
