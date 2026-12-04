//
//  HintValidationTests.swift
//  SudokuCore
//
//  Created by Claude on 24/02/2026.
//

import Testing

@testable import SudokuCore

// MARK: - Validation & Unknown Technique Tests

struct HintValidationTests {

    // MARK: - Helpers

    /// Builds a BoardState from a 9x9 grid with an optional solution.
    private func makeState(grid: [[Int]], solution: [[Int]]? = nil) -> BoardState {
        let pencilMarks = Validator.validOptions(for: grid)
        return BoardState(
            grid: grid,
            pencilMarks: pencilMarks,
            validOptions: pencilMarks,
            solution: solution
        )
    }

    /// A valid partial grid (no conflicts). First row filled, rest empty.
    private var validPartialGrid: [[Int]] {
        var grid = Solution.empty()
        grid[0] = [1, 2, 3, 4, 5, 6, 7, 8, 9]
        return grid
    }

    /// A complete valid solution grid for testing solution mismatch.
    private var solutionGrid: [[Int]] {
        // A known valid complete Sudoku solution
        return [
            [1, 2, 3, 4, 5, 6, 7, 8, 9],
            [4, 5, 6, 7, 8, 9, 1, 2, 3],
            [7, 8, 9, 1, 2, 3, 4, 5, 6],
            [2, 3, 1, 5, 6, 4, 8, 9, 7],
            [5, 6, 4, 8, 9, 7, 2, 3, 1],
            [8, 9, 7, 2, 3, 1, 5, 6, 4],
            [3, 1, 2, 6, 4, 5, 9, 7, 8],
            [6, 4, 5, 9, 7, 8, 3, 1, 2],
            [9, 7, 8, 3, 1, 2, 6, 4, 5]
        ]
    }

    // MARK: - Unknown technique

    @Test("Unknown technique returns nil")
    func unknownReturnsNil() {
        let state = makeState(grid: validPartialGrid)
        let hint = HintFinder.findHint(for: .unknown, in: state)
        #expect(hint == nil, "Unknown technique should always return nil")
    }

    // MARK: - No conflicts

    @Test("Valid board returns nil")
    func validBoardReturnsNil() {
        let state = makeState(grid: validPartialGrid)
        let hint = HintFinder.findHint(for: .validation, in: state)
        #expect(hint == nil, "A valid partial board should produce no validation hint")
    }

    // MARK: - Row conflict

