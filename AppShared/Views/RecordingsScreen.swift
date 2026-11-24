import StrapLogCore
import SwiftUI

/// The Recordings tab: every past recording, newest first under its month. Tap for the detail;
/// swipe to delete, after a confirmation.
struct RecordingsScreen: View {
    let model: RecorderModel
    @State private var pendingDelete: RecordingSummary?

    var body: some View {
        NavigationStack {
            Group {
                if model.recordings.isEmpty {
                    ContentUnavailableView("No recordings yet", systemImage: "waveform.path.ecg",
                                           description: Text("Recordings you keep appear here."))
                } else {
                    list
                }
            }
            .navigationTitle("Recordings")
            .navigationDestination(for: Int64.self) { RecordingDetailView(model: model, id: $0) }
        }
    }

    private var list: some View {
        List {
            ForEach(RecordingMonth.grouping(model.recordings)) { month in
                Section(Formats.recordingMonth(month)) {
                    ForEach(month.recordings) { summary in
                        NavigationLink(value: summary.id) { RecordingRow(summary: summary) }
                            .swipeActions {
                                Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = summary }
                            }
                    }
                }
            }
        }
        .accessibilityIdentifier("recordingsList")
        .deleteConfirmation($pendingDelete) { summary in Task { await model.delete(summary) } }
    }
}
