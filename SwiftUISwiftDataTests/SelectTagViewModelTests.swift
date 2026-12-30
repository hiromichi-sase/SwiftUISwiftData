//
//  SelectTagViewModelTests.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/07/16.
//

import Foundation
import SwiftData
import Testing

@testable import SwiftUISwiftData

struct SelectTagViewModelTests {
    @MainActor
    @Test
    func fetchTags_failureAndRetry_controlsSaving() throws {
        struct SimulatedFetchError: LocalizedError {
            var errorDescription: String? { "Simulated tag fetch failure" }
        }

        let support = TestDependencySupport()
        defer { support.removeUserDefaults() }
        let container = try ModelContainer(
            for: Memo.self,
            Tag.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let repository = TagRepository(modelContext: container.mainContext)
        let selectedTag = Tag(title: "Selected", color: "#FF0000")
        let anotherTag = Tag(title: "Another", color: "#00FF00")
        try repository.add(selectedTag)
        try repository.add(anotherTag)

        var shouldFail = true
        let viewModel = SelectTagViewModel(
            tagRepository: repository,
            userDefaultsRepository: support.userDefaultsRepository,
            fetchTagsHandler: {
                if shouldFail { throw SimulatedFetchError() }
                return try repository.tags()
            }
        )
        let selectedTags = [selectedTag]
        var selection = viewModel.selectedIDs(from: selectedTags)

        #expect(viewModel.fetchTagsErrorMessage == "Simulated tag fetch failure")
        #expect(viewModel.tags.isEmpty)
        #expect(!viewModel.canSave(selection: selection, selectedTags: selectedTags))
        #expect(!viewModel.canSave(selection: [], selectedTags: selectedTags))
        viewModel.retryFetchTags()
        #expect(viewModel.fetchTagsErrorMessage == "Simulated tag fetch failure")

        shouldFail = false
        viewModel.retryFetchTags()
        #expect(viewModel.fetchTagsErrorMessage == nil)
        #expect(viewModel.tags.map(\.id) == [selectedTag.id, anotherTag.id])
        #expect(!viewModel.canSave(selection: selection, selectedTags: selectedTags))
        viewModel.toggleSelection(&selection, for: anotherTag.id)
        #expect(viewModel.canSave(selection: selection, selectedTags: selectedTags))
        #expect(viewModel.selectedTags(from: selection).map(\.id) == [selectedTag.id, anotherTag.id])

        shouldFail = true
        viewModel.retryFetchTags()
        #expect(viewModel.fetchTagsErrorMessage == "Simulated tag fetch failure")
        #expect(viewModel.tags.map(\.id) == [selectedTag.id, anotherTag.id])
        #expect(!viewModel.canSave(selection: selection, selectedTags: selectedTags))

        shouldFail = false
        viewModel.retryFetchTags()
        #expect(viewModel.canSave(selection: selection, selectedTags: selectedTags))
        #expect(viewModel.selectedTags(from: selection).map(\.id) == [selectedTag.id, anotherTag.id])
    }

    @MainActor
    @Test
    func fetchTags_emptyResult_isNotAnError() throws {
        let support = TestDependencySupport()
        defer { support.removeUserDefaults() }
        let container = try ModelContainer(
            for: Memo.self,
            Tag.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let viewModel = SelectTagViewModel(
            tagRepository: TagRepository(modelContext: container.mainContext),
            userDefaultsRepository: support.userDefaultsRepository
        )

        #expect(viewModel.tags.isEmpty)
        #expect(viewModel.fetchTagsErrorMessage == nil)
        #expect(!viewModel.canSave(selection: [], selectedTags: []))
    }

    @MainActor
    @Test
    func getTitleLineLimit() {
        let titleLineLimit = 3
        let dependency = Dependency()
        defer { dependency.removeUserDefaults() }

        dependency.userDefaultsRepository.setTitleLineLimit(titleLineLimit)
        #expect(dependency.testTarget.titleLineLimit == titleLineLimit)
    }

    @MainActor
    @Test
    func getTitleFontSize() {
        let titleFontSize = Float(16.0)
        let dependency = Dependency()
        defer { dependency.removeUserDefaults() }

        dependency.userDefaultsRepository.setTitleFontSize(titleFontSize)
        #expect(dependency.testTarget.titleFontSize == titleFontSize)
    }

    @MainActor
    @Test
    func getTitleLineSpacing() {
        let titleLineSpacing = Float.zero
        let dependency = Dependency()
        defer { dependency.removeUserDefaults() }

        dependency.userDefaultsRepository.setTitleLineSpacing(titleLineSpacing)
        #expect(dependency.testTarget.titleLineSpacing == titleLineSpacing)
    }

    @MainActor
    @Test
    func toggleSelection_insertsID_whenNotSelected() {
        let dependency = Dependency()
        let id = UUID()
        var selection: Set<UUID> = []

        dependency.testTarget.toggleSelection(&selection, for: id)

        #expect(selection.contains(id) == true)
    }

    @MainActor
    @Test
    func toggleSelection_removesID_whenAlreadySelected() {
        let dependency = Dependency()
        let id = UUID()
        var selection: Set<UUID> = [id]

        dependency.testTarget.toggleSelection(&selection, for: id)

        #expect(selection.contains(id) == false)
    }

    @MainActor
    @Test
    func selectedTags_returnsOnlyMatchedTags() {
        let dependency = Dependency()

        let tagA = Tag(title: "A", color: "#FF0000", order: 1)
        let tagB = Tag(title: "B", color: "#00FF00", order: 2)
        let tagC = Tag(title: "C", color: "#0000FF", order: 3)

        let testTarget = SelectTagViewModel(
            tags: [tagA, tagB, tagC],
            userDefaultsRepository: dependency.userDefaultsRepository
        )

        let selection: Set<UUID> = [tagA.id, tagC.id]
        let result = testTarget.selectedTags(from: selection)

        #expect(result.count == 2)
        #expect(result.map(\.id).contains(tagA.id) == true)
        #expect(result.map(\.id).contains(tagC.id) == true)
        #expect(result.map(\.id).contains(tagB.id) == false)
    }

    @MainActor
    @Test
    func selectedIDs_returnsAllTagIDs() {
        let dependency = Dependency()

        let tagA = Tag(title: "A", color: "#FF0000", order: 1)
        let tagB = Tag(title: "B", color: "#00FF00", order: 2)
        let tagC = Tag(title: "C", color: "#0000FF", order: 3)

        let testTarget = SelectTagViewModel(
            tags: [tagA, tagB, tagC],
            userDefaultsRepository: dependency.userDefaultsRepository
        )

        let result = testTarget.selectedIDs(from: [tagA, tagB, tagC])

        #expect(result.count == 3)
        #expect(result.contains(tagA.id) == true)
        #expect(result.contains(tagB.id) == true)
        #expect(result.contains(tagC.id) == true)
    }

    @MainActor
    @Test
    func selectedIDs_returnsEmptySet_whenInputIsEmpty() {
        let dependency = Dependency()

        let testTarget = SelectTagViewModel(
            tags: [],
            userDefaultsRepository: dependency.userDefaultsRepository
        )

        let result = testTarget.selectedIDs(from: [])

        #expect(result.isEmpty == true)
    }
}

extension SelectTagViewModelTests {
    struct Dependency {
        let testTarget: SelectTagViewModel
        let userDefaultsRepository: UserDefaultsRepository
        private let support: TestDependencySupport

        @MainActor
        init() {
            let support = TestDependencySupport()
            self.support = support
            userDefaultsRepository = support.userDefaultsRepository

            let modelContainerManager = ModelContainerManager(isStoredInMemoryOnly: true)
            let tagRepository = TagRepository(modelContext: modelContainerManager.modelContainer.mainContext)

            testTarget = .init(
                tagRepository: tagRepository,
                userDefaultsRepository: userDefaultsRepository
            )
        }

        func removeUserDefaults() {
            support.removeUserDefaults()
        }
    }
}
