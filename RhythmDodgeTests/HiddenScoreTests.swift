import XCTest
@testable import RhythmDodge

final class HiddenScoreTests: XCTestCase {
    func testTheScoreIsShownAtFirst() throws {
        XCTAssertFalse(GameSettings().hidesScore)
        XCTAssertFalse(try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8)).hidesScore)
    }

    func testTheChoiceIsRemembered() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: #function))
        defaults.removePersistentDomain(forName: #function)
        let store = SettingsStore(defaults: defaults)
        var settings = store.load()
        settings.hidesScore = true
        store.save(settings)
        XCTAssertTrue(store.load().hidesScore)
        defaults.removePersistentDomain(forName: #function)
    }
}
