//
//  BoardHelperTests.swift
//  SudokuCore
//
//  Created by Benjamin Briggs on 26/02/2025.
//


import Testing
@testable import SudokuCore

struct BoardHelperTests {

    // A sample 9x9 matrix for testing partial boards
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

    @Test("cell(at:) returns correct cell")
    @MainActor
    func testCellAt() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        let pos = Puzzle.Index(row: 0, column: 1)
        let cell = board.cell(at: pos)
        #expect(cell.position.row == pos.row)
        #expect(cell.position.column == pos.column)
    }

    @Test("cellPositions(with:) returns correct indices for a given number")
    @MainActor
    func testCellPositionsWithNumber() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        // In sampleGivenCells, the number 5 appears at (0,0), (1,5), and (7,8)
        let expectedPositions: Set<Puzzle.Index> = [
            Puzzle.Index(row: 0, column: 0),
            Puzzle.Index(row: 1, column: 5),
            Puzzle.Index(row: 7, column: 8)
        ]
        let positions = board.cellPositions(with: 5)
        #expect(positions == expectedPositions)
    }

    @Test("cellComplete(at:) returns true when cell is in a completed row")
    @MainActor
    func testCellCompleteWithCompletedRow() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        let pos = Puzzle.Index(row: 0, column: 0)
        let cell = board.cell(at: pos)
        #expect(board.cellComplete(at: cell) == false)
        
        // Mark the row as completed.
        board.completedRows.insert(pos.row)
        #expect(board.cellComplete(at: cell) == true)
    }

    @Test("cellComplete(at:) returns true when cell's value is completed")
    @MainActor
    func testCellCompleteWithCompletedNumber() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        let pos = Puzzle.Index(row: 0, column: 0)
        let cell = board.cell(at: pos)
        #expect(cell.value == 5)
        #expect(board.cellComplete(at: cell) == false)
        
        // Mark the number 5 as completed.
        board.completedNumbers.insert(5)
        #expect(board.cellComplete(at: cell) == true)
    }

    @Test("cellComplete(at:) returns false when no completion criteria are met")
    @MainActor
    func testCellCompleteFalse() {
        let board = Board(
            difficulty: .easy,
            givenCells: sampleGivenCells,
            solution: nil
        )
        // Pick an empty cell, e.g., (2,0)
        let pos = Puzzle.Index(row: 2, column: 0)
        let cell = board.cell(at: pos)
        #expect(board.cellComplete(at: cell) == false)
    }
}
