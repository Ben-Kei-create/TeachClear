import XCTest

final class TeachClearUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    private func launchIsolated() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments.append("--teachclear-ui-test")
        app.launch()
        return app
    }

    @MainActor
    func testStoreFailureRequiresExplicitRetry() throws {
        let app = XCUIApplication()
        app.launchArguments += ["--teachclear-ui-test", "--teachclear-ui-store-failure"]
        app.launch()
        XCTAssertTrue(app.staticTexts["storage.failure"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["tab.home"].exists)
        app.buttons["storage.retry"].tap()
        XCTAssertTrue(app.buttons["home.recommendation.open"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts["storage.failure"].exists)
    }

    @MainActor
    func testLockedFormulaCardLinksToStudyMaterial() throws {
        let app = launchIsolated()
        XCTAssertTrue(app.buttons["home.recommendation.open"].waitForExistence(timeout: 15))
        app.buttons["tab.cards"].tap()
        let lesson = app.buttons["card.lesson.newton_second_law"]
        XCTAssertTrue(lesson.waitForExistence(timeout: 15))
        for _ in 0..<3 where !lesson.isHittable { app.swipeUp() }
        XCTAssertTrue(lesson.isHittable)
        lesson.tap()
        XCTAssertTrue(app.navigationBars["運動方程式"].waitForExistence(timeout: 15))
    }

    @MainActor
    func testMistakeHistoryOpensDifferentQuestionWithoutChangingRecord() throws {
        let app = launchIsolated()
        let recommendation = app.buttons["home.recommendation.open"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 15))
        recommendation.tap()
        let start = app.buttons["lesson.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        for _ in 0..<5 where !start.isHittable { app.swipeUp() }
        start.tap()
        let reveal = app.buttons["practice.showChoices"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 15))
        reveal.tap()
        let wrong = app.buttons["practice.answer.2 N"]
        XCTAssertTrue(wrong.waitForExistence(timeout: 10))
        for _ in 0..<3 where !wrong.isHittable { app.swipeUp() }
        wrong.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "不正解：2 N")).firstMatch.waitForExistence(timeout: 15))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()
        let progress = app.buttons["tab.progress"]
        XCTAssertTrue(progress.waitForExistence(timeout: 10))
        progress.tap()
        let history = app.buttons["progress.history.open"]
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        let route = app.buttons["history.review.force_composition"]
        XCTAssertTrue(route.waitForExistence(timeout: 15))
        for _ in 0..<3 where !route.isHittable { app.swipeUp() }
        route.tap()
        let different = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "逆向きに 7 N と 3 N")).firstMatch
        XCTAssertTrue(different.waitForExistence(timeout: 15))
    }

    @MainActor
    func testMainTabsOpenRealContent() throws {
        let app = launchIsolated()
        XCTAssertTrue(app.buttons["home.recommendation.open"].waitForExistence(timeout: 15))
        app.buttons["tab.cards"].tap()
        XCTAssertTrue(app.switches["獲得済みのみ"].waitForExistence(timeout: 10))
        app.buttons["tab.progress"].tap()
        XCTAssertTrue(app.staticTexts["全体の学習記録"].waitForExistence(timeout: 10))
        app.buttons["tab.settings"].tap()
        XCTAssertTrue(app.switches["リマインダー通知"].waitForExistence(timeout: 10))
        app.buttons["tab.home"].tap()
        XCTAssertTrue(app.buttons["home.recommendation.open"].waitForExistence(timeout: 10))
        let notebook = app.buttons["home.notebook.open"]
        for _ in 0..<4 where !notebook.isHittable { app.swipeUp() }
        XCTAssertTrue(notebook.waitForExistence(timeout: 10))
        XCTAssertTrue(notebook.isHittable)
        notebook.tap()
        XCTAssertTrue(app.navigationBars["保存したノート"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testTypedNumericAnswerRetriesWithoutGradingThenShowsFeedback() throws {
        let app = launchIsolated()
        let recommendation = app.buttons["home.recommendation.open"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 15))
        recommendation.tap()
        let stickyStart = app.buttons["lesson.start"]
        XCTAssertTrue(stickyStart.waitForExistence(timeout: 10))
        XCTAssertTrue(stickyStart.isHittable, "Practice must be reachable before scrolling the guide")
        let formula = app.staticTexts["lesson.formula"]
        for _ in 0..<4 where !formula.exists { app.swipeUp() }
        XCTAssertTrue(formula.waitForExistence(timeout: 10))
        XCTAssertTrue(formula.label.contains("符号付き"))
        let diagram = app.descendants(matching: .any)["lesson.forceDiagram"].firstMatch
        for _ in 0..<4 where !diagram.exists { app.swipeUp() }
        XCTAssertTrue(diagram.waitForExistence(timeout: 10))
        let result = app.staticTexts["合力：4 N（右向き）"]
        for _ in 0..<3 where !result.exists { app.swipeUp() }
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        let revealReasoning = app.buttons["lesson.reasoning.reveal"]
        for _ in 0..<6 where !revealReasoning.isHittable { app.swipeUp() }
        XCTAssertTrue(revealReasoning.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["lesson.reasoning.explanation"].exists)
        revealReasoning.tap()
        XCTAssertTrue(app.staticTexts["lesson.reasoning.explanation"].waitForExistence(timeout: 10))
        revealReasoning.tap()
        XCTAssertFalse(app.staticTexts["lesson.reasoning.explanation"].exists)
        let start = app.buttons["lesson.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        for _ in 0..<5 where !start.isHittable { app.swipeUp() }
        XCTAssertTrue(start.isHittable)
        start.tap()
        let input = app.descendants(matching: .any)["practice.input"].firstMatch
        let send = app.buttons["practice.send"]
        XCTAssertTrue(app.buttons["practice.showChoices"].waitForExistence(timeout: 15))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        XCTAssertTrue(start.isHittable, "Practice must remain reachable after returning from a question")
        start.tap()
        XCTAssertTrue(app.descendants(matching: .any)["practice.resumed"].firstMatch.waitForExistence(timeout: 15))
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        input.tap()
        input.typeText("8 V")
        send.tap()
        let retry = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "この入力は採点していません")).firstMatch
        XCTAssertTrue(retry.waitForExistence(timeout: 15))
        let review = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "次回復習：")).firstMatch
        XCTAssertFalse(review.exists)
        input.tap()
        input.typeText("8.0 N")
        send.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "正解：8 N")).firstMatch.waitForExistence(timeout: 15))
        XCTAssertTrue(review.waitForExistence(timeout: 10))
    }

    @MainActor
    func testFirstOfflinePracticeShowsFeedbackAndReview() throws {
        let app = launchIsolated()
        let recommendation = app.buttons["home.recommendation.open"]
        XCTAssertTrue(recommendation.waitForExistence(timeout: 15))
        recommendation.tap()
        let start = app.buttons["lesson.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        for _ in 0..<5 where !start.isHittable { app.swipeUp() }
        XCTAssertTrue(start.isHittable)
        start.tap()
        let reveal = app.buttons["practice.showChoices"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 15))
        reveal.tap()
        let answer = app.buttons["practice.answer.8 N"]
        XCTAssertTrue(answer.waitForExistence(timeout: 10))
        for _ in 0..<3 where !answer.isHittable { app.swipeUp() }
        answer.tap()
        let feedback = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "正解：8 N")).firstMatch
        XCTAssertTrue(feedback.waitForExistence(timeout: 15))
        let nextReview = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "次回復習：")).firstMatch
        XCTAssertTrue(nextReview.waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["lesson.start"].waitForExistence(timeout: 10))
        app.navigationBars.buttons.firstMatch.tap()
        let days = app.staticTexts["home.week.activeDays"]
        for _ in 0..<4 where !days.exists { app.swipeUp() }
        XCTAssertTrue(days.waitForExistence(timeout: 15))
        XCTAssertTrue(days.label.contains("1 / 7日"))
        let results = app.staticTexts["home.week.results"]
        for _ in 0..<3 where !results.exists { app.swipeUp() }
        XCTAssertTrue(results.waitForExistence(timeout: 10))
        XCTAssertTrue(results.label.contains("1 / 1 問"))
    }
}
