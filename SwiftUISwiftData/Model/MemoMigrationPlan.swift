//
//  MemoMigrationPlan.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/22.
//

import SwiftData

typealias Memo = MemoSchemaV3.Memo
typealias Tag = MemoSchemaV3.Tag

/// 保存済みデータを各バージョンのスキーマへ順に移行する。
enum MemoMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [
            MemoSchemaV1.self,
            MemoSchemaV2.self,
            MemoSchemaV3.self,
        ]
    }

    static var stages: [MigrationStage] {
        [
            migrateV1toV2,
            migrateV2toV3,
        ]
    }

    /// 追加された保護フラグを無効に初期化する。
    static let migrateV1toV2 = MigrationStage.custom(
        fromVersion: MemoSchemaV1.self,
        toVersion: MemoSchemaV2.self,
        willMigrate: nil
    ) { context in
        let memos = try context.fetch(FetchDescriptor<MemoSchemaV2.Memo>())
        for memo in memos {
            memo.protected = false
        }
        try context.save()
    }

    /// メモとタグの関連を空に初期化する。
    static let migrateV2toV3 = MigrationStage.custom(
        fromVersion: MemoSchemaV2.self,
        toVersion: MemoSchemaV3.self,
        willMigrate: nil
    ) { context in
        let memos = try context.fetch(FetchDescriptor<MemoSchemaV3.Memo>())
        for memo in memos {
            memo.tags = []
        }
        let tags = try context.fetch(FetchDescriptor<MemoSchemaV3.Tag>())
        for tag in tags {
            tag.memos = []
        }
        try context.save()
    }
}
