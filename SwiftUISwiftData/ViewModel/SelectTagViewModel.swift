//
//  SelectTagViewModel.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/07/16.
//

import Foundation
import SwiftData

@Observable
@MainActor
final class SelectTagViewModel {
    typealias FetchTagsHandler = () throws -> [Tag]

    private(set) var tags: [Tag]
    private(set) var fetchTagsErrorMessage: String?
    private let tagRepository: TagRepository?
    private let userDefaultsRepository: UserDefaultsRepository
    private let fetchTagsHandler: FetchTagsHandler

    init(
        tagRepository: TagRepository,
        userDefaultsRepository: UserDefaultsRepository,
        fetchTagsHandler: FetchTagsHandler? = nil
    ) {
        self.tagRepository = tagRepository
        self.userDefaultsRepository = userDefaultsRepository
        self.fetchTagsHandler = fetchTagsHandler ?? { try tagRepository.tags() }
        self.tags = []
        retryFetchTags()
    }

    // For tests / previews
    init(
        tags: [Tag],
        userDefaultsRepository: UserDefaultsRepository
    ) {
        self.tagRepository = nil
        self.userDefaultsRepository = userDefaultsRepository
        self.fetchTagsHandler = { tags }
        self.tags = tags
    }

    func retryFetchTags() {
        do {
            tags = try fetchTagsHandler()
            fetchTagsErrorMessage = nil
        }
        catch {
            fetchTagsErrorMessage = error.localizedDescription
        }
    }

    func canSave(selection: Set<UUID>, selectedTags: [Tag]) -> Bool {
        fetchTagsErrorMessage == nil && selection != selectedIDs(from: selectedTags)
    }

    var titleLineLimit: Int {
        userDefaultsRepository.getTitleLineLimit()
    }

    var titleFontSize: Float {
        userDefaultsRepository.getTitleFontSize()
    }

    var titleLineSpacing: Float {
        userDefaultsRepository.getTitleLineSpacing()
    }

    func toggleSelection(_ selection: inout Set<UUID>, for id: UUID) {
        if selection.contains(id) {
            selection.remove(id)
        }
        else {
            selection.insert(id)
        }
    }

    func selectedTags(from selection: Set<UUID>) -> [Tag] {
        tags.filter { selection.contains($0.id) }
    }

    func selectedIDs(from tags: [Tag]) -> Set<UUID> {
        Set(tags.map(\.id))
    }
}
