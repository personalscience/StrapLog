import StrapLogCore
import SwiftUI

/// The breathing session screen explained, part by part (`SessionHelp`), behind its `?`
/// (straplog-b1i). The pacer keeps running underneath.
struct SessionHelpSheet: View {
    let entries: [SessionHelpEntry]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(entries) { entry in
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.title).font(.headline)
                    Text(entry.body).font(.callout).foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }
            .navigationTitle("What am I looking at?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("sessionHelpDone")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .accessibilityIdentifier("sessionHelpSheet")
    }
}
