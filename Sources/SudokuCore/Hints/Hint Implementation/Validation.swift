//
//  HintFinder+Validation.swift
//  SudokuCore
//
//  Created by Benjamin Briggs on 27/02/2025.
//
import Foundation

// MARK: - Validation Technique
extension HintFinder {
    /// Checks the board for conflicts, incorrect placements and ruled-out answers, returning a
    /// hint if any are found.
    ///
    /// The check proceeds in priority order:
    /// 1. A digit repeated within a **row**, then a **column**, then a **3x3 box (house)**. Only
    ///    the first unit with a repeat, and the first digit repeated in it, make the hint.
    /// 2. If a solution is available, cells whose value differs from the solution.
    /// 3. If a solution is available, the first empty cell whose answer is a valid option but
    ///    missing from its candidates, because it has been ruled out.
    ///
    /// A wrong number comes before a ruled-out answer: it is the more basic mistake, and it can
    /// itself be what leaves an answer invalid.
    ///
    /// - Parameter state: The current board state snapshot to validate.
    /// - Returns: A `HintStep` with a `clearPosition` action for the offending cell(s), or a
    ///   `ruleIn` action for a ruled-out answer, or `nil` if the board is valid.
    static func checkValidity(in state: BoardState) -> HintStep? {
        let solution = state.knownSolution
        if let conflict = firstConflict(in: state.grid) {
            return conflictHint(for: conflict, solution: solution, state: state)
        }

        guard let solution else { return nil }
        for row in 0..<9 {
            for col in 0..<9 {
                let value = state.grid[row][col]
                // Only check cells that have been filled
                if value != 0 && value != solution[row][col] {
                    let position = Puzzle.Index(row: row, column: col)
                    let correctValue = solution[row][col]
                    return HintStep(
                        actions: [HintAction(clearPosition: position)],
                        technique: .validation,
                        reasoning: HintReasoning(
                            actions: [HintAction(clearPosition: position)],
                            focusDigits: [correctValue],
                            components: [
                                HintComponent(
                                    role: .subject,
                                    cells: [CellFact(position: position, value: correctValue)]
                                )
                            ]
                        )
                    )
                }
            }
        }

        return ruledOutAnswer(in: state, solution: solution)
    }

    /// A digit placed more than once in one unit.
    private struct Conflict {
        let unit: SudokuUnit
        let digit: Int
        /// Every cell of the unit holding the digit, in grid order.
        let cells: [Puzzle.Index]
    }

    /// The first unit, rows then columns then boxes, holding a digit more than once, and the
    /// first digit found repeated in it.
    private static func firstConflict(in grid: [[Int]]) -> Conflict? {
        for unit in SudokuUnit.allUnits {
            var seen = 0
            for position in unit.positions {
                let value = grid[position.row][position.column]
                guard value != 0 else { continue }
                let bit = 1 << value
                if seen & bit != 0 {
                    // A unit's positions run in grid order.
                    let cells = unit.positions.filter { grid[$0.row][$0.column] == value }
                    return Conflict(unit: unit, digit: value, cells: cells)
                }
                seen |= bit
            }
        }
        return nil
    }

    /// The hint for a repeated digit.
    ///
    /// When the solution is known and one of the cells holds the digit where it belongs, every
    /// other cell is cleared: the player's correct placement stays, whichever was placed first.
    /// Otherwise each repeat after the first is cleared, in grid order.
    private static func conflictHint(
        for conflict: Conflict,
        solution: [[Int]]?,
        state: BoardState
    ) -> HintStep {
        let correctCell = solution.flatMap { solution in
            conflict.cells.first { solution[$0.row][$0.column] == conflict.digit }
        }
        let cleared = if let correctCell {
            conflict.cells.filter { $0 != correctCell }
        } else {
            Array(conflict.cells.dropFirst())
        }
        let actions = cleared.map { HintAction(clearPosition: $0) }

        var components: [HintComponent] = [.constraint(conflict.cells, in: state)]
        // When the solution is known, the correct placement is a fact of the deduction.
        if let correctCell {
            components.append(
                HintComponent(role: .subject, cells: [CellFact(position: correctCell, value: conflict.digit)])
            )
        }

        return HintStep(
            actions: actions,
            technique: .validation,
            reasoning: HintReasoning(
                actions: actions,
                focusDigits: [conflict.digit],
                units: [conflict.unit],
                components: components
            )
        )
    }

    /// A hint for the first empty cell, in row-major order, whose answer is still a valid option
    /// but has been ruled out of its candidates. Every technique trusts the candidates, so one
    /// missing answer is enough to send them to a wrong step.
    ///
    /// One cell per hint, as for a wrong number: the action restores one candidate, and asking
    /// again finds the next.
    ///
    /// The cell is the `.subject`, snapshotted as it is: empty, with the candidates it has left.
    /// That tells it apart from a wrong number, whose subject carries the correct value.
    private static func ruledOutAnswer(in state: BoardState, solution: [[Int]]) -> HintStep? {
        for row in 0..<9 {
            for col in 0..<9 where state.grid[row][col] == 0 {
                let answer = solution[row][col]
                guard state.validOptions[row][col].contains(answer),
                      state.pencilMarks[row][col].contains(answer) == false
                else { continue }
                let position = Puzzle.Index(row: row, column: col)
                let actions = [HintAction(position: position, ruleIn: answer)]
                return HintStep(
                    actions: actions,
                    technique: .validation,
                    reasoning: HintReasoning(
                        actions: actions,
                        focusDigits: [answer],
                        components: [.subject([position], in: state)]
                    )
                )
            }
        }
        return nil
    }
}
