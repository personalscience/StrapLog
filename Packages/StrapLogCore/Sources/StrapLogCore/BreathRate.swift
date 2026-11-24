import Foundation

/// Breaths per minute from a recording's `motion` rows, after the fact. The chest's rise and
/// fall tilts the strap, so the per-second gravity vector swings at the breathing rate (the
/// feasibility check in straplog-cef). Per window of `windowS` seconds, stride `strideS`: each
/// axis detrended, the three projected onto their principal axis, and the rate taken as the
/// peak of that projection's spectrum between `lowPerMin` and `highPerMin`. A window counts only
/// if the peak holds `minPeakShare` of the band's power, so movement, posture shifts and a
/// sensor too far from the chest (the armband during a sit, mostly) drop out rather than guess.
///
/// Unlike `BreathTracker`, nothing here needs the pacer: a rate does not care which way is "in".
/// No heart-rate fallback: RR's own ~6/min (Mayer) wave reads as breathing at night.
public struct BreathRate: Sendable, Equatable {
    public static let windowS = 120
    public static let strideS = 60
    /// Rows a window needs (of `windowS`); missing seconds are interpolated.
    public static let minRows = 108
    public static let lowPerMin = 4.0
    /// 1 Hz rows cannot see past 30/min (Nyquist).
    public static let highPerMin = 30.0
    public static let stepPerMin = 0.05
    /// Power within this of the peak counts as the peak's.
    public static let peakHalfWidthPerMin = 1.2
    public static let minPeakShare = 0.5
    /// Windows needed before a session rate is reported.
    public static let minWindows = 3
    /// Share of the session's windows that must count: a few clear minutes in a session that is
    /// otherwise movement (a strength session's rests) are more likely chance than breath.
    public static let minCountingShare = 0.25

    /// One window's verdict.
    public struct Window: Sendable, Equatable {
        public let startMs: Int64
        public let perMinute: Double
        /// Share of the band's power at the peak, 0-1.
        public let peakShare: Double
        public var counts: Bool { peakShare >= BreathRate.minPeakShare }
    }

    /// Median rate over the windows that count.
    public let perMinute: Double
    /// Interquartile range of those windows.
    public let lowQuartile: Double
    public let highQuartile: Double
    /// Windows that counted, i.e. roughly minutes measured.
    public let windows: Int
    /// Windows with enough rows, counted or not: roughly minutes of motion.
    public let ofWindows: Int

    /// Nil with fewer than `minWindows` windows that count, or under `minCountingShare` of them.
    public init?(_ motion: [MotionSecond]) {
        let all = Self.windows(motion)
        let rates = all.filter(\.counts).map(\.perMinute).sorted()
        guard rates.count >= Self.minWindows,
              Double(rates.count) >= Self.minCountingShare * Double(all.count) else { return nil }
        perMinute = Self.quantile(rates, 0.5)
        lowQuartile = Self.quantile(rates, 0.25)
        highQuartile = Self.quantile(rates, 0.75)
        windows = rates.count
        ofWindows = all.count
    }

    /// Every window with enough rows, oldest first. `motion` in time order.
    public static func windows(_ motion: [MotionSecond]) -> [Window] {
        guard let first = motion.first?.secondMs, let last = motion.last?.secondMs else { return [] }
        var out: [Window] = []
        var lo = 0
        var start = first
        while start + Int64(windowS - 1) * 1000 <= last {
            while lo < motion.count, motion[lo].secondMs < start { lo += 1 }
            var hi = lo
            while hi < motion.count, motion[hi].secondMs < start + Int64(windowS) * 1000 { hi += 1 }
            if hi - lo >= minRows, let w = window(motion[lo..<hi], startMs: start) { out.append(w) }
            start += Int64(strideS) * 1000
        }
        return out
    }

