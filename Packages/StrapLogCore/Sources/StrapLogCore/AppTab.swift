/// The app's four tabs. The model owns the selection (`RecorderModel.tab`) so starting a
/// recording from anywhere (the pacer, the Watch, a Shortcut) can bring Record forward.
public enum AppTab: String, Sendable, CaseIterable {
    case record, recordings, breathe, settings
}
