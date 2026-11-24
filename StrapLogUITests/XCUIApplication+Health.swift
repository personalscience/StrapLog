import XCTest

extension XCUIApplication {
    /// Turns on Save recordings to Apple Health from the Settings tab and grants write access on
    /// the system sheet, which appears only until access has been decided once on this simulator.
    func turnOnAppleHealth(file: StaticString = #filePath, line: UInt = #line) {
        openTab("Settings", file: file, line: line)
        let toggle = switches["saveToHealth"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Settings is where Apple Health is turned on",
                      file: file, line: line)
        XCTAssertEqual(toggle.value as? String, "0", "off unless turned on", file: file, line: line)
        toggle.switches.firstMatch.tap()

        let turnOnAll = staticTexts["Turn On All"]
        if turnOnAll.waitForExistence(timeout: 10) {
            turnOnAll.tap()
            buttons["Allow"].firstMatch.tap()
        }
        XCTAssertTrue(toggle.waitForValue("1", timeout: 10), "write access was not granted", file: file, line: line)
        XCTAssertTrue(staticTexts["healthStatus"].waitForLabel(containing: "Allowed", timeout: 5),
                      file: file, line: line)
    }
}
