//
//  BoardUndoRedoTests.swift
//  SudokuCore
//
//  Created by Benjamin Briggs on 26/02/2025.
//


import Testing
@testable import SudokuCore

struct BoardUndoRedoTests {

    // A sample 9x9 matrix for testing.
    let sampleGivenCells: [[Int]] = [
        [5, 3, 0, 0, 7, 0, 0, 0, 0],
        [6, 0, 0, 1, 9, 5, 0, 0, 0],
        [0, 9, 8, 0, 0, 0, 0, 6, 0],
        [8, 0, 0, 0, 6, 0, 0, 0, 3],
        [4, 0, 0, 8, 0, 3, 0, 0, 1],
        [7, 0, 0, 0, 2, 0, 0, 0, 6],
        [0, 6, 0, 0, 0, 0, 2, 8, 0],
        [0, 0, 0, 4, 1, 9, 0, 0, 5],
        [0, 0, 0, 0, 8, 0, 0, 7, 9]
    ]

    @Test("undo() reverts a marking change")
    @MainActor
    func testUndoRevertsChange() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        // Choose a cell that is not given. In sample, (1,2) is empty.
        let index = Puzzle.Index(row: 1, column: 2)
        #expect(board.cell(at: index).value == nil)
        
        // Mark cell (1,2) as 8. mark(positions:as:) automatically saves state.
        board.mark(positions: [index], as: 8)
        #expect(board.cell(at: index).value == 8)
        
