//
//  TagRepository.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/07/16.
//

import Foundation
import SwiftData

final class TagRepository {
    enum RepositoryError: LocalizedError {
        case pendingChanges

        var errorDescription: String? {
            switch self {
                case .pendingChanges:
                    "Cannot save tags while other unsaved changes exist."
            }
        }
    }

    /// テストでは保存処理を差し替えて、失敗を再現できる。
    typealias SaveHandler = (ModelContext) throws -> Void

    let modelContext: ModelContext

    private let saveHandler: SaveHandler
    private let descriptor = FetchDescriptor<Tag>(
        sortBy: [SortDescriptor(\.order)]
    )

    init(
        modelContext: ModelContext,
        saveHandler: @escaping SaveHandler = { context in
            try context.save()
        }
    ) {
        self.modelContext = modelContext
        self.saveHandler = saveHandler
    }

    /// タグを保存された表示順で取得する。
    func tags() throws -> [Tag] {
        try modelContext.fetch(descriptor)
    }

    /// タグを末尾に追加し、表示順を振り直して保存する。
    func add(_ tag: Tag) throws {
        try performChanges {
            let now = Date()
            tag.createdAt = now
            tag.updatedAt = now
            tag.order = try tags().count + 1
            modelContext.insert(tag)
            try reorder()
        }
    }

    func update(_ tag: Tag, title: String, color: String) throws {
        try performChanges {
            tag.title = title
            tag.color = color
            tag.updatedAt = Date()
        }
    }

    func delete(_ tags: [Tag]) throws {
        try performChanges {
            for tag in tags {
                modelContext.delete(tag)
            }
            try reorder()
        }
    }

    func moveTag(from source: [Int], to destination: Int) throws {
        try performChanges {
            var ordered = try tags()
            ordered.move(fromOffsets: source, toOffset: destination)
            assignOrder(for: ordered)
        }
    }

    /// 変更を保存し、失敗した場合はコンテキストを元に戻す。
    private func performChanges(_ changes: () throws -> Void) throws {
        try ModelContextChanges.perform(
            in: modelContext,
            pendingChangesError: RepositoryError.pendingChanges,
            save: saveHandler,
            changes: changes
        )
    }

    private func reorder() throws {
        assignOrder(for: try tags())
    }

    private func assignOrder(for tags: [Tag]) {
        for (index, tag) in tags.enumerated() {
            tag.order = index + 1
        }
    }
}
