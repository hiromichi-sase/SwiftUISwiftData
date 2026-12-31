//
//  TagRepositoryTests.swift
//  SwiftUISwiftDataTests
//

import SwiftData
import Testing

@testable import SwiftUISwiftData

@MainActor
struct TagRepositoryTests {
    private struct SimulatedError: Error {}

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: Memo.self,
            Tag.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test
    func add_savesTag() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        let repository = TagRepository(modelContext: context)

        try repository.add(Tag(title: "Saved", color: "#FF0000"))

        #expect(!context.hasChanges)
        let saved = try ModelContext(container).fetch(FetchDescriptor<Tag>())
        #expect(saved.map(\.title) == ["Saved"])
        #expect(saved.first?.color == "#FF0000")
    }

    @Test
    func add_withPendingChanges_preservesThemWithoutSaving() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        var didSave = false
        let repository = TagRepository(modelContext: context) { _ in
            didSave = true
        }
        context.insert(Memo(title: "Pending", content: "Content"))

        #expect(throws: TagRepository.RepositoryError.pendingChanges) {
            try repository.add(Tag(title: "Rejected", color: "#FF0000"))
        }

        #expect(!didSave)
        #expect(context.hasChanges)
        #expect(try context.fetch(FetchDescriptor<Memo>()).map(\.title) == ["Pending"])
        #expect(try context.fetch(FetchDescriptor<Tag>()).isEmpty)
    }

    @Test
    func update_whenSaveFails_rollsBackAndAllowsRetry() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = false
        let tag = Tag(title: "Original", color: "#000000")
        context.insert(tag)
        try context.save()
        var shouldFail = true
        let repository = TagRepository(modelContext: context) { context in
            if shouldFail {
                throw SimulatedError()
            }
            try context.save()
        }

        #expect(throws: SimulatedError.self) {
            try repository.update(tag, title: "Changed", color: "#FF0000")
        }

        #expect(tag.title == "Original")
        #expect(tag.color == "#000000")
        #expect(!context.hasChanges)
        let original = try ModelContext(container).fetch(FetchDescriptor<Tag>())
        #expect(original.first?.title == "Original")
        #expect(original.first?.color == "#000000")

        shouldFail = false
        try repository.update(tag, title: "Changed", color: "#FF0000")

        #expect(!context.hasChanges)
        let saved = try ModelContext(container).fetch(FetchDescriptor<Tag>())
        #expect(saved.first?.title == "Changed")
        #expect(saved.first?.color == "#FF0000")
    }
}
