//
//  UserDefaultsRepository.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/06/07.
//

import Foundation

/// 表示設定を UserDefaults に保存し、初期値を登録する。
final class UserDefaultsRepository {
    private struct Key<Value: Equatable> {
        let name: String
        let defaultValue: Value
    }

    private struct RangedKey<Value: Comparable> {
        let key: Key<Value>
        let range: ClosedRange<Value>

        init(_ name: String, defaultValue: Value, range: ClosedRange<Value>) {
            key = Key(name: name, defaultValue: defaultValue)
            self.range = range
        }
    }

    private enum Keys {
        static let hasLink = Key(name: "hasLink", defaultValue: true)
        static let contentFontSize = RangedKey("contentFontSize", defaultValue: Float(16), range: 5 ... 100)
        static let contentLineSpacing = RangedKey("contentLineSpacing", defaultValue: Float.zero, range: 0 ... 10)
        static let titleLineLimit = RangedKey("titleLineLimit", defaultValue: 3, range: 1 ... 5)
        static let titleFontSize = RangedKey("titleFontSize", defaultValue: Float(16), range: 5 ... 100)
        static let titleLineSpacing = RangedKey("titleLineSpacing", defaultValue: Float.zero, range: 0 ... 10)
        static let showInfo = Key(name: "showInfo", defaultValue: false)
        static let defaultTagColor = Key(name: "defaultTagColor", defaultValue: "#000000")
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = UserDefaults.standard) {
        self.userDefaults = userDefaults
        register(Keys.hasLink)
        register(Keys.contentFontSize.key)
        register(Keys.contentLineSpacing.key)
        register(Keys.titleLineLimit.key)
        register(Keys.titleFontSize.key)
        register(Keys.titleLineSpacing.key)
        register(Keys.showInfo)
        register(Keys.defaultTagColor)
    }

    private func register<T>(_ key: Key<T>) {
        userDefaults.register(defaults: [key.name: key.defaultValue])
    }

    private func setIfNeeded<T: Equatable>(_ value: T, for key: Key<T>, current: T) {
        guard current != value else { return }
        userDefaults.set(value, forKey: key.name)
    }

    private func hasChangedFromDefault<T: Equatable>(_ value: T, for key: Key<T>) -> Bool {
        key.defaultValue != value
    }

    private func get(_ key: Key<Bool>) -> Bool {
        userDefaults.bool(forKey: key.name)
    }

    private func get(_ key: Key<Float>) -> Float {
        userDefaults.float(forKey: key.name)
    }

    private func get(_ key: Key<Int>) -> Int {
        userDefaults.integer(forKey: key.name)
    }

    private func get(_ key: Key<String>) -> String {
        guard let value = userDefaults.string(forKey: key.name) else {
            fatalError("\(key.name) has no defaultValue")
        }
        return value
    }

    var settingsChanged: Bool {
        guard !hasLinkChanged(getHasLink()) else { return true }
        guard !contentFontSizeChanged(getContentFontSize()) else { return true }
        guard !contentLineSpacingChanged(getContentLineSpacing()) else { return true }
        guard !titleLineLimitChanged(getTitleLineLimit()) else { return true }
        guard !titleFontSizeChanged(getTitleFontSize()) else { return true }
        guard !titleLineSpacingChanged(getTitleLineSpacing()) else { return true }
        guard !showInfoChanged(getShowInfo()) else { return true }
        guard !showDefaultTagColorChanged(getDefaultTagColor()) else { return true }
        return false
    }

    var contentFontSizeRange: ClosedRange<Float> {
        Keys.contentFontSize.range
    }

    var contentLineSpacingRange: ClosedRange<Float> {
        Keys.contentLineSpacing.range
    }

    var titleLineLimitRange: ClosedRange<Int> {
        Keys.titleLineLimit.range
    }

    var titleFontSizeRange: ClosedRange<Float> {
        Keys.titleFontSize.range
    }

    var titleLineSpacingRange: ClosedRange<Float> {
        Keys.titleLineSpacing.range
    }

    /// 指定したスイート、またはアプリの永続ドメイン全体を削除する。
    ///
    /// ドメイン名を特定できない場合は何もしない。
    func reset(suiteName: String? = nil) {
        guard let name = suiteName ?? Bundle.main.bundleIdentifier else { return }
        userDefaults.removePersistentDomain(forName: name)
    }

    func getHasLink() -> Bool {
        get(Keys.hasLink)
    }

    func setHasLink(_ value: Bool) {
        setIfNeeded(value, for: Keys.hasLink, current: getHasLink())
    }

    func getContentFontSize() -> Float {
        get(Keys.contentFontSize.key)
    }

    func setContentFontSize(_ value: Float) {
        setIfNeeded(value, for: Keys.contentFontSize.key, current: getContentFontSize())
    }

    func getContentLineSpacing() -> Float {
        get(Keys.contentLineSpacing.key)
    }

    func setContentLineSpacing(_ value: Float) {
        setIfNeeded(value, for: Keys.contentLineSpacing.key, current: getContentLineSpacing())
    }

    func getTitleLineLimit() -> Int {
        get(Keys.titleLineLimit.key)
    }

    func setTitleLineLimit(_ value: Int) {
        setIfNeeded(value, for: Keys.titleLineLimit.key, current: getTitleLineLimit())
    }

    func getTitleFontSize() -> Float {
        get(Keys.titleFontSize.key)
    }

    func setTitleFontSize(_ value: Float) {
        setIfNeeded(value, for: Keys.titleFontSize.key, current: getTitleFontSize())
    }

    func getTitleLineSpacing() -> Float {
        get(Keys.titleLineSpacing.key)
    }

    func setTitleLineSpacing(_ value: Float) {
        setIfNeeded(value, for: Keys.titleLineSpacing.key, current: getTitleLineSpacing())
    }

    func getShowInfo() -> Bool {
        get(Keys.showInfo)
    }

    func setShowInfo(_ value: Bool) {
        setIfNeeded(value, for: Keys.showInfo, current: getShowInfo())
    }

    func getDefaultTagColor() -> String {
        get(Keys.defaultTagColor)
    }

    func setDefaultTagColor(_ value: String) {
        setIfNeeded(value, for: Keys.defaultTagColor, current: getDefaultTagColor())
    }

    func hasLinkChanged(_ hasLink: Bool) -> Bool {
        hasChangedFromDefault(hasLink, for: Keys.hasLink)
    }

    func contentFontSizeChanged(_ contentFontSize: Float) -> Bool {
        hasChangedFromDefault(contentFontSize, for: Keys.contentFontSize.key)
    }

    func contentLineSpacingChanged(_ contentLineSpacing: Float) -> Bool {
        hasChangedFromDefault(contentLineSpacing, for: Keys.contentLineSpacing.key)
    }

    func titleLineLimitChanged(_ titleLineLimit: Int) -> Bool {
        hasChangedFromDefault(titleLineLimit, for: Keys.titleLineLimit.key)
    }

    func titleFontSizeChanged(_ titleFontSize: Float) -> Bool {
        hasChangedFromDefault(titleFontSize, for: Keys.titleFontSize.key)
    }

    func titleLineSpacingChanged(_ titleLineSpacing: Float) -> Bool {
        hasChangedFromDefault(titleLineSpacing, for: Keys.titleLineSpacing.key)
    }

    func showInfoChanged(_ showInfo: Bool) -> Bool {
        hasChangedFromDefault(showInfo, for: Keys.showInfo)
    }

    func showDefaultTagColorChanged(_ showDefaultTagColor: String) -> Bool {
        hasChangedFromDefault(showDefaultTagColor, for: Keys.defaultTagColor)
    }
}
