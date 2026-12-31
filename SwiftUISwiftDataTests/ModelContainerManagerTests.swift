//
//  ModelContainerManagerTests.swift
//  SwiftUISwiftDataTests
//

import Foundation
import SwiftData
import Testing

@testable import SwiftUISwiftData

@MainActor
struct ModelContainerManagerTests {
    private struct SimulatedError: Error {}

    @Test
    func inMemoryContainer_disablesAutosave() {
        let manager = ModelContainerManager(isStoredInMemoryOnly: true)
        guard case .ready(let container) = manager.state else {
            Issue.record("Expected an in-memory container")
            return
        }
        #expect(!container.mainContext.autosaveEnabled)
    }

    @Test
    func migrationFromV1_preservesMemo() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("memos.store")
        let oldSchema = Schema(versionedSchema: MemoSchemaV1.self)
        let oldConfiguration = ModelConfiguration(schema: oldSchema, url: url)
        var originalID: UUID?

        do {
            let original = try ModelContainer(for: oldSchema, configurations: [oldConfiguration])
            let memo = MemoSchemaV1.Memo(title: "Existing", content: "Content", order: 1)
            originalID = memo.id
            original.mainContext.insert(memo)
            try original.mainContext.save()
        }

        let schema = Schema([Memo.self, Tag.self])
        let configuration = ModelConfiguration(schema: schema, url: url)
        let manager = ModelContainerManager(createContainer: {
            try ModelContainer(for: schema, migrationPlan: MemoMigrationPlan.self, configurations: [configuration])
        })
        guard case .ready(let container) = manager.state else {
            if case .failed(let error) = manager.state {
                Issue.record("Migration failed: \(error)")
            }
            return
        }
        let memos = try container.mainContext.fetch(FetchDescriptor<Memo>())
        let memo = try #require(memos.first)
        #expect(memos.count == 1)
        #expect(memo.id == originalID)
        #expect(memo.title == "Existing")
        #expect(memo.content == "Content")
        #expect(memo.order == 1)
        #expect(!memo.protected)
        #expect(memo.tags.isEmpty)
    }

    @Test
    func failureAndRetry_preservesExistingStore() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("memos.store")
        let schema = Schema([Memo.self, Tag.self])
        let configuration = ModelConfiguration(schema: schema, url: url)

        func openStore() throws -> ModelContainer {
            try ModelContainer(
                for: schema,
                migrationPlan: MemoMigrationPlan.self,
                configurations: [configuration]
            )
        }

        do {
            let original = try openStore()
            original.mainContext.insert(Memo(title: "Existing", content: "Content"))
            try original.mainContext.save()
        }

        var attempts = 0
        let manager = ModelContainerManager(createContainer: {
            attempts += 1
            if attempts < 3 { throw SimulatedError() }
            return try openStore()
        })

        guard case .failed(let firstError) = manager.state else {
            Issue.record("Expected initial failure")
            return
        }
        #expect(firstError is SimulatedError)
        #expect(attempts == 1)

        manager.retry()
        guard case .failed(let secondError) = manager.state else {
            Issue.record("Expected retry failure")
            return
        }
        #expect(secondError is SimulatedError)
        #expect(attempts == 2)

        manager.retry()
        guard case .ready(let container) = manager.state else {
            Issue.record("Expected successful retry")
            return
        }
        #expect(attempts == 3)
        #expect(!container.mainContext.autosaveEnabled)
        #expect(try container.mainContext.fetch(FetchDescriptor<Memo>()).map(\.title) == ["Existing"])

        manager.retry()
        #expect(attempts == 3)
    }
}
