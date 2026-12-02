// Advent of Code 2020 - Day 4: Passport Processing
// https://adventofcode.com/2020/day/4
// $data = puzzle input. Statements end with ';' at end of line.
// Example 1: part 1 = 2. Example 2 (part 2's invalid then valid passports): part 2 = 4.

CYPHER 25
// each passport: a list of [key, value] fields
LET passports = [p IN split($data, '\n\n') WHERE trim(p) <> '' |
  [f IN split(replace(trim(p), '\n', ' '), ' ') WHERE f <> '' | split(f, ':')]]
LET required = ['byr', 'iyr', 'eyr', 'hgt', 'hcl', 'ecl', 'pid']
LET complete = [p IN passports WHERE all(k IN required WHERE k IN [f IN p | f[0]])]
RETURN size(complete) AS part1,
  size([p IN complete WHERE all(f IN p WHERE
    CASE f[0]
      WHEN 'byr' THEN f[1] =~ '[0-9]{4}' AND 1920 <= toInteger(f[1]) <= 2002
      WHEN 'iyr' THEN f[1] =~ '[0-9]{4}' AND 2010 <= toInteger(f[1]) <= 2020
      WHEN 'eyr' THEN f[1] =~ '[0-9]{4}' AND 2020 <= toInteger(f[1]) <= 2030
      WHEN 'hgt' THEN CASE
        WHEN f[1] =~ '[0-9]+cm' THEN 150 <= toInteger(left(f[1], size(f[1]) - 2)) <= 193
        WHEN f[1] =~ '[0-9]+in' THEN 59 <= toInteger(left(f[1], size(f[1]) - 2)) <= 76
        ELSE false END
      WHEN 'hcl' THEN f[1] =~ '#[0-9a-f]{6}'
      WHEN 'ecl' THEN f[1] IN ['amb', 'blu', 'brn', 'gry', 'grn', 'hzl', 'oth']
      WHEN 'pid' THEN f[1] =~ '[0-9]{9}'
      ELSE true
    END)]) AS part2;
