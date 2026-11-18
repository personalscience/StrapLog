/// A ranking drawn as one bar per rate (straplog-u0h.4): slowest rate first, each bar's height
/// the rate's swing as a share of the top swing, the rates in the answer's range marked, and
/// the one to pace at. Works for one run's ranking and for the pooled estimate's.
public struct ResonanceCurve: Sendable, Equatable {
    public struct Bar: Sendable, Equatable {
        /// Breaths a minute.
        public let rate: Double
        /// Swing over the top swing, 0–1.
        public let share: Double
        /// Within `ResonanceRanking.rangeFraction` of the top, or between two such rates.
        public let inRange: Bool
        /// The rate to pace at (`ResonanceRanking.center`).
        public let isCenter: Bool

        public init(rate: Double, share: Double, inRange: Bool, isCenter: Bool) {
            self.rate = rate
            self.share = share
            self.inRange = inRange
            self.isCenter = isCenter
        }
    }

    public let bars: [Bar]

    public init(_ ranking: ResonanceRanking) {
        let top = ranking.best.swing, span = ranking.span, center = ranking.center.rate
        bars = ranking.entries.sorted { $0.rate < $1.rate }.map {
            Bar(rate: $0.rate, share: top > 0 ? max(0, min(1, $0.swing / top)) : 0, inRange: span.contains($0.rate),
                isCenter: $0.rate == center)
        }
    }
}
