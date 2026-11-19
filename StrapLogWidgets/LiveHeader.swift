import StrapLogCore
import SwiftUI

/// The activity's top line: the recording's name and elapsed time, or `Not recording` between
/// recordings.
struct LiveHeader: View {
    let status: LiveStatus

    var body: some View {
        HStack {
            Label(status.name, systemImage: status.isRecording
                  ? ActivityPreset.named(status.activity).systemImage : "heart")
                .lineLimit(1)
            Spacer()
            if status.isRecording {
                Text(timerInterval: status.startedAt...Date.distantFuture, countsDown: false)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 90, alignment: .trailing)
            }
        }
    }
}
