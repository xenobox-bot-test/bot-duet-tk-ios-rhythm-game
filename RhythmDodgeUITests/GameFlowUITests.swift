import XCTest

@MainActor
final class GameFlowUITests: XCTestCase {
    private func launch(autoPlays: Bool = false, practices: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["RHYTHM_FAST"] = "1"
        if autoPlays {
            app.launchEnvironment["RHYTHM_AUTOPLAY"] = "1"
        }
        if practices {
            app.launchEnvironment["RHYTHM_PRACTICE"] = "1"
        }
        app.launch()
        return app
    }

    private func capture(_ name: String, of app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func assertSeparate(_ elements: [XCUIElement], in app: XCUIApplication) {
        let frames = elements.map(\.frame)
        for (index, frame) in frames.enumerated() {
            XCTAssertFalse(frame.isEmpty, "\(elements[index])")
            XCTAssertTrue(app.frame.contains(frame), "\(elements[index]) \(frame)")
            for other in frames[(index + 1)...] {
                XCTAssertFalse(frame.intersects(other), "\(frame) \(other)")
            }
        }
    }

    func testPauseResumeAndQuit() {
        let app = launch()
        let start = app.buttons["start"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        app.buttons["song-midnight-drive"].tap()
        XCTAssertTrue(app.buttons["song-midnight-drive"].isSelected)
        assertSeparate([app.buttons["song-midnight-drive"], app.buttons["song-red-wave"]], in: app)
        app.buttons["쉬움"].tap()
        capture("1-select", of: app)
        let order = app.buttons["song-order"]
        for title in ["느린 곡부터", "기본 순서"] {
            order.tap()
            let choice = app.buttons[title]
            XCTAssertTrue(choice.waitForExistence(timeout: 10))
            choice.tap()
            XCTAssertTrue(choice.waitForNonExistence(timeout: 10))
            XCTAssertTrue(order.label.contains(title))
        }
        assertSeparate([order, app.buttons["pin"], app.buttons["random-song"], app.staticTexts["clear-progress"]], in: app)
        app.swipeUp(velocity: .fast)
        app.swipeUp(velocity: .fast)
        app.swipeUp(velocity: .fast)
        let last = app.buttons["song-forest-run"]
        last.tap()
        XCTAssertTrue(last.isSelected)
        assertSeparate([app.buttons["song-snowy-night"], last, app.buttons["endless"], app.buttons["courses"], app.buttons["stats"], app.buttons["duel"], app.buttons["쉬움"], start], in: app)
        capture("10-new-songs", of: app)
        app.buttons["stats"].tap()
        let done = app.buttons["stats-done"]
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        capture("12-stats", of: app)
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 10))
        app.buttons["courses"].tap()
        let close = app.buttons["courses-close"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["course-minutes-5"].exists)
        capture("14-courses", of: app)
        let make = app.buttons["make-course"]
        for _ in 0..<4 where !make.exists {
            app.swipeUp()
        }
        XCTAssertTrue(make.waitForExistence(timeout: 10))
        make.tap()
        for id in ["neon-run", "dawn-walk", "midnight-drive"] {
            let song = app.buttons["custom-\(id)"]
            XCTAssertTrue(song.waitForExistence(timeout: 10))
            if !song.isSelected {
                song.tap()
            }
            XCTAssertTrue(song.isSelected)
        }
        capture("15-custom-course", of: app)
        app.buttons["custom-save"].tap()
        XCTAssertTrue(app.buttons["course-custom"].waitForExistence(timeout: 10))
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 10))
        start.tap()

        let pause = app.buttons["pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 10))
        pause.tap()
        let resume = app.buttons["resume"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        let sounds = ["pause-music", "pause-effects", "pause-haptics"].map {
            app.descendants(matching: .any).matching(identifier: $0).firstMatch
        }
        let hidesScore = app.switches["pause-hides-score"]
        assertSeparate([app.staticTexts["pause-status"], resume, app.buttons["restart"], app.buttons["quit"], hidesScore] + sounds, in: app)
        capture("2-paused", of: app)
        let score = app.staticTexts["score"]
        XCTAssertTrue(score.exists)
        hidesScore.switches.firstMatch.tap()
        XCTAssertTrue(score.waitForNonExistence(timeout: 10))
        capture("16-hidden-score", of: app)
        hidesScore.switches.firstMatch.tap()
        XCTAssertTrue(score.waitForExistence(timeout: 10))
        resume.tap()
        XCTAssertTrue(resume.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["countdown"].waitForNonExistence(timeout: 10))

        pause.tap()
        let quit = app.buttons["quit"]
        XCTAssertTrue(quit.waitForExistence(timeout: 10))
        quit.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 10))
    }

    func testPracticeLeadsToTheFirstSong() {
        let app = launch(practices: true)
        let guide = app.staticTexts["practice-guide"]
        XCTAssertTrue(guide.waitForExistence(timeout: 20))
        assertSeparate([app.staticTexts["score"], app.staticTexts["practice-stage"], guide], in: app)
        capture("6-practice", of: app)
        XCTAssertTrue(app.staticTexts["practice-done"].waitForExistence(timeout: 60))
        capture("7-practice-done", of: app)
        app.buttons["practice-start"].tap()
        XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 10))
    }

    func testDailyChallengeStartsFromTheSelectionScreen() {
        let app = launch()
        let daily = app.buttons["daily"]
        XCTAssertTrue(daily.waitForExistence(timeout: 20))
        assertSeparate(
            [app.buttons["skins"], app.buttons["settings"], daily, app.buttons["past-dailies"], app.buttons["song-neon-run"], app.buttons["song-midnight-drive"],
             app.buttons["song-red-wave"], app.buttons["쉬움"], app.buttons["마스터"], app.buttons["practice"], app.buttons["start"]],
            in: app
        )
        capture("8-daily", of: app)
        app.buttons["past-dailies"].tap()
        let close = app.buttons["past-close"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        capture("16-past-dailies", of: app)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 10))
        app.buttons["skins"].tap()
        XCTAssertTrue(app.buttons["skin-arrow"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["skin-arrow"].isSelected)
        XCTAssertTrue(app.buttons["tint-white"].isSelected)
        assertSeparate([app.buttons["tint-white"], app.buttons["tint-pink"], app.staticTexts["tint-hint"], app.buttons["skin-arrow"]], in: app)
        capture("9-skins", of: app)
        app.buttons["skins-done"].tap()
        XCTAssertTrue(app.buttons["skins-done"].waitForNonExistence(timeout: 10))
        daily.tap()
        XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 10))
        app.terminate()
    }

    func testSettingsAreKeptAfterRelaunch() {
        let app = launch()
        let settings = app.buttons["settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 20))
        let song = app.buttons["song-red-wave"]
        song.tap()
        app.buttons["어려움"].tap()
        settings.tap()
        let music = app.switches["music"]
        XCTAssertTrue(music.waitForExistence(timeout: 10))
        let before = music.value as? String
        music.switches.firstMatch.tap()
        let after = music.value as? String
        XCTAssertNotEqual(before, after)
        let fast = app.buttons["1.25×"]
        XCTAssertTrue(fast.isHittable)
        fast.tap()
        XCTAssertTrue(fast.isSelected)
        let neverFails = app.switches["never-fails"]
        let original = neverFails.value as? String
        neverFails.switches.firstMatch.tap()
        XCTAssertNotEqual(neverFails.value as? String, original)
        neverFails.switches.firstMatch.tap()
        XCTAssertEqual(neverFails.value as? String, original)
        capture("5-settings", of: app)
        app.buttons["note-guide"].tap()
        let heart = app.descendants(matching: .any).matching(identifier: "guide-heart").firstMatch
        XCTAssertTrue(heart.waitForExistence(timeout: 10))
        capture("17-note-guide", of: app)
        app.navigationBars["노트와 장애물"].buttons.firstMatch.tap()
        let settingsDone = app.buttons["settings-done"]
        XCTAssertTrue(settingsDone.waitForExistence(timeout: 10))
        settingsDone.tap()

        app.launch()
        XCTAssertTrue(settings.waitForExistence(timeout: 20))
        XCTAssertTrue(song.isSelected)
        XCTAssertTrue(app.buttons["어려움"].isSelected)
        XCTAssertTrue(app.buttons["start"].label.contains("붉은 파도"))
        settings.tap()
        XCTAssertTrue(music.waitForExistence(timeout: 10))
        XCTAssertEqual(music.value as? String, after)
        XCTAssertTrue(fast.isSelected)

        let timing = app.buttons["timing-settings"]
        for _ in 0..<4 where !timing.isHittable {
            app.swipeUp()
        }
        app.buttons["display-settings"].tap()
        XCTAssertTrue(app.switches["timing-bar"].waitForExistence(timeout: 10))
        capture("18-display-settings", of: app)
        app.navigationBars["플레이 화면"].buttons.firstMatch.tap()
        XCTAssertTrue(timing.waitForExistence(timeout: 10))
        timing.tap()
        let calibrate = app.buttons["calibrate"]
        XCTAssertTrue(calibrate.waitForExistence(timeout: 10))
        calibrate.tap()
        let guide = app.staticTexts["calibration-guide"]
        XCTAssertTrue(guide.waitForExistence(timeout: 10))
        assertSeparate([app.staticTexts["score"], guide], in: app)
        capture("13-calibration", of: app)
    }

    func testAutoPlayReachesAPerfectResult() {
        let app = launch(autoPlays: true)
        let score = app.staticTexts["score"]
        XCTAssertTrue(score.waitForExistence(timeout: 20))
        let scored = expectation(for: NSPredicate(format: "label != '0'"), evaluatedWith: score)
        wait(for: [scored], timeout: 20)
        capture("3-play", of: app)
        assertSeparate(
            [app.otherElements["health"], app.buttons["pause"], app.otherElements["progress"], score,
             app.otherElements["fever"]],
            in: app
        )

        let outcome = app.staticTexts["outcome"]
        XCTAssertTrue(outcome.waitForExistence(timeout: 40))
        XCTAssertEqual(outcome.label, "클리어")
        XCTAssertEqual(app.staticTexts["rank"].label, "S")
        capture("4-result", of: app)
        assertSeparate(
            [outcome, app.staticTexts["rank"], app.staticTexts["final-score"], app.staticTexts["best-score"],
             app.staticTexts["full-combo"], app.staticTexts["summary-line"], app.buttons["details"], app.buttons["share"],
             app.buttons["retry"], app.buttons["select-song"], app.buttons["next-song"]],
            in: app
        )
        let chart = app.otherElements["timing-chart"]
        if !chart.exists {
            app.buttons["details"].tap()
        }
        XCTAssertTrue(chart.waitForExistence(timeout: 10))
        assertSeparate([app.staticTexts["summary-line"], app.buttons["details"], chart, app.staticTexts["timing-summary"]], in: app)
        capture("15-details", of: app)

        app.buttons["retry"].tap()
        XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 10))
        let chase = app.staticTexts["chase"]
        XCTAssertTrue(chase.waitForExistence(timeout: 10))
        assertSeparate([app.otherElements["progress"], score, chase], in: app)
        capture("11-chase", of: app)
    }
}
