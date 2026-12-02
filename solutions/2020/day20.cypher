// Advent of Code 2020 - Day 20: Jurassic Jigsaw
// https://adventofcode.com/2020/day/20
// $data = puzzle input. Statements end with ';' at end of line.
// Example: part 1 = 20899048083289, part 2 = 273.
// Every tile is taken in its 8 orientations (4 rotations x flip); an oriented tile's top row is a border
// read in one direction, so each border shows up as a "top" once per tile that has it. A border seen
// only once is on the outside of the image; corners have two outside borders.
// Part 2 puts a corner top-left (outside borders up and left), then fills the grid row by row: the
// oriented tile whose left column is the right column of its left neighbour (or whose top row is the
// bottom row of the tile above). The image (borders dropped) is searched for monsters in its 8
// orientations with one regex per monster line; monsters do not overlap.

CYPHER 25
LET tiles = [b IN split($data, '\n\n') WHERE trim(b) <> '' |
  [toInteger(replace(replace(split(trim(b), '\n')[0], 'Tile ', ''), ':', '')),
   [r IN split(trim(b), '\n')[1..] | trim(r)]]]
LET n = size(tiles[0][1])
// orientation o of grid g (size n): rotation o % 4, mirrored when o >= 4
LET ori = [k IN range(0, 8 * size(tiles) - 1) | [tiles[k / 8][0],
  [r IN range(0, n - 1) | string.join([c IN range(0, n - 1) |
    CASE (k % 8) % 4
      WHEN 0 THEN substring(tiles[k / 8][1][r], CASE WHEN k % 8 >= 4 THEN n - 1 - c ELSE c END, 1)
      WHEN 1 THEN substring(tiles[k / 8][1][n - 1 - CASE WHEN k % 8 >= 4 THEN n - 1 - c ELSE c END], r, 1)
      WHEN 2 THEN substring(tiles[k / 8][1][n - 1 - r], n - 1 - CASE WHEN k % 8 >= 4 THEN n - 1 - c ELSE c END, 1)
      ELSE substring(tiles[k / 8][1][CASE WHEN k % 8 >= 4 THEN n - 1 - c ELSE c END], n - 1 - r, 1)
    END], '')]]]
// [id, top, bottom, left, right] per oriented tile
LET ed = [x IN ori | [x[0], x[1][0], x[1][n - 1],
  string.join([r IN x[1] | left(r, 1)], ''), string.join([r IN x[1] | right(r, 1)], '')]]
CALL (ed) {
  UNWIND ed AS e
  WITH e[1] AS top, count(*) AS c
  FILTER c = 1
  RETURN collect(top) AS outside
}
LET corners = [e IN [k IN range(0, size(tiles) - 1) | ed[8 * k]]
  WHERE size([b IN e[1..] WHERE b IN outside]) = 2 | e[0]]
LET nt = toInteger(round(sqrt(size(tiles))))
LET start = head([j IN range(0, size(ed) - 1) WHERE ed[j][0] = corners[0] AND ed[j][1] IN outside AND ed[j][3] IN outside])
LET placed = reduce(pl = [start], p IN range(1, nt * nt - 1) | pl + head(
  CASE WHEN p % nt <> 0
    THEN [j IN range(0, size(ed) - 1) WHERE ed[j][3] = ed[pl[p - 1]][4] AND ed[j][0] <> ed[pl[p - 1]][0]]
    ELSE [j IN range(0, size(ed) - 1) WHERE ed[j][1] = ed[pl[p - nt]][2] AND ed[j][0] <> ed[pl[p - nt]][0]]
  END))
LET img = coll.flatten([tr IN range(0, nt - 1) | [r IN range(1, n - 2) |
  string.join([tc IN range(0, nt - 1) | substring(ori[placed[tr * nt + tc]][1][r], 1, n - 2)], '')]])
LET m = size(img)
LET monster = [l IN ['                  # ', '#    ##    ##    ###', ' #  #  #  #  #  #   '] | replace(l, ' ', '.')]
UNWIND range(0, 7) AS o
LET im = [r IN range(0, m - 1) | string.join([c IN range(0, m - 1) |
    CASE o % 4
      WHEN 0 THEN substring(img[r], CASE WHEN o >= 4 THEN m - 1 - c ELSE c END, 1)
      WHEN 1 THEN substring(img[m - 1 - CASE WHEN o >= 4 THEN m - 1 - c ELSE c END], r, 1)
      WHEN 2 THEN substring(img[m - 1 - r], m - 1 - CASE WHEN o >= 4 THEN m - 1 - c ELSE c END, 1)
      ELSE substring(img[CASE WHEN o >= 4 THEN m - 1 - c ELSE c END], m - 1 - r, 1)
    END], '')]
LET found = reduce(s = 0, y IN range(0, m - 3) | s + size([x IN range(0, m - 20) WHERE
  substring(im[y], x, 20) =~ monster[0] AND substring(im[y + 1], x, 20) =~ monster[1]
  AND substring(im[y + 2], x, 20) =~ monster[2]]))
WITH corners, img, max(found) AS monsters
RETURN reduce(p = 1, id IN corners | p * id) AS part1,
       reduce(s = 0, r IN img | s + size(replace(r, '.', ''))) - 15 * monsters AS part2;
