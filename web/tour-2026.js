// Advent of Code 2026, told as a tour (web/tour.html). One entry per day: the puzzle in our own words (never the
// puzzle text, never input content) and the idea of the Cypher solution. The code, examples and variants come
// from data.json; a day without an entry here still gets a step, with a generic text.
export const year = 2026;

export const intro = {
  eyebrow: "Advent of Cypher · 2026",
  title: "Advent of Code, as a graph.",
  text: `Every glowing cluster on this tree is one day of Advent of Code 2026, solved in pure Cypher. Each burst in a
    cluster is one version of the solution: the main one, a graph model, a Relate preview feature. Day 1 hangs at the
    foot of the tree and the star waits for the last day.`,
  more: `Every step runs the day's solution on the puzzle's example, live in your browser, on Relate by Neo4j compiled
    to WebAssembly. No server.`,
};

export const outro = {
  eyebrow: "Still to come",
  title: "Merry Christmas, graph people.",
  text: `The unlit ornaments are the days that haven't been solved yet. Every one gets the same treatment when it
    arrives: three Cypher versions, checked on two engines and against an independent Python check.`,
  more: `Open any day in the app to edit the Cypher, paste your own input and watch the graph it builds.`,
};

// used instead of outro once every day of the year is solved
export const outroDone = {
  eyebrow: "All lit",
  title: "Merry Christmas, graph people.",
  text: `Every ornament on the tree is lit: twelve days of Advent of Code 2026, all solved in pure Cypher, each one
    in three versions checked on two engines and against an independent Python check. The star is the last day.`,
  more: `Open any day in the app to edit the Cypher, paste your own input and watch the graph it builds.`,
};

