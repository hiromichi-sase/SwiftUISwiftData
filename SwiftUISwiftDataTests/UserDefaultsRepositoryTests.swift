//
//  UserDefaultsRepositoryTests.swift
//  SwiftUISwiftDataTests
//

import Foundation
import Testing

@testable import SwiftUISwiftData

@MainActor
struct UserDefaultsRepositoryTests {
    private func makeDefaults() throws -> (String, UserDefaults) {
        let suiteName = "UserDefaultsRepositoryTests.\(UUID().uuidString)"
        return (suiteName, try #require(UserDefaults(suiteName: suiteName)))
    }

    @Test
    func defaultsAndRanges_areRegisteredWithoutPersistence() throws {
        let (suiteName, defaults) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let repository = UserDefaultsRepository(userDefaults: defaults)

        #expect(repository.getHasLink())
        #expect(repository.getContentFontSize() == 16)
        #expect(repository.getContentLineSpacing() == 0)
        #expect(repository.getTitleLineLimit() == 3)
        #expect(repository.getTitleFontSize() == 16)
        #expect(repository.getTitleLineSpacing() == 0)
        #expect(!repository.getShowInfo())
        #expect(repository.getDefaultTagColor() == "#000000")
        #expect(repository.contentFontSizeRange == 5 ... 100)
        #expect(repository.contentLineSpacingRange == 0 ... 10)
        #expect(repository.titleLineLimitRange == 1 ... 5)
        #expect(repository.titleFontSizeRange == 5 ... 100)
        #expect(repository.titleLineSpacingRange == 0 ... 10)
        #expect(!repository.settingsChanged)
        #expect(defaults.persistentDomain(forName: suiteName)?.isEmpty ?? true)
    }

    @Test
    func existingValues_areReadUsingOriginalKeys() throws {
        let (suiteName, defaults) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(false, forKey: "hasLink")
        defaults.set(Float(22.5), forKey: "contentFontSize")
        defaults.set(Float(2.5), forKey: "contentLineSpacing")
        defaults.set(4, forKey: "titleLineLimit")
        defaults.set(Float(24.5), forKey: "titleFontSize")
        defaults.set(Float(3.5), forKey: "titleLineSpacing")
        defaults.set(true, forKey: "showInfo")
        defaults.set("#ABCDEF", forKey: "defaultTagColor")

        let repository = UserDefaultsRepository(userDefaults: defaults)

        #expect(!repository.getHasLink())
        #expect(repository.getContentFontSize() == 22.5)
        #expect(repository.getContentLineSpacing() == 2.5)
        #expect(repository.getTitleLineLimit() == 4)
        #expect(repository.getTitleFontSize() == 24.5)
        #expect(repository.getTitleLineSpacing() == 3.5)
        #expect(repository.getShowInfo())
        #expect(repository.getDefaultTagColor() == "#ABCDEF")
        #expect(repository.settingsChanged)
    }

    @Test
    func saveAndReset_preserveKeysAndRegistrationDefaults() throws {
        let (suiteName, defaults) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let repository = UserDefaultsRepository(userDefaults: defaults)

        repository.setHasLink(true)
        repository.setContentFontSize(16)
        #expect(defaults.persistentDomain(forName: suiteName)?.isEmpty ?? true)

        repository.setHasLink(false)
        repository.setContentFontSize(20.5)
        repository.setContentLineSpacing(2.5)
        repository.setTitleLineLimit(4)
        repository.setTitleFontSize(21.5)
        repository.setTitleLineSpacing(3.5)
        repository.setShowInfo(true)
        repository.setDefaultTagColor("#123456")

        let domain = try #require(defaults.persistentDomain(forName: suiteName))
        let expectedKeys = [
            "hasLink", "contentFontSize", "contentLineSpacing", "titleLineLimit",
            "titleFontSize", "titleLineSpacing", "showInfo", "defaultTagColor",
        ]
        #expect(Set(domain.keys) == Set(expectedKeys))
        #expect(defaults.bool(forKey: "hasLink") == false)
        #expect(defaults.float(forKey: "contentFontSize") == 20.5)
        #expect(defaults.float(forKey: "contentLineSpacing") == 2.5)
        #expect(defaults.integer(forKey: "titleLineLimit") == 4)
        #expect(defaults.float(forKey: "titleFontSize") == 21.5)
        #expect(defaults.float(forKey: "titleLineSpacing") == 3.5)
        #expect(defaults.bool(forKey: "showInfo"))
        #expect(defaults.string(forKey: "defaultTagColor") == "#123456")

        repository.reset(suiteName: suiteName)

        #expect(defaults.persistentDomain(forName: suiteName)?.isEmpty ?? true)
        #expect(repository.getHasLink())
        #expect(repository.getContentFontSize() == 16)
        #expect(repository.getContentLineSpacing() == 0)
        #expect(repository.getTitleLineLimit() == 3)
        #expect(repository.getTitleFontSize() == 16)
        #expect(repository.getTitleLineSpacing() == 0)
        #expect(!repository.getShowInfo())
        #expect(repository.getDefaultTagColor() == "#000000")
        #expect(!repository.settingsChanged)
    }

    @Test
    func reads_useUserDefaultsTypeConversions() throws {
        let (suiteName, defaults) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set("YES", forKey: "hasLink")
        defaults.set("20.5", forKey: "contentFontSize")
        defaults.set("4", forKey: "titleLineLimit")
        let repository = UserDefaultsRepository(userDefaults: defaults)

        #expect(repository.getHasLink() == defaults.bool(forKey: "hasLink"))
        #expect(repository.getContentFontSize() == defaults.float(forKey: "contentFontSize"))
        #expect(repository.getTitleLineLimit() == defaults.integer(forKey: "titleLineLimit"))
    }
}
