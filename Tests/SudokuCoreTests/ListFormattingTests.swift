//
//  ListFormattingTests.swift
//  SudokuCore
//

import Testing

@testable import SudokuCore

struct ListFormattingTests {
    @Test("A set or slice of words lists like an array of them")
    func formattedListOfASet() {
        #expect(Set(["one"]).formattedList() == ["one"].formattedList())
        #expect(["one", "two"][...].formattedList() == ["one", "two"].formattedList())
    }
}
