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

    /// テスト・プレビュー用にタグ一覧を直接指定する。
    init(
        tags: [Tag],
        userDefaultsRepository: UserDefaultsRepository
    ) {
        self.tagRepository = nil
        self.userDefaultsRepository = userDefaultsRepository
        self.fetchTagsHandler = { tags }
        self.tags = tags
    }

    /// タグを再取得する。
    ///
    /// 失敗時は既存の一覧を保持してエラーを記録する。
    func retryFetchTags() {
        do {
            tags = try fetchTagsHandler()
            fetchTagsErrorMessage = nil
        }
        catch {
            fetchTagsErrorMessage = error.localizedDescription
        }
    }

    /// 取得に成功し、元の選択から変更されている場合に保存できる。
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
