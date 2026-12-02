// Repro 2: NEXT seems to pipe its rows as ONE value holding full node copies.
// 250k rows of 2 nodes with 3 small integer properties hit the 256 MB single-value limit
// (with 1 property per node it passes). The same rows through WITH are fine.
UNWIND range(1, 500) AS i CREATE (:P {i: i, x: i % 37, y: i % 53});
// WITH: fine
MATCH (a:P), (c:P) WITH a, c RETURN count(*) AS with_rows;
// NEXT: DataError "This statement tried to build a single value of 256 MB"
MATCH (a:P), (c:P) RETURN a, c NEXT RETURN count(*) AS next_rows;
