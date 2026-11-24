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

        app.openTab("Settings")
        let toggle = app.switches["saveToHealth"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Settings is where Apple Health is turned on")
        XCTAssertEqual(toggle.value as? String, "0", "off unless turned on")
        toggle.switches.firstMatch.tap()

        // The sheet only appears until access has been decided once on this simulator.
        let turnOnAll = app.staticTexts["Turn On All"]
        if turnOnAll.waitForExistence(timeout: 10) {
            turnOnAll.tap()
            app.buttons["Allow"].firstMatch.tap()
        }
        XCTAssertTrue(toggle.waitForValue("1", timeout: 10), "write access was not granted")
        XCTAssertTrue(app.staticTexts["healthStatus"].waitForLabel(containing: "Allowed", timeout: 5))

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
