// Advent of Code 2025 - Day 3  (ported from github.com/halftermeyer/AoC-2025)
// https://adventofcode.com/2025/day/3

// Split input into individual banks (one string per line)
UNWIND reduce(
  out_joltage = [],
  bank IN [bank IN split($data, '\n') | 
    [battery IN split(bank, '') | toInteger(battery)]   // → list of integers
  ] |
  out_joltage + [
    // For each bank, find the two highest digits, preserving left-most order
    reduce(
      state = {first: 0, second: 0},                     // running best pair
      ix IN range(0, size(bank) - 2) |                  // scan all but last pos
      CASE 
        WHEN bank[ix] > state.first                  // new absolute maximum?
          THEN {
            first:  bank[ix],                             // promote it to tens place
            second: reduce(
                      sec = 0,
                      j IN range(ix+1, size(bank)-1) |    // look ahead for new second
                      CASE WHEN bank[j] > sec THEN bank[j] ELSE sec END
                    )
          }
        ELSE state                                      // nothing better found
      END
    )
  ]
) AS bank_target_digit

// Reconstruct two-digit number and sum everything
WITH bank_target_digit.first * 10 + bank_target_digit.second AS bank_joltage
RETURN sum(bank_joltage) AS part1;

// Same preprocessing: one list of integers per bank
UNWIND reduce(
  out_joltage = [],
  bank IN [bank IN split($data, '\n') | 
    [battery IN split(bank, '') | toInteger(battery)]
  ] |
  out_joltage + [
    // Build list of the 12 greedily chosen digits (with their positions)
    reduce(
      target_digit_list = [{digit: 0, ix: -1}],        // start sentinel
      jx IN range(11, 0, -1) |                         // 12 → 1 (12 times)
      target_digit_list + 
        reduce(
          target_digit = {
            digit: bank[target_digit_list[-1].ix + 1],    // first candidate after previous pick
            ix:    target_digit_list[-1].ix + 1
          },
          ix IN range(target_digit_list[-1].ix + 1, size(bank) - jx - 1) |
          CASE 
            WHEN bank[ix] > target_digit.digit            // found a better digit further right?
              THEN {digit: bank[ix], ix: ix}
            ELSE target_digit
          END
        )
    )
  ]
) AS bank_target_digit

// Convert the 12 chosen digits back into a real integer
WITH reduce(
       bank_joltage = 0,
       ix IN range(1, size(bank_target_digit) - 1) |      // skip sentinel
       bank_joltage + bank_target_digit[ix].digit * toInteger(10^(12 - ix))
     ) AS bank_joltage
RETURN sum(bank_joltage) AS part2;
