import StrapLogCore
import SwiftUI

/// Four tabs, each with its own navigation: Record (Home, or Recording while one is open),
/// Recordings, Breathe and Settings. The breathing session runs full screen over all of them.
struct RootView: View {
    let model: RecorderModel
    /// The app's guide, shown from Settings; nil hides the row.
    var help: (() -> AnyView)?
    /// Training mode on the Breathe tab; nil hides it.
    var training: TrainingRunner?

    var body: some View {
        TabView(selection: .init(get: { model.tab }, set: { model.tab = $0 })) {
            RecordTab(model: model)
                .tabItem { Label("Record", systemImage: model.isRecording ? "record.circle.fill" : "record.circle") }
                .tag(AppTab.record)
            RecordingsScreen(model: model)
                .tabItem { Label("Recordings", systemImage: "list.bullet") }
                .tag(AppTab.recordings)
            BreatheScreen(model: model, training: training)
                .tabItem { Label("Breathe", systemImage: model.pacer != nil ? "wind.circle.fill" : "wind") }
                .tag(AppTab.breathe)
            SettingsScreen(model: model, help: help, training: training)
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
        .fullScreenCover(isPresented: .init(get: { model.pacerScreenShown }, set: { if !$0 { model.showPacerScreen(false) } })) {
            BreathingSessionScreen(model: model, training: training)
        }
        .sheet(isPresented: .init(get: { model.shareRequest != nil }, set: { if !$0 { model.shareHandled() } })) {
            if let url = model.shareRequest {
                ShareSheet(url: url) { model.shareHandled() }
                    .presentationDetents([.medium, .large])
            }
        }
        .alert("Something went wrong", isPresented: .init(get: { model.errorMessage != nil },
                                                          set: { if !$0 { model.dismissError() } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}
