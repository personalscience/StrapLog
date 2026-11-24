import StrapLogCore
import SwiftUI

/// The one confirmation before a recording is deleted, from the list's swipe or the detail's
/// button: it names the recording and says what goes with it.
struct DeleteConfirmation: ViewModifier {
    @Binding var pending: RecordingSummary?
    let delete: (RecordingSummary) -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog("Delete recording?",
                                   isPresented: .init(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                                   titleVisibility: .visible, presenting: pending) { summary in
            Button("Delete \(summary.name.isEmpty ? "Untitled" : summary.name)", role: .destructive) { delete(summary) }
                .accessibilityIdentifier("confirmDelete")
        } message: { _ in
            Text("Removes its beats from this iPhone and its export from iCloud Drive. This cannot be undone.")
        }
    }
}

extension View {
    func deleteConfirmation(_ pending: Binding<RecordingSummary?>, delete: @escaping (RecordingSummary) -> Void) -> some View {
        modifier(DeleteConfirmation(pending: pending, delete: delete))
    }
}
