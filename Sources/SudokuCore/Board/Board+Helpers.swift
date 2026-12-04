//
//  BoardHelpers.swift
//  Sudoku-Blue
//
//  Created by Benjamin Briggs on 05/02/2025.
//
import Foundation

extension Board {
    public func cell(at position: Puzzle.Index) -> Board.Cell {
        let cell = cells[position.row * 9 + position.column]
        assert(cell.position == position)
        return cell
    }

    public func cellPositions(with number: Int) -> Set<Puzzle.Index> {
        cells
            .filter { $0.value == number}
            .reduce(into: Set<Puzzle.Index>()) { $0.insert($1.position) }
    }

    public func cellComplete(at cell: Board.Cell) -> Bool {
        completedRows.contains(cell.position.row) ||
        completedColumns.contains(cell.position.column) ||
        completedHouses.contains(cell.position.houseNumber) ||
        completedNumbers.contains(cell.value ?? 0)
    }
}