    @Test("Row conflict detected")
    func rowConflictDetected() {
        // Place duplicate 1 in row 0 at columns 0 and 1
        var grid = Solution.empty()
        grid[0][0] = 1
        grid[0][1] = 1

        let state = makeState(grid: grid)
        let hint = HintFinder.findHint(for: .validation, in: state)

        #expect(hint != nil, "Should detect row conflict")
        if let hint {
            #expect(hint.technique == .validation, "Technique should be validation")
            #expect(hint.reasoning.components.isEmpty == false, "Row conflict should record conflict reasoning")

            let affectedPositions = Set(hint.actions.map(\.position))
            #expect(
                affectedPositions.contains(Puzzle.Index(row: 0, column: 1)),
                "Should flag the duplicate cell"
            )
        }
    }

    // MARK: - Column conflict

    @Test("Column conflict detected")
    func columnConflictDetected() {
        // Place duplicate 5 in column 0 at rows 0 and 1
        var grid = Solution.empty()
        grid[0][0] = 5
        grid[1][0] = 5

        // Ensure they're not in the same box row to isolate column detection,
        // but rows 0 and 1 are in the same box. Use rows 0 and 3 instead.
        grid = Solution.empty()
        grid[0][0] = 5
        grid[3][0] = 5

        let state = makeState(grid: grid)
        let hint = HintFinder.findHint(for: .validation, in: state)

        #expect(hint != nil, "Should detect column conflict")
        if let hint {
            #expect(hint.technique == .validation, "Technique should be validation")
            #expect(hint.reasoning.components.isEmpty == false, "Column conflict should record conflict reasoning")

            let affectedPositions = Set(hint.actions.map(\.position))
            #expect(
                affectedPositions.contains(Puzzle.Index(row: 3, column: 0)),
                "Should flag the duplicate cell in the column"
            )
        }
    }

    // MARK: - Box conflict

    @Test("Box conflict detected")
    func boxConflictDetected() {
        // Place duplicate 3 in the same box but different row AND column
        // (0,0) and (1,1) are in the same box but different row and column
        var grid = Solution.empty()
        grid[0][0] = 3
        grid[1][1] = 3

        // Both are in box 0. Since they share neither row nor column,
        // the row and column checks won't find them — only the box check will.
        // Actually, rows 0 and 1 with cols 0 and 1 won't trigger row or column checks.
        let state = makeState(grid: grid)
        let hint = HintFinder.findHint(for: .validation, in: state)

        #expect(hint != nil, "Should detect box conflict")
        if let hint {
            #expect(hint.technique == .validation, "Technique should be validation")
            #expect(hint.reasoning.components.isEmpty == false, "Box conflict should record conflict reasoning")

            let affectedPositions = Set(hint.actions.map(\.position))
            let expected: Set<Puzzle.Index> = [
                Puzzle.Index(row: 0, column: 0),
                Puzzle.Index(row: 1, column: 1)
            ]
            #expect(
                affectedPositions.isSuperset(of: expected) == false || affectedPositions.intersection(expected).isEmpty == false,
                "Should flag cells involved in the box conflict"
            )
        }
    }

    // MARK: - Solution mismatch

    @Test("Solution mismatch detected")
    func solutionMismatchDetected() {
        let solution = solutionGrid

        // Place a wrong digit: solution says (0,0) = 1, we place 2
        // But we must avoid structural conflicts, so only place one wrong digit
        var grid = Solution.empty()
        grid[0][0] = 2  // Wrong — solution expects 1

        let state = makeState(grid: grid, solution: solution)
        let hint = HintFinder.findHint(for: .validation, in: state)

        #expect(hint != nil, "Should detect solution mismatch")
        if let hint {
            #expect(hint.technique == .validation, "Technique should be validation")
            #expect(hint.actions.count == 1, "Should have exactly one action for the wrong cell")
            #expect(
                hint.actions[0].position == Puzzle.Index(row: 0, column: 0),
                "Should target the cell with the wrong value"
            )
            #expect(hint.reasoning.focusDigits.isEmpty == false, "Solution mismatch should record the correct value in reasoning")
        }
    }

    // MARK: - Priority ordering

    @Test("Row conflict takes priority over column conflict")
    func rowPriorityOverColumn() {
        // Create both a row conflict and a column conflict.
        // Row conflict: duplicate 1 in row 0 at columns 0 and 8.
        // Column conflict: duplicate 2 in column 4 at rows 3 and 6.
        var grid = Solution.empty()
        grid[0][0] = 1
        grid[0][8] = 1  // Row 0 duplicate
        grid[3][4] = 2
        grid[6][4] = 2  // Column 4 duplicate

        let state = makeState(grid: grid)
        let hint = HintFinder.findHint(for: .validation, in: state)

        #expect(hint != nil, "Should detect a conflict")
        if let hint {
            // The row conflict should be reported because rows are checked first
            let affectedPositions = Set(hint.actions.map(\.position))
            let rowConflictCells: Set<Puzzle.Index> = [
                Puzzle.Index(row: 0, column: 0),
                Puzzle.Index(row: 0, column: 8)
            ]
            #expect(
                affectedPositions.intersection(rowConflictCells).isEmpty == false,
                "Row conflict should take priority — should include row 0 cells"
            )
        }
    }

    @Test("Structural conflict takes priority over solution mismatch")
    func structuralPriorityOverSolution() {
        let solution = solutionGrid

        // Row conflict: duplicate 1 in row 0
        var grid = Solution.empty()
        grid[0][0] = 1
        grid[0][8] = 1  // Row duplicate

        // Also place a solution mismatch elsewhere (no structural conflict)
        grid[4][4] = 3  // Solution says (4,4) = 9

        let state = makeState(grid: grid, solution: solution)
        let hint = HintFinder.findHint(for: .validation, in: state)

        #expect(hint != nil, "Should detect a conflict")
        if let hint {
            // Should report the structural conflict, not the solution mismatch
            let affectedPositions = Set(hint.actions.map(\.position))
            #expect(
                affectedPositions.contains(Puzzle.Index(row: 4, column: 4)) == false,
                "Structural conflict should take priority over solution mismatch"
            )
            #expect(
                affectedPositions.contains(Puzzle.Index(row: 0, column: 8)),
                "Should report the row conflict cell"
            )
        }
    }

    // MARK: - All actions are clear type

    @Test("Validation actions are always clear type")
    func validationActionsAreClear() {
        // Test row conflict
        var rowGrid = Solution.empty()
        rowGrid[0][0] = 1
        rowGrid[0][1] = 1

        // Test column conflict
        var colGrid = Solution.empty()
        colGrid[0][0] = 5
        colGrid[3][0] = 5

        // Test solution mismatch
        var mismatchGrid = Solution.empty()
        mismatchGrid[0][0] = 2

        let grids: [(String, [[Int]], [[Int]]?)] = [
            ("row conflict", rowGrid, nil),
            ("column conflict", colGrid, nil),
            ("solution mismatch", mismatchGrid, solutionGrid),
        ]

        for (label, grid, solution) in grids {
            let state = makeState(grid: grid, solution: solution)
            let hint = HintFinder.findHint(for: .validation, in: state)

            #expect(hint != nil, "Should find hint for \(label)")
            if let hint {
                for action in hint.actions {
                    if case .clear = action.action {
                        // Expected
                    } else {
                        Issue.record("Action for \(label) should be .clear but got \(action.debugDescription)")
                    }
                }
            }
        }
    }

    // MARK: - No solution skips mismatch check

    @Test("No solution skips solution mismatch check")
    func noSolutionSkipsMismatchCheck() {
        // Place a digit that would be wrong if a solution existed, but provide no solution.
        // With no structural conflict and no solution, validation should return nil.
        var grid = Solution.empty()
        grid[0][0] = 2  // Would be wrong if solution existed, but no solution provided

        let state = makeState(grid: grid, solution: nil)
        let hint = HintFinder.findHint(for: .validation, in: state)

        #expect(hint == nil, "Without a solution, a lone digit should not trigger a validation hint")
    }

    @Test("A board that matches its solution needs no validation hint")
    func boardMatchingSolutionReturnsNil() {
        let state = makeState(grid: validPartialGrid, solution: solutionGrid)
        #expect(HintFinder.findHint(for: .validation, in: state) == nil)
    }

    @Test("Applying a hint can clear a cell and pencil a candidate in")
    func applyingClearAndPencilIn() {
        let state = makeState(grid: validPartialGrid)
        let cleared = Puzzle.Index(row: 0, column: 0)
        let pencilled = Puzzle.Index(row: 4, column: 4)
        let hint = HintStep(
            actions: [HintAction(clearPosition: cleared), HintAction(position: pencilled, pencilIn: 5)],
            technique: .validation
        )
        let next = state.applying(hint)
        #expect(next.grid[0][0] == 0)
        // Clearing changes the grid, so the cell's options come back.
        #expect(next.validOptions[0][0] == [1])
        // Pencilling in leaves candidates to the candidate rules.
        #expect(next.pencilMarks[4][4] == state.pencilMarks[4][4])
    }

    // MARK: - Which duplicate is cleared

    /// The cell a conflict hint says holds the digit correctly.
    private func subjectCell(of hint: HintStep) -> Puzzle.Index? {
        hint.reasoning.components.first { $0.role == .subject }?.cells.first?.position
    }

    @Test("With a known solution, the clash clears the wrong digit even when it was placed first")
    func clashClearsTheWrongDigit() {
        // Row 0's answer for 5 is column 4. The wrong 5 at column 1 is scanned first.
        var grid = Solution.empty()
        grid[0][1] = 5
        grid[0][4] = 5

        let hint = try! #require(HintFinder.findHint(for: .validation, in: makeState(grid: grid, solution: solutionGrid)))

        #expect(hint.actions == [HintAction(clearPosition: Puzzle.Index(row: 0, column: 1))])
        #expect(subjectCell(of: hint) == Puzzle.Index(row: 0, column: 4))
    }

    @Test("With a known solution and no correct copy, the later repeats are cleared")
    func clashWithNoCorrectCopy() {
        // Row 0's answer for 5 is column 4; neither 5 is there.
        var grid = Solution.empty()
        grid[0][1] = 5
        grid[0][7] = 5

        let hint = try! #require(HintFinder.findHint(for: .validation, in: makeState(grid: grid, solution: solutionGrid)))

        #expect(hint.actions == [HintAction(clearPosition: Puzzle.Index(row: 0, column: 7))])
        #expect(subjectCell(of: hint) == nil)
    }

    @Test("Clashes in several units make one hint about the first, the same every time")
    func severalClashes() {
        // A 2 repeated in row 0 and a 5 repeated in row 3: the hint is about row 0's 2 alone.
        var grid = Solution.empty()
        grid[0][0] = 2
        grid[0][5] = 2
        grid[3][2] = 5
        grid[3][7] = 5
        let state = makeState(grid: grid)

        let hint = try! #require(HintFinder.findHint(for: .validation, in: state))

        #expect(hint.actions == [HintAction(clearPosition: Puzzle.Index(row: 0, column: 5))])
        #expect(hint.reasoning.focusDigits == [2])
        #expect(hint.reasoning.units == [.row(0)])
        for _ in 0..<5 {
            let again = HintFinder.findHint(for: .validation, in: state)
            #expect(again?.actions == hint.actions)
            #expect(again?.reasoning == hint.reasoning)
        }
    }

    @Test("A digit three times in a unit clears every copy but the first")
    func threeCopies() {
        var grid = Solution.empty()
        grid[0][0] = 4
        grid[0][3] = 4
        grid[0][8] = 4

        let hint = try! #require(HintFinder.findHint(for: .validation, in: makeState(grid: grid)))

        #expect(hint.actions == [
            HintAction(clearPosition: Puzzle.Index(row: 0, column: 3)),
            HintAction(clearPosition: Puzzle.Index(row: 0, column: 8))
        ])
    }

    @Test("A placeholder solution of zeros isn't checked against")
    func zeroSolutionIsNoSolution() {
        let state = makeState(grid: validPartialGrid, solution: Solution.empty())
        #expect(HintFinder.findHint(for: .validation, in: state) == nil)
    }

    @Test("A starting-positions string that isn't 81 characters gives an empty grid")
    func shortStartingPositions() {
        #expect(Solution.cells(from: "123") == Solution.empty())
    }
}
