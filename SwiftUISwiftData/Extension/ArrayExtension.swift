//
//  ArrayExtension.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/04.
//

import SwiftUI

extension Array {
    /// 指定されたインデックスの要素を移動する。
    mutating func move(fromOffsets: [Int], toOffset: Int) {
        let source = IndexSet(fromOffsets)
        move(fromOffsets: source, toOffset: toOffset)
    }
}

extension Array where Element == Tag {
    /// 保存された表示順でタグを並べ替える。
    var sortedByOrder: [Tag] {
        sorted { $0.order < $1.order }
    }
}
