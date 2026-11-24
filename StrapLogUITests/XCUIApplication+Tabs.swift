import XCTest

extension XCUIApplication {
    /// Switches to a tab by its title: Record, Recordings, Breathe or Settings.
    func openTab(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let tab = tabBars.buttons[title]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "no \(title) tab", file: file, line: line)
        tab.tap()
    }
}
