//
//  BoardStateApplyingTests.swift
//  SudokuCore
//

import Testing

@testable import SudokuCore

struct BoardStateApplyingTests {
    @Test("A solve path through a grid with clashing givens clears one and carries on")
    func solvePathThroughClash() {
        // Row 0 holds 1 twice. Validation clears one copy; the cleared cell must get candidates
        // back, or the path stalls with a dead cell.
        var grid = Solution.empty()
        grid[0] = [1, 2, 3, 4, 5, 6, 7, 8, 1]
        let state = BoardState.fromGrid(grid)
        let hint = try! #require(HintFinder.firstHint(in: state))
        #expect(hint.technique == .validation)

        let next = state.applying(hint)
        let cleared = try! #require(hint.actions.first?.position)
        #expect(next.pencilMarks[cleared.row][cleared.column].isEmpty == false)
        #expect(next.pencilMarks[cleared.row][cleared.column] == next.validOptions[cleared.row][cleared.column])
    }

    @Test("Clearing a digit gives it back to the peers it was keeping it from")
    func clearingRestoresPeers() {
        // The 1 at r1c9 keeps 1 out of column 9 and box 3. Once cleared, r5c9 can hold 1 again,
        // while row 1 still can't: its other 1 stands.
        var grid = Solution.empty()
        grid[0] = [1, 2, 3, 4, 5, 6, 7, 8, 1]
        let state = BoardState.fromGrid(grid)
        #expect(state.pencilMarks[4][8].contains(1) == false)

        let next = state.applying(HintStep(actions: [HintAction(clearPosition: Puzzle.Index(row: 0, column: 8))],
                                           technique: .validation))

        #expect(next.pencilMarks[4][8].contains(1))
        #expect(next.pencilMarks[0][8].contains(1) == false)
        #expect(next.pencilMarks[0][8] == [9])
    }
}
