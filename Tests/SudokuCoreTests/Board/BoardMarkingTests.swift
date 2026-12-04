//
//  BoardMarkingTests.swift
//  SudokuCore
//
//  Created by Benjamin Briggs on 26/02/2025.
//


import Testing
@testable import SudokuCore

struct BoardMarkingTests {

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

    // MARK: - mark(positions:as:)

    @Test("mark(positions:as:) sets value for non-given cells and ignores given cells")
    @MainActor
    func testMark() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        // For a non-given cell (0,2) — it should initially be empty.
        let posEmpty = Puzzle.Index(row: 0, column: 2)
        board.mark(positions: [posEmpty], as: 9)
        let cellEmpty = board.cell(at: posEmpty)
        #expect(cellEmpty.value == 9)
        
        // For a given cell (0,0) with value 5, mark should leave the value unchanged.
        let posGiven = Puzzle.Index(row: 0, column: 0)
        board.mark(positions: [posGiven], as: 8)
        let cellGiven = board.cell(at: posGiven)
        #expect(cellGiven.value == 5)
    }

    // MARK: - incorrectMoves

    @Test("incorrectMoves counts each wrong value placed, not every change made while one is on the board")
    @MainActor
    func testIncorrectMovesCountsPlacements() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: sampleSolution)
        let wrong = Puzzle.Index(row: 0, column: 2)  // 4 in the solution

        board.mark(positions: [wrong], as: 9)
        #expect(board.incorrectMoves == 1)

        // Correct values, an undo, a clear and notes change the board while the 9 is still wrong
        board.mark(positions: [Puzzle.Index(row: 1, column: 1)], as: 7)
        board.mark(positions: [Puzzle.Index(row: 1, column: 2)], as: 2)
        board.undo()
        board.clearCell(at: [Puzzle.Index(row: 1, column: 1)])
        board.pencil(positions: [Puzzle.Index(row: 2, column: 0)], as: 1)
        #expect(board.incorrectMoves == 1)

        // Placing the value the cell already holds isn't another move
        board.mark(positions: [wrong], as: 9)
        #expect(board.incorrectMoves == 1)

        // A second wrong value is a second incorrect move
        board.mark(positions: [Puzzle.Index(row: 0, column: 3)], as: 1)  // 6 in the solution
        #expect(board.incorrectMoves == 2)

        // Correcting a wrong value doesn't take the count back
        board.mark(positions: [wrong], as: 4)
        #expect(board.incorrectMoves == 2)
    }

    @Test("incorrectMoves counts one move when several cells are marked at once")
    @MainActor
    func testIncorrectMovesCountsOnePerMove() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: sampleSolution)
        // Neither cell holds a 9 in the solution
        board.mark(positions: [Puzzle.Index(row: 0, column: 2), Puzzle.Index(row: 0, column: 3)], as: 9)
        #expect(board.incorrectMoves == 1)
    }

    @Test("incorrectMoves stays at zero without a solution to check against")
    @MainActor
    func testIncorrectMovesNeedsSolution() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        board.mark(positions: [Puzzle.Index(row: 0, column: 2)], as: 9)
        #expect(board.incorrectMoves == 0)
    }

    @Test("Restoring a board with a wrong value on it keeps the saved incorrectMoves")
    @MainActor
    func testRestoreKeepsIncorrectMoves() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: sampleSolution)
        var current = sampleGivenCells
        current[0][2] = 9  // 4 in the solution
        board.restore(
            currentState: current,
            simplePencilMarks: .empty(),
            advancedPencilMarks: .empty(),
            backgroundColors: .empty(),
            ruledOutCandidates: .empty(),
            undoStack: [],
            solution: sampleSolution,
            hintsUsed: 0,
            incorrectMoves: 3
        )
        #expect(board.isSolvable == false)
        #expect(board.incorrectMoves == 3)
    }

    @Test("A board corrected in its last cell is solved and solvable")
    @MainActor
    func testIsSolvableAfterCorrectingTheLastCell() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: sampleSolution)
        let empty = Puzzle.Index.allIndices.filter { sampleGivenCells[$0.row][$0.column] == 0 }
        for position in empty.dropLast() {
            board.mark(positions: [position], as: sampleSolution[position.row][position.column])
        }
        let last = empty[empty.count - 1]
        let answer = sampleSolution[last.row][last.column]

        board.mark(positions: [last], as: answer % 9 + 1)
        #expect(board.isSolvable == false)
        #expect(board.isSolved == false)

        board.mark(positions: [last], as: answer)
        #expect(board.isSolved)
        #expect(board.isSolvable)
        #expect(board.incorrectMoves == 1)
    }

    // MARK: - clearCell(at:)

    @Test("clearCell(at:) clears value, pencil marks, advanced pencil marks, ruled out candidates and resets background")
    @MainActor
    func testClearCell() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        // Use a non-given cell, for example (0,2).
        let pos = Puzzle.Index(row: 0, column: 2)
        // First, assign a value and add some marks.
        board.mark(positions: [pos], as: 7)
        board.cells[pos.linerIndex].simplePencilMarks = [1, 2]
        board.cells[pos.linerIndex].advancedPencilMarks = [3, 4]
        board.cells[pos.linerIndex].ruledOutCandidates = [5]
        board.cells[pos.linerIndex].background = Board.Cell.Background(from: 2)
        
        board.clearCell(at: [pos])
        let cell = board.cell(at: pos)
        #expect(cell.value == nil)
        #expect(cell.simplePencilMarks.isEmpty == true)
        #expect(cell.advancedPencilMarks.isEmpty == true)
        #expect(cell.ruledOutCandidates.isEmpty == true)
        #expect(cell.background == .clear)
    }

    // MARK: - pencil(positions:as:)

    @Test("pencil(positions:as:) toggles simple pencil marks")
    @MainActor
    func testPencil() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        let pos = Puzzle.Index(row: 1, column: 2)
        // Initially, the cell should not have the pencil mark.
        board.pencil(positions: [pos], as: 3)
        let cellAfterInsert = board.cell(at: pos)
        #expect(cellAfterInsert.simplePencilMarks.contains(3))
        
        // Calling pencil again should remove the pencil mark.
        board.pencil(positions: [pos], as: 3)
        let cellAfterToggle = board.cell(at: pos)
        #expect(cellAfterToggle.simplePencilMarks.contains(3) == false)
    }

    // MARK: - advancedPencil(positions:as:)

    @Test("advancedPencil(positions:as:) toggles advanced pencil marks")
    @MainActor
    func testAdvancedPencil() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        let pos = Puzzle.Index(row: 2, column: 3)
        board.advancedPencil(positions: [pos], as: 6)
        let cellAfterInsert = board.cell(at: pos)
        #expect(cellAfterInsert.advancedPencilMarks.contains(6))
        
        // Toggle off.
        board.advancedPencil(positions: [pos], as: 6)
        let cellAfterToggle = board.cell(at: pos)
        #expect(cellAfterToggle.advancedPencilMarks.contains(6) == false)
    }

    // MARK: - color(positions:as:)

    @Test("color(positions:as:) toggles cell background")
    @MainActor
    func testColor() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        let pos = Puzzle.Index(row: 3, column: 4)
        let newColor = Board.Cell.Background(from: 4)
        board.color(positions: [pos], as: newColor)
        let cellAfterColor = board.cell(at: pos)
        #expect(cellAfterColor.background == newColor)
        
        // Applying the same color again should reset the background to .clear.
        board.color(positions: [pos], as: newColor)
        let cellAfterToggle = board.cell(at: pos)
        #expect(cellAfterToggle.background == .clear)
    }

    @Test("color(positions:as:) can be undone")
    @MainActor
    func testColorUndo() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        let pos = Puzzle.Index(row: 3, column: 4)
        let newColor = Board.Cell.Background(from: 4)
        board.color(positions: [pos], as: newColor)
        #expect(board.cell(at: pos).background == newColor)

        board.undo()
        #expect(board.cell(at: pos).background == .clear)
    }

    // MARK: - apply(hint:)

    @Test("apply(hint:) with multiple actions is undone in a single step")
    @MainActor
    func testApplyHintAtomicUndo() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        let solvePos = Puzzle.Index(row: 0, column: 2)
        let ruleOutPos = Puzzle.Index(row: 1, column: 1)
        // Seed a pencil mark so the ruleOut action changes state too.
        board.pencil(positions: [ruleOutPos], as: 4)
        let cellsBeforeHint = board.cells

        let hint = HintStep(
            actions: [
                HintAction(position: solvePos, solveAs: 9),
                HintAction(position: ruleOutPos, ruleOut: 4),
            ],
            technique: .nakedSingle
        )
        board.apply(hint: hint)
        #expect(board.cells != cellsBeforeHint)

        board.undo()
        #expect(board.cells == cellsBeforeHint)
    }

    // MARK: - apply(hint:) never targets a given

    @Test("A validation hint that names a given clears the player's clashing cell instead")
    @MainActor
    func testValidationHintRedirectsFromGivenToPlayerCell() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        // Row 0 has a given 7 at column 4. A player 7 at column 2 clashes with it, and
        // the row scan in checkValidity reaches the given second, so the engine's
        // action names the given.
        let playerCell = Puzzle.Index(row: 0, column: 2)
        let givenCell = Puzzle.Index(row: 0, column: 4)
        board.mark(positions: [playerCell], as: 7)

        let hint = try! #require(HintFinder.firstHint(in: board.state))
        #expect(hint.technique == .validation)
        #expect(hint.actions.map(\.position) == [givenCell], "precondition: the engine names the given")

        board.apply(hint: hint)

        #expect(board.cell(at: playerCell).value == nil, "the player's 7 is the mistake")
        #expect(board.cell(at: givenCell).value == 7)
        #expect(board.hintsUsed == 1)
    }

    @Test("A validation hint clears the player's wrong digit, not the right one placed after it")
    @MainActor
    func testValidationHintKeepsTheCorrectPlacement() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: sampleSolution)
        // Row 0's 4 belongs at column 2. The player puts it at column 5 first, then at column 2.
        let wrongCell = Puzzle.Index(row: 0, column: 5)
        let rightCell = Puzzle.Index(row: 0, column: 2)
        board.mark(positions: [wrongCell], as: 4)
        board.mark(positions: [rightCell], as: 4)

        let hint = try! #require(HintFinder.firstHint(in: board.state))
        board.apply(hint: hint)

        #expect(board.cell(at: wrongCell).value == nil)
        #expect(board.cell(at: rightCell).value == 4)
        #expect(HintFinder.findHint(for: .validation, in: board.state) == nil, "one hint mends it")
        #expect(board.hintsUsed == 1)
    }

    @Test("A hint that changes nothing records no undo step")
    @MainActor
    func testNoOpHintRecordsNoUndoStep() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        board.mark(positions: [Puzzle.Index(row: 0, column: 2)], as: 4)
        let stepsBefore = board.undoStack.count

        // Clearing a given, with no player cell clashing with it, can't be carried out.
        board.apply(hint: HintStep(actions: [HintAction(clearPosition: Puzzle.Index(row: 0, column: 0))],
                                   technique: .validation))

        #expect(board.cell(at: Puzzle.Index(row: 0, column: 0)).value == 5)
        #expect(board.undoStack.count == stepsBefore)
        board.undo()
        #expect(board.cell(at: Puzzle.Index(row: 0, column: 2)).value == nil, "undo takes back the real move")
    }

    @Test("Starting over a board without a solution keeps it without one, and a clash hint still works")
    @MainActor
    func testResetKeepsNoSolution() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        board.resetToInitialState()
        #expect(board.solution == nil)

        // Row 0 has a given 5 at column 0.
        board.mark(positions: [Puzzle.Index(row: 0, column: 2)], as: 5)
        let hint = try! #require(HintFinder.findHint(for: .validation, in: board.state))
        #expect(hint.actions.isEmpty == false)
    }

    @Test("apply(hint:) pencils in a candidate")
    @MainActor
    func testApplyHintPencilsIn() {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        let position = Puzzle.Index(row: 0, column: 2)
        board.apply(hint: HintStep(actions: [HintAction(position: position, pencilIn: 4)], technique: .unknown))
        #expect(board.cell(at: position).simplePencilMarks.contains(4))
    }

    @Test("A hint that would clear a given clears the player's clash in its column or box instead",
          arguments: [Puzzle.Index(row: 6, column: 4), Puzzle.Index(row: 2, column: 3)])
    @MainActor
    func testRedirectFromGivenInColumnOrBox(playerCell: Puzzle.Index) {
        let board = Board(difficulty: .easy, givenCells: sampleGivenCells, solution: nil)
        // The given 7 at r1c5 shares column 5 with r7c5 and box 2 with r3c4, but not a row.
        let givenCell = Puzzle.Index(row: 0, column: 4)
        board.mark(positions: [playerCell], as: 7)

        board.apply(hint: HintStep(actions: [HintAction(clearPosition: givenCell)], technique: .validation))

        #expect(board.cell(at: playerCell).value == nil)
        #expect(board.cell(at: givenCell).value == 7)
    }
}
