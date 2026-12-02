// Advent of Code 2015 - Day 12: JSAbacusFramework.io  (ported from github.com/halftermeyer/adventofcode)
// https://adventofcode.com/2015/day/12
// AoC 2015 Day 12: JSAbacusio.com
// CS: parsing | Graph: none
// reduce() char-by-char number extractor

CYPHER 25
LET chars = split($data, '')
LET digits = split('0123456789', '')

LET result = reduce(
  s = {sum: 0, current: '', inNumber: false},
  ch IN chars |
  CASE
    WHEN ch IN digits OR (ch = '-' AND NOT s.inNumber)
      THEN {sum: s.sum, current: s.current + ch, inNumber: true}
    WHEN s.inNumber
      THEN {sum: s.sum + toInteger(s.current), current: '', inNumber: false}
    ELSE s
  END
)

LET part1 = CASE WHEN result.inNumber
  THEN result.sum + toInteger(result.current)
  ELSE result.sum
END

// Part 2 (not in the original): same scan with a stack of open containers; an object holding the
// value "red" contributes 0.
LET part2 = head([st IN [reduce(s = {stack: [{sum: 0, red: false}], cur: ''}, i IN range(0, size(chars) - 1) |
  head([ch IN [chars[i]] |
    head([s1 IN [CASE WHEN ch IN digits OR ch = '-' OR s.cur = '' THEN s
                 ELSE {stack: s.stack[0..-1] + [{sum: s.stack[-1].sum + toInteger(s.cur), red: s.stack[-1].red}], cur: ''} END] |
      CASE
        WHEN ch IN digits OR ch = '-' THEN {stack: s1.stack, cur: s1.cur + ch}
        WHEN ch = '{' OR ch = '[' THEN {stack: s1.stack + [{sum: 0, red: false}], cur: ''}
        WHEN ch = '}' OR ch = ']' THEN
          head([top IN [s1.stack[-1]] | head([par IN [s1.stack[-2]] |
            {stack: s1.stack[0..-2] + [{sum: par.sum + CASE WHEN top.red THEN 0 ELSE top.sum END, red: par.red}], cur: ''}])])
        WHEN ch = ':' AND string.join(chars[i..i + 6], '') = ':"red"' THEN
          {stack: s1.stack[0..-1] + [{sum: s1.stack[-1].sum, red: true}], cur: ''}
        ELSE s1
      END])])
)] | st.stack[0].sum + CASE WHEN st.cur <> '' THEN toInteger(st.cur) ELSE 0 END])

RETURN part1, part2;
