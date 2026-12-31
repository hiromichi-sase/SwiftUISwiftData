//
//  ModelContainerManager.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/03.
//

import Observation
import SwiftData

/// SwiftData のコンテナと初期化結果を管理する。
@MainActor
@Observable
final class ModelContainerManager {
    enum State {
        case ready(ModelContainer)
        case failed(any Error)
    }

    private(set) var state: State
    private let createContainer: () throws -> ModelContainer

    init(
        isStoredInMemoryOnly: Bool = false,
        createContainer: (() throws -> ModelContainer)? = nil
    ) {
        let factory: () throws -> ModelContainer
        if let createContainer {
            factory = createContainer
        }
        else {
            factory = { try Self.makeContainer(isStoredInMemoryOnly: isStoredInMemoryOnly) }
        }
        self.createContainer = factory
        state = Self.load(using: factory)
    }

    /// 初期化に失敗した場合だけ、同じ設定で再試行する。
    func retry() {
        guard case .failed = state else { return }
        state = Self.load(using: createContainer)
    }

    private static func load(using createContainer: () throws -> ModelContainer) -> State {
        do {
            let container = try createContainer()
            container.mainContext.autosaveEnabled = false
            return .ready(container)
        }
        catch {
            return .failed(error)
        }
    }

    private static func makeContainer(isStoredInMemoryOnly: Bool) throws -> ModelContainer {
        let schema = ModelContainerManager.makeSchema()
        let modelConfiguration = ModelContainerManager.makeModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: isStoredInMemoryOnly
        )

        return try ModelContainer(
            for: schema,
            migrationPlan: MemoMigrationPlan.self,
            configurations: [modelConfiguration]
        )
    }

    private static func makeSchema() -> Schema {
        Schema([
            Memo.self,
            Tag.self,
        ])
    }

    private static func makeModelConfiguration(
        schema: Schema,
        isStoredInMemoryOnly: Bool
    ) -> ModelConfiguration {
        ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: isStoredInMemoryOnly
        )
    }
}
