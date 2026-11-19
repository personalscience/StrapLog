import Testing
@testable import StrapLogCore

/// straplog-b1i: the session screen says what good looks like, and its `?` explains each part showing.
@Suite("SessionHelp and the gauges' captions")
struct SessionHelpTests {
    @Test("only the parts on screen, in screen order, naming the device")
    func entries() {
        let titles = { (b: Bool, r: Bool, e: Bool) in
            SessionHelp.entries(device: "strap", breath: b, rsa: r, ecg: e).map(\.title)
        }
        #expect(titles(false, false, false) == ["Flower"])
        #expect(titles(true, true, true) == ["Flower", "Breath", "Heart", "Swing", "The line under the gauges", "ECG",
                                             "Heart rate chart", "HR peaks", "Bars"])
        #expect(titles(false, true, false) == ["Flower", "Heart", "Swing", "Heart rate chart", "HR peaks", "Bars"])
        let all = SessionHelp.entries(device: "strap", breath: true, rsa: true, ecg: true)
        #expect(all.first?.body.contains("the strap's motion sensor") == true)
        #expect(all.first { $0.title == "Heart" }?.body.contains("60% or more") == true)
        #expect(all.first { $0.title == "Breath" }?.body.contains("30% or more") == true)
    }

    @Test("the peak verdict in words")
    func judgementWords() {
        #expect([RSAJudgement.onTarget, .near, .off, .noRhythm].map(\.word)
                == ["on target", "close", "off target", "no rhythm yet"])
    }
}
