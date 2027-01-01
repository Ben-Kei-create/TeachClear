import XCTest

/// A launch smoke test checks the learner-facing ready state rather than capturing an
/// unrelated screenshot repeatedly for automatically generated appearance configurations.
final class TeachClearUITestsLaunchTests: XCTestCase {
    override class var runsForEachTargetApplicationUIConfiguration: Bool { false }

    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    func testLaunch() throws {
        let app = XCUIApplication()
        app.launchArguments.append("--teachclear-ui-test")
        app.launch()

        let ready = app.buttons["home.recommendation.open"]
        XCTAssertTrue(ready.waitForExistence(timeout: 30), "Home must load the initial practice recommendation")
        XCTAssertFalse(app.staticTexts["storage.failure"].exists, "An isolated empty store should open without a recovery error")
    }
}
