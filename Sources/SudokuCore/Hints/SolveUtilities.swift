//
//  SolveUtilities.swift
//  SudokuCore
//
//  Shared utilities for human-style solving steps.
//

import Foundation

extension BoardState {
    /// Build a BoardState from a 9x9 grid, initializing candidates via Validator
    /// and applying any constraint pruning.
    /// - Parameter assumingUniqueSolution: Pass `true` only when the grid is known to have
    ///   exactly one solution under classic rules; it turns on the uniqueness techniques.
    public static func fromGrid(
        _ grid: [[Int]], constraints: [AnyConstraint] = [], assumingUniqueSolution: Bool = false
    ) -> BoardState {
        var options = Validator.validOptions(for: grid)
        BoardState.pruneToFixpoint(
            candidates: &options, grid: grid, solution: nil, constraints: constraints)
        return BoardState(
            grid: grid,
            pencilMarks: options,
            validOptions: options,
            constraints: constraints,
            assumesUniqueSolution: assumingUniqueSolution
        )
    }

    /// True when every cell is non-zero, there are no classic conflicts,
    /// and every constraint is satisfied.
    public var isSolved: Bool {
        for row in 0..<9 {
            for col in 0..<9 {
                if grid[row][col] == 0 { return false }
            }
        }
        guard Validator.hasNoConflicts(in: grid) else { return false }
        return constraints.allSatisfy { $0.base.violations(in: self).isEmpty }
    }

    /// Apply a hint's actions to produce the next BoardState, recalculating candidates.
    ///
    /// A cleared cell gets every candidate its new options allow, and so do its peers for the
    /// digit it held: nothing could have ruled that digit out of them while it stood there.
    public func applying(_ hint: HintStep) -> BoardState {
        var newGrid = self.grid
        var newPencilMarks = self.pencilMarks
        var gridChanged = false
        var clearedDigits: [(position: Puzzle.Index, digit: Int)] = []

        for action in hint.actions {
            switch action.action {
            case .solveAs(let value):
                newGrid[action.position.row][action.position.column] = value
                newPencilMarks[action.position.row][action.position.column] = []
                gridChanged = true
            case .ruleOut(let value):
                newPencilMarks[action.position.row][action.position.column].remove(value)
            case .ruleIn(let value):
                // Only a valid option comes back: the merge below drops any other.
                newPencilMarks[action.position.row][action.position.column].insert(value)
            case .pencilIn(_):
                break
            case .clear:
                let digit = newGrid[action.position.row][action.position.column]
                guard digit != 0 else { break }
                newGrid[action.position.row][action.position.column] = 0
                // The merge below trims these to the cell's new options.
                newPencilMarks[action.position.row][action.position.column] = Set(1...9)
                clearedDigits.append((action.position, digit))
                gridChanged = true
            }
        }
        for (position, digit) in clearedDigits {
            for peer in LookupTables.cellNeighbours[position.row][position.column]
            where newGrid[peer.row][peer.column] == 0 {
                newPencilMarks[peer.row][peer.column].insert(digit)
            }
        }

        // Elimination-only hints leave the grid untouched, so the valid options
        // derived from it are unchanged — skip the full recompute.
        var validOptions = gridChanged ? Validator.validOptions(for: newGrid) : self.validOptions
        if gridChanged {
            BoardState.pruneToFixpoint(
                candidates: &validOptions, grid: newGrid,
                solution: self.solution, constraints: self.constraints)
        }
        var merged = newPencilMarks
        for row in 0..<9 {
            for col in 0..<9 {
                merged[row][col] = merged[row][col].intersection(validOptions[row][col])
            }
        }

        return BoardState(
            grid: newGrid,
            pencilMarks: merged,
            validOptions: validOptions,
            solution: self.solution,
            constraints: self.constraints,
            assumesUniqueSolution: assumesUniqueSolution
        )
    }
}

extension HintFinder {
    /// Return the first available hint scanning techniques from easiest to hardest.
    ///
    /// `techniques` defaults to the classic set; variant modules append their own
    /// (e.g. `ClassicTechniques.all + KillerSudoku.techniques`). The array is
    /// stable-sorted by difficulty, so callers compose by concatenation.
    public static func firstHint(
        in state: BoardState,
        using techniques: [any HintTechnique] = ClassicTechniques.all
    ) -> HintStep? {
        // The default set (and most caller-built sets) is already in difficulty
        // order — skip the per-call sort allocation on that hot path.
        var isOrdered = true
        for index in 1..<max(techniques.count, 1)
        where techniques[index - 1].info.difficulty > techniques[index].info.difficulty {
            isOrdered = false
            break
        }
        let ordered =
            isOrdered
            ? techniques
            : techniques.sorted { $0.info.difficulty < $1.info.difficulty }
        for technique in ordered {
            if let hint = technique.findHint(in: state) {
                return hint
            }
        }
        return nil
    }

    /// One hint from every technique in `techniques` that applies to `state`, in the array's
    /// order (easiest first for the classic set). Validation is a check, not a technique, and
    /// is left out.
    public static func hints(
        in state: BoardState,
        using techniques: [any HintTechnique] = ClassicTechniques.all
    ) -> [HintStep] {
        techniques
            .filter { $0.info != .validation }
            .compactMap { $0.findHint(in: state) }
    }
}

