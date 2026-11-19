import StrapLogCore
import SwiftUI
import WidgetKit

/// Lock Screen (`.medium`), StandBy full screen, or the Watch Smart Stack (`.small`).
struct LiveStatusView: View {
    let status: LiveStatus
    let isStale: Bool
    @Environment(\.activityFamily) private var family
    @Environment(\.isActivityFullscreen) private var isFullscreen

    var body: some View {
        switch family {
        case .small: small
        default:
            if isFullscreen { StandByStatusView(status: status, isStale: isStale) } else { medium }
        }
    }

    private var small: some View {
        HStack {
            LiveMetricLabel(value: status.heartRateText, caption: "bpm", color: isStale ? .secondary : nil, size: 28)
            if status.isRecording {
                LiveMetricLabel(value: status.alpha1Text, caption: "α1", color: status.alpha1Band?.color, size: 28)
            }
        }
        .padding(6)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 8) {
            LiveHeader(status: status)
            .font(.footnote)
            HStack {
                LiveMetricLabel(value: status.heartRateText, caption: "bpm", color: isStale ? .secondary : nil, size: 44)
                Spacer()
                if status.isRecording {
                    LiveMetricLabel(value: status.alpha1Text, caption: "DFA α1", color: status.alpha1Band?.color, size: 44)
                    Spacer()
                    LiveMetricLabel(value: status.rmssdText, caption: "RMSSD", size: 28)
                }
            }
            Text(status.footer(isStale: isStale))
                .font(.caption)
                .foregroundStyle(status.needsAttention(isStale: isStale) ? .orange : .secondary)
            if status.isRecording {
                LiveMarkedLine(status: status)
                LiveControls(status: status)
            }
        }
        .padding()
    }
}
