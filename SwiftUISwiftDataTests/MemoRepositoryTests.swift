//
//  MemoRepositoryTests.swift
//  SwiftUISwiftDataTests
//

import Foundation
import SwiftData
import Testing

@testable import SwiftUISwiftData

@MainActor
struct MemoRepositoryTests {
    private struct SimulatedError: Error {}

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: Memo.self,
            Tag.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test
    func add_savesMemo() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        let repository = MemoRepository(modelContext: context)

        try repository.add(Memo(title: "Saved", content: "Content"))

        #expect(!context.hasChanges)
        let saved = try ModelContext(container).fetch(FetchDescriptor<Memo>())
        #expect(saved.map(\.title) == ["Saved"])
    }

    @Test
    func moveAndDelete_saveConsecutiveOrder() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        let repository = MemoRepository(modelContext: context)
        let first = Memo(title: "First", content: "")
        let second = Memo(title: "Second", content: "")
        let third = Memo(title: "Third", content: "")
        try repository.add(first)
        try repository.add(second)
        try repository.add(third)

        let descriptor = FetchDescriptor<Memo>(sortBy: [SortDescriptor(\.order)])
        try repository.moveMemo(from: [2], to: 0)
        let moved = try ModelContext(container).fetch(descriptor)
        #expect(moved.map(\.title) == ["Third", "First", "Second"])
        #expect(moved.map(\.order) == [1, 2, 3])

        try repository.delete([first])
        let remaining = try ModelContext(container).fetch(descriptor)
        #expect(remaining.map(\.title) == ["Third", "Second"])
        #expect(remaining.map(\.order) == [1, 2])
    }

    @Test
    func add_withPendingChanges_preservesThemWithoutSaving() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        var didSave = false
        let repository = MemoRepository(modelContext: context) { _ in
            didSave = true
        }
        let pending = Memo(title: "Pending", content: "Content")
        context.insert(pending)

        #expect(throws: MemoRepository.RepositoryError.pendingChanges) {
            try repository.add(Memo(title: "Rejected", content: "Content"))
        }

        #expect(!didSave)
        #expect(context.hasChanges)
        #expect(try context.fetch(FetchDescriptor<Memo>()).map(\.title) == ["Pending"])
    }

    @Test
    func update_whenSaveFails_rollsBackAndPropagatesError() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        let memo = Memo(title: "Original", content: "Content")
        context.insert(memo)
        try context.save()
        let repository = MemoRepository(modelContext: context) { _ in
            throw SimulatedError()
        }

        #expect(throws: SimulatedError.self) {
            try repository.update(memo, title: "Changed", content: "Updated", tags: [])
        }

        #expect(memo.title == "Original")
        #expect(memo.content == "Content")
        #expect(!context.hasChanges)
        let saved = try ModelContext(container).fetch(FetchDescriptor<Memo>())
        #expect(saved.map(\.title) == ["Original"])
    }

    @Test
    func changes_whenMutationFails_rollsBackWithoutSaving() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        var didSave = false

        #expect(throws: SimulatedError.self) {
            try ModelContextChanges.perform(
                in: context,
                pendingChangesError: MemoRepository.RepositoryError.pendingChanges,
                save: { _ in didSave = true },
                changes: {
                    context.insert(Memo(title: "Rolled back", content: "Content"))
                    throw SimulatedError()
                }
            )
        }

        #expect(!didSave)
        #expect(!context.hasChanges)
        #expect(try context.fetch(FetchDescriptor<Memo>()).isEmpty)
    }
}
