/// Passes on recording statuses only: the idle status (`LiveStatus.isRecording` false) reaches
/// the wrapped display as nil, once. For the Watch and the link alert, which mean "a recording
/// is open" by a status and would otherwise show idle HR as a recording or buzz between them.
@MainActor
public final class RecordingOnlyDisplay: LiveStatusDisplay {
    private let display: any LiveStatusDisplay
    private var idle = false

    public init(_ display: any LiveStatusDisplay) {
        self.display = display
    }

    public func show(_ status: LiveStatus?) {
        guard let status, status.isRecording else {
            if !idle { display.show(nil) }
            idle = true
            return
        }
        idle = false
        display.show(status)
    }
}
