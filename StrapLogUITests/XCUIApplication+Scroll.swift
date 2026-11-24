import XCTest

extension XCUIApplication {
    /// Scrolls up a quarter of the screen at a time until `element` is on screen. Short drags
    /// from low on the screen, not `swipeUp()`: a full swipe can carry a row in the middle of a
    /// long list past the top in one go, and a drag from the centre lands on the chart, which pans.
    func scroll(to element: XCUIElement, maxSwipes: Int = 20) -> Bool {
        for _ in 0..<maxSwipes {
            if element.exists && element.isHittable { return true }
            let from = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            let to = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
            from.press(forDuration: 0.05, thenDragTo: to)
        }
        return element.exists && element.isHittable
    }
}