    static func window(_ rows: ArraySlice<MotionSecond>, startMs: Int64) -> Window? {
        let t = rows.map { Double($0.secondMs - startMs) / 1000 }
        let grid = (0..<windowS).map(Double.init)
        let axes = [rows.map(\.gxMg), rows.map(\.gyMg), rows.map(\.gzMg)]
            .map { detrended(interpolate(t, $0, at: grid)) }
        let axis = principalAxis(axes)
        let projection = grid.indices.map { i in axis.indices.reduce(0) { $0 + axis[$1] * axes[$1][i] } }
        let hann = grid.indices.map { 0.5 - 0.5 * cos(2 * .pi * Double($0) / Double(windowS - 1)) }
        let x = zip(projection, hann).map(*)
        let power = basis.map { b in
            var re = 0.0, im = 0.0
            for i in x.indices { re += x[i] * b.cos[i]; im -= x[i] * b.sin[i] }
            return re * re + im * im
        }
        let total = power.reduce(0, +)
        guard total > 0, let peak = power.indices.max(by: { power[$0] < power[$1] }) else { return nil }
        let near = power.indices.filter { abs(basis[$0].perMinute - basis[peak].perMinute) <= peakHalfWidthPerMin + 1e-9 }
        return Window(startMs: startMs, perMinute: basis[peak].perMinute, peakShare: near.map { power[$0] }.reduce(0, +) / total)
    }

    /// The spectrum's frequencies and their cosines and sines over a window, computed once:
    /// an overnight recording has ~500 windows.
    static let basis: [(perMinute: Double, cos: [Double], sin: [Double])] = {
        let count = Int(((highPerMin - lowPerMin) / stepPerMin).rounded()) + 1
        return (0..<count).map { k in
            let f = lowPerMin + Double(k) * stepPerMin
            let w = 2 * .pi * f / 60
            return (f, (0..<windowS).map { cos(w * Double($0)) }, (0..<windowS).map { sin(w * Double($0)) })
        }
    }()

    /// Linear interpolation of (t, y) at `at`, clamped at the ends. `t` ascending.
    static func interpolate(_ t: [Double], _ y: [Double], at: [Double]) -> [Double] {
        var j = 0
        return at.map { x in
            while j + 1 < t.count, t[j + 1] <= x { j += 1 }
            if x <= t[0] { return y[0] }
            if j + 1 >= t.count { return y[t.count - 1] }
            let a = (x - t[j]) / (t[j + 1] - t[j])
            return y[j] + a * (y[j + 1] - y[j])
        }
    }

    /// `y` less its least-squares line.
    static func detrended(_ y: [Double]) -> [Double] {
        let n = Double(y.count)
        let mx = (n - 1) / 2
        let my = y.reduce(0, +) / n
        var sxy = 0.0, sxx = 0.0
        for (i, v) in y.enumerated() { sxy += (Double(i) - mx) * (v - my); sxx += (Double(i) - mx) * (Double(i) - mx) }
        let slope = sxx > 0 ? sxy / sxx : 0
        return y.enumerated().map { $1 - my - slope * (Double($0) - mx) }
    }

    /// Unit vector of most variance across `axes` (zero-mean series), by power iteration.
    static func principalAxis(_ axes: [[Double]]) -> [Double] {
        let c = axes.map { a in axes.map { b in zip(a, b).map(*).reduce(0, +) } }
        var v = [1.0, 1.0, 1.0]
        for _ in 0..<50 {
            let w = c.map { row in zip(row, v).map(*).reduce(0, +) }
            let length = w.map { $0 * $0 }.reduce(0, +).squareRoot()
            guard length > 1e-12 else { break }
            v = w.map { $0 / length }
        }
        return v
    }

    /// Linear-interpolated quantile of sorted `x`.
    static func quantile(_ x: [Double], _ q: Double) -> Double {
        let p = q * Double(x.count - 1)
        let i = Int(p)
        return i + 1 < x.count ? x[i] + (p - Double(i)) * (x[i + 1] - x[i]) : x[i]
    }
}
