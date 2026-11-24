import StrapLogCore
import SwiftUI

/// The Record tab: Home while idle, Recording while a recording is open (including one resumed
/// at launch). The heart in the toolbar is the link at a glance and opens the device sheet.
struct RecordTab: View {
    let model: RecorderModel
    @State private var showingDevice = false

    var body: some View {
        NavigationStack {
            Group {
                if model.isRecording {
                    RecordingView(model: model)
                } else {
                    HomeView(model: model) { showingDevice = true }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Int64.self) { RecordingDetailView(model: model, id: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HeartLinkButton(link: model.link) { showingDevice = true }
                }
                ToolbarItem(placement: .principal) {
                    RecordingTitle(recording: model.activeRecording)
                }
            }
        }
        .sheet(isPresented: $showingDevice) {
            DeviceSheet(model: model).presentationDetents([.medium, .large])
        }
    }
}