        // Undo the change.
        board.undo()
        #expect(board.cell(at: index).value == nil)
    }

    @Test("Multiple undo/redo operations restore correct board state")
    @MainActor
    func testMultipleUndoRedo() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        // Choose two cells (both initially empty).
        let indexA = Puzzle.Index(row: 1, column: 2)
        let indexB = Puzzle.Index(row: 2, column: 3)
        #expect(board.cell(at: indexA).value == nil)
        #expect(board.cell(at: indexB).value == nil)
        
        // Mark indexA as 7.
        board.mark(positions: [indexA], as: 7)
        #expect(board.cell(at: indexA).value == 7)
        
        // Mark indexB as 3.
        board.mark(positions: [indexB], as: 3)
        #expect(board.cell(at: indexB).value == 3)
        
        // First undo: should revert the change at indexB while indexA remains 7.
        board.undo()
        #expect(board.cell(at: indexB).value == nil)
        #expect(board.cell(at: indexA).value == 7)
        
        // Second undo: should revert the change at indexA.
        board.undo()
        #expect(board.cell(at: indexA).value == nil)
    }

    @Test("saveState does not append duplicate state")
    @MainActor
    func testSaveStateDoesNotDuplicate() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        // Initially, the undo stack should be empty.
        #expect(board.undoStack.count == 0)
        
        // Call saveState once; a state is saved.
        board.saveState()
        #expect(board.undoStack.count == 1)
        
        // Call saveState again without any changes; undoStack should not increase.
        board.saveState()
        #expect(board.undoStack.count == 1)
        
        // Make a change by marking a cell.
        let index = Puzzle.Index(row: 2, column: 5)
        board.mark(positions: [index], as: 8)
        // The stack should still be 1 until the next save
        #expect(board.undoStack.count == 1)

        // Now, undoStack should have increased.
        board.saveState()
        #expect(board.undoStack.count > 1)
    }

    @Test("undo(to:) reverts board to a specific previous state")
    @MainActor
    func testUndoToSpecificStep() throws {
        // Create a board.
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )

        // Mark a non-given cell (at (1,1)) with 7.
        let index1 = Puzzle.Index(row: 1, column: 1)
        board.mark(positions: [index1], as: 7)

        // Save this state as the target step.
        let targetStep = Board.UndoStep(
            cells: board.cells,
            changes: [],
            isValid: board.isValid,
            correctSolution: false
        )

        // Mark another cell (at (1,2)) with 8.
        let index2 = Puzzle.Index(row: 1, column: 2)
        board.mark(positions: [index2], as: 8)
        #expect(board.cell(at: index2).value == 8)

        // Now, undo to the target step.
        try board.undo(to: targetStep)

        // Verify that the board's state matches the target state.
        #expect(board.cells == targetStep.cells)
    }

    // MARK: - No-op edits must not cost an undo step

    @Test("A pencil mark on a filled cell does not push an undo step")
    @MainActor
    func testPencilOnFilledCellDoesNotPushUndoStep() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        let index = Puzzle.Index(row: 1, column: 2)

        board.mark(positions: [index], as: 8)
        #expect(board.undoStack.count == 1)

        // pencil(positions:as:) skips cells that hold a value.
        board.pencil(positions: [index], as: 4)
        #expect(board.cell(at: index).value == 8)
        #expect(board.undoStack.count == 1, "a no-op edit should not record a step")

        // One undo therefore removes the 8, rather than replaying an identical state.
        board.undo()
        #expect(board.cell(at: index).value == nil)
    }

    @Test("Clearing an already-empty cell does not push an undo step")
    @MainActor
    func testClearOnEmptyCellDoesNotPushUndoStep() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        board.mark(positions: [Puzzle.Index(row: 1, column: 2)], as: 8)
        #expect(board.undoStack.count == 1)

        board.clearCell(at: [Puzzle.Index(row: 0, column: 2)])
        #expect(board.undoStack.count == 1)

        board.undo()
        #expect(board.cell(at: Puzzle.Index(row: 1, column: 2)).value == nil)
    }

    @Test("groupingUndo records several edits as one undo step")
    @MainActor
    func testGroupingUndoIsOneStep() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        let first = Puzzle.Index(row: 1, column: 2)
        let second = Puzzle.Index(row: 7, column: 6)
        board.mark(positions: [Puzzle.Index(row: 0, column: 2)], as: 4)
        #expect(board.undoStack.count == 1)

        board.groupingUndo {
            board.mark(positions: [first], as: 2)
            board.mark(positions: [second], as: 3)
        }
        #expect(board.undoStack.count == 2)
        #expect(board.cell(at: first).value == 2)
        #expect(board.cell(at: second).value == 3)

        board.undo()
        #expect(board.cell(at: first).value == nil)
        #expect(board.cell(at: second).value == nil)
        #expect(board.cell(at: Puzzle.Index(row: 0, column: 2)).value == 4)
    }

    @Test("groupingUndo records nothing when the edits change nothing, and nests")
    @MainActor
    func testGroupingUndoNoChangeAndNesting() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        board.groupingUndo {
            board.clearCell(at: [Puzzle.Index(row: 1, column: 2)])
        }
        #expect(board.undoStack.isEmpty)

        board.groupingUndo {
            board.groupingUndo {
                board.mark(positions: [Puzzle.Index(row: 1, column: 2)], as: 2)
            }
            board.mark(positions: [Puzzle.Index(row: 1, column: 1)], as: 7)
        }
        #expect(board.undoStack.count == 1)

        // Edits after the group record their own steps again.
        board.mark(positions: [Puzzle.Index(row: 2, column: 0)], as: 1)
        #expect(board.undoStack.count == 2)
    }

    // MARK: - Checkpoints

    // The solution of `sampleGivenCells`.
    let sampleSolution: [[Int]] = [
        [5, 3, 4, 6, 7, 8, 9, 1, 2],
        [6, 7, 2, 1, 9, 5, 3, 4, 8],
        [1, 9, 8, 3, 4, 2, 5, 6, 7],
        [8, 5, 9, 7, 6, 1, 4, 2, 3],
        [4, 2, 6, 8, 5, 3, 7, 9, 1],
        [7, 1, 3, 9, 2, 4, 8, 5, 6],
        [9, 6, 1, 5, 3, 7, 2, 8, 4],
        [2, 8, 7, 4, 1, 9, 6, 3, 5],
        [3, 4, 5, 2, 8, 6, 1, 7, 9]
    ]

    @Test("Undo straight after setting a checkpoint takes back the move before it")
    @MainActor
    func testUndoAfterCheckpoint() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        let index = Puzzle.Index(row: 1, column: 2)
        board.mark(positions: [index], as: 2)
        _ = board.makeCheckpoint()

        board.undo()

        #expect(board.cell(at: index).value == nil)
    }

    @Test("Undo after a save that changed nothing takes back the move before it")
    @MainActor
    func testUndoAfterEmptySave() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        let index = Puzzle.Index(row: 1, column: 2)
        board.mark(positions: [index], as: 2)
        board.saveState()

        board.undo()

        #expect(board.cell(at: index).value == nil)
        #expect(board.canUndo == false)
    }

    @Test("Restoring a checkpoint undoes every move made since")
    @MainActor
    func testRestoreCheckpoint() throws {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        let first = Puzzle.Index(row: 1, column: 2)
        board.mark(positions: [first], as: 2)
        let checkpoint = board.makeCheckpoint()
        board.mark(positions: [Puzzle.Index(row: 1, column: 1)], as: 7)
        board.pencil(positions: [Puzzle.Index(row: 2, column: 0)], as: 1)
        board.mark(positions: [Puzzle.Index(row: 2, column: 3)], as: 3)

        try board.undo(to: checkpoint)

        #expect(board.cells == checkpoint.cells)
        #expect(board.cell(at: first).value == 2)
        #expect(board.cell(at: Puzzle.Index(row: 1, column: 1)).value == nil)
    }

    @Test("A checkpoint undone past can't be restored")
    @MainActor
    func testCheckpointUndonePast() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        board.mark(positions: [Puzzle.Index(row: 1, column: 2)], as: 2)
        let checkpoint = board.makeCheckpoint()
        board.undo()

        #expect(throws: UndoError.self) { try board.undo(to: checkpoint) }
    }

    @Test("Recovering goes back to the last position that matched the solution")
    @MainActor
    func testRecoverToLastCorrectState() throws {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: sampleSolution)
        let right = Puzzle.Index(row: 0, column: 2)
        let wrong = Puzzle.Index(row: 0, column: 3)
        board.mark(positions: [right], as: 4)
        board.mark(positions: [wrong], as: 2)
        board.mark(positions: [Puzzle.Index(row: 1, column: 1)], as: 7)
        #expect(board.isSolvable == false)

        try board.recoverToLastCorrectState()

        #expect(board.isSolvable)
        #expect(board.cell(at: right).value == 4)
        #expect(board.cell(at: wrong).value == nil)
    }
}
