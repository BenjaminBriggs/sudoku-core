//
//  Difficulty.swift
//  SudokuGenerator
//
//  Created by Benjamin Briggs on 15/02/2025.
//
import Foundation

extension PuzzleDifficulty: CustomDebugStringConvertible {
    public var debugDescription: String {
        self.level.debugDescription
    }
}

extension PuzzleDifficulty.Level: CustomDebugStringConvertible {
    public var debugDescription: String {
        switch self {
        case .easy: return "Beginner"
        case .medium: return "Intermediate"
        case .hard: return "Advanced"
        case .expert: return "Expert"
        case .professional: return "Master"
        case .grandmaster: return "Grandmaster"
        case .custom: return "Custom"
        }
    }
}
