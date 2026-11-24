import XCTest

/// Save recordings to Apple Health (Settings) against the simulator's real HealthKit: grant write access on the system
/// sheet, record a replayed fixture, stop, and see no error. StrapLog cannot read Health back,
/// so a write HealthKit accepted is as far as a test can see.
final class HealthExportTests: XCTestCase {
    @MainActor
    func testRecordingIsWrittenToAppleHealth() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-replay", "resting", "-speed", "20", "-freshDatabase"]
        app.launch()

        app.turnOnAppleHealth()

        app.openTab("Record")
        app.segmentedControls["activityPicker"].buttons["Other"].tap()
        let name = app.textFields["sessionName"]
        name.tap()
        name.typeText("HEALTH")
        app.buttons["startButton"].tap()
        XCTAssertTrue(app.staticTexts["heartRate"].waitForExistence(timeout: 10))
        sleep(5)
        let stop = app.buttons["stopButton"]
        XCTAssertTrue(app.scroll(to: stop))
        stop.tap()
        let confirm = app.buttons["confirmStop"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.buttons["lastFinished"].waitForExistence(timeout: 10))
        let failure = app.alerts["Something went wrong"]
        XCTAssertFalse(failure.waitForExistence(timeout: 5),
                       failure.exists ? failure.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " | ") : "")
    }
}