export const days = {
  1: {
    tagline: "Count what's in the dusty shed.",
    puzzle: `The journey starts in a dusty shed, where the Elves have listed every part number they found, one per
      line. Part 1 multiplies the three numbers that come up most often; part 2 the three that come up least.`,
    cypher: `A warm-up for any query language: group by part number, count, order, keep three, and multiply them
      with a reduce. The graph variant makes every line a find pointing at its part, so how common a part is becomes
      its number of incoming relationships.`,
  },
  2: {
    tagline: "Go round the colour wheel, only forwards.",
    puzzle: `A dial goes round six colours, red, orange, yellow, green, blue, violet, always in that order. Reaching
      the next colour of a sequence costs the number of steps forward, and the same colour again costs a full turn.
      Part 1 totals the cost of a given sequence. Part 2 rearranges the same colours to make that total as large as
      possible.`,
    cypher: `One reduce over the characters, carrying the dial's position. Part 2 is greedy: always take the
      furthest colour still available. That is a nested head([...]) that picks the move and updates the stock of
      colours left. The graph variant reads every move's cost off a ring of six colours as shortest paths, then lets a
      dial walk the longest steps, one colour per round.`,
  },
  3: {
    tagline: "Find the squares hidden in the fog.",
    puzzle: `The Elves need petrichor from a natural forest. A planted forest gives itself away: its evenly spaced
      trees form squares. Part 1 counts every square with a tree on each corner, sides along the grid. Part 2 counts
      them at any rotation.`,
    cypher: `Part 1 reduces each row to its pairs of trees, keyed column × 1000 + gap, and counts a square at its
      bottom edge when the same pair appeared gap rows above. Part 2 starts from a corner and an edge vector, and keeps
      only one quadrant of vectors so that each square is counted exactly once. The graph variant does it as a
      MATCH pattern.`,
  },
  4: {
    tagline: "Reprint the damaged barcodes.",
    puzzle: `Shipping containers at the North Pole port have damaged barcodes, with some colours unreadable. The
      printer repeats a short list of instructions, so a barcode is cheapest to reprint with the shortest period that
      matches every colour still readable. Part 2: the whole document was one barcode of about 20,000 colours.`,
    cypher: `A period p works when each slot agrees with the known colours p, 2p, 3p further along. Periods are tried
      in order, and any() stops at the first clash, which comes early for every wrong period. The graph variant
      stores the clashes as relationships.`,
  },
  5: {
    tagline: "Program a very strange microwave.",
    puzzle: `In a factory, the Elves can't set the cooking time on a microwave whose buttons append digits, multiply,
      divide, swap one digit for another, read the number as octal, or delete the last digit. Part 1: every number
      reachable in three presses. Part 2: any number of presses, on a screen that holds four digits at most.`,
    cypher: `A breadth-first search in one list comprehension: each round presses every button on every value seen
      so far and keeps the distinct results. In part 2 the rounds run until one adds nothing; at most 10,000 values
      can exist. The graph variant makes each value a node and each press a relationship.`,
  },
  6: {
    tagline: "Untangle the airfield lights.",
    puzzle: `The new lighting system of an airfield is a square grid of lights, each wired to its neighbours, but it
      comes as a scrambled list of IDs and wires. Part 1 finds the light in the middle. Part 2 lays the grid out
      with lights 1, 2 and 3 at given coordinates and asks where light 2026 lands.`,
    cypher: `The 4 corners are the only lights with 2 wires, and the middle one is the only light exactly side − 1
      away from all of them: four breadth-first searches. Part 2 reads coordinates off the distances to two corners,
      then tries the 8 orientations of a square. The graph variant uses SHORTEST paths, and another peels the grid
      like an onion.`,
  },
  7: {
    tagline: "Dig where the X marks the spot.",
    puzzle: `At the foot of a volcano, a list of instructions places each location relative to others: at fixed
      coordinates, a fixed offset from another one, or halfway between two. Part 1 locates the backup shovel. Part 2
      locates the giant X, which is tied only to other unknown locations.`,
    cypher: `Part 1 propagates what is known, round after round, until the shovel is placed. Part 2 turns every line
      into a linear equation and runs Gauss-Jordan elimination on sparse rows, in a reduce. The graph variant runs the
      same elimination on nodes and relationships.`,
  },
  8: {
    tagline: "Read a password that is never written down.",
    puzzle: `The password for a mountain pass comes from a seed of a few letters: each step appends a mirrored chunk
      of what came before, one letter longer than the last. Part 1 reads eight letters from a given position. Part 2
      moves that position 100 trillion letters further.`,
    cypher: `The string is never built. Each letter past the seed is a copy of a much earlier letter, at a position
      given by a formula, so about eight jumps bring any position back to the seed. Part 2 costs the same as part 1.
      The graph variant walks COPY_OF relationships; the preview variant builds that walk as a path.`,
  },
  9: {
    tagline: "Repair the ice-cream machine.",
    puzzle: `The soft-serve machine's mainboard has damaged traces, each one a pipe-like shape between neighbouring
      tiles. Part 1 deduces every shape the neighbours allow. Part 2 adds that all the traces form one closed loop, and
      that settles the rest.`,
    cypher: `Constraint propagation over 6-bit sets of shapes: rounds repeat until nothing changes. Part 2 works on
      the edges: a trace has exactly two connections, and an edge that would close a loop too early is ruled out.
      Finding a path's far end uses pointer doubling, 2^15 steps in 15 rounds.`,
  },
  10: {
    tagline: "Get the robots home across the ice.",
    puzzle: `On a frozen lake, robots in mazes must all reach shelters before time crystals can be harvested. Part 1
      moves each robot on its own. Part 2 uses broadcast mode: one instruction moves every robot of a group at once,
      and the answer is the fewest instructions.`,
    cypher: `The walls cut each region into trees with one robot and one shelter, so part 1 is a sum of distances.
      Part 2 searches the robots' joint positions, millions of them, keeping only those that can still finish in
      time. The graph variant runs A* with every joint position as a node.`,
  },
  11: {
    tagline: "Run the warehouse software backwards.",
    puzzle: `Coffee killed the only computer that runs the warehouse software: a machine with one accumulator and
      two instructions, add a number or subtract the accumulator from one, each optionally guarded by a comparison.
      Part 1 runs the program by hand on item 2026. Part 2 turns it around: count every location ID, negative ones
      included, that the program sends to 2026.`,
    cypher: `Part 1 is a single reduce over the parsed lines. Part 2 counts hundreds of trillions of IDs without
      listing one: the reduce carries how many IDs sit on each accumulator value, as a step function of about a
      hundred segments. Each instruction shifts or mirrors the segments where it runs, and a sweep over their
      sorted ends (coll.sort) adds up the ones that land on each other. The graph variant walks the program as a
      chain of :Add / :Sub nodes and keeps the segments as nodes.`,
  },
  12: {
    tagline: "Walk across a workshop that holds itself.",
    puzzle: `Santa's workshop is space-warped: every room type is a template of other rooms, and a room can also be
      laid out as a small maze with one door in the middle of each wall. Starting from room T, eight rounds of
      expansion give a map ten million times wider than a room. The question: the fewest steps from its left edge
      to its right edge.`,
    cypher: `The map is never built. Expanded once more, a room still has its four doors, so the solution carries a
      4 x 4 door-to-door distance matrix per room type and per level, nine levels deep. Inside a template the rooms
      that can be reached form a tree, so each route is a fixed sum of the level below. The graph variant finds the
      routes with ANY SHORTEST over door nodes, and found two Relate bugs along the way.`,
  },
};
