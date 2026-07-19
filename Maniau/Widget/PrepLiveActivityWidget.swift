import ActivityKit
import WidgetKit
import SwiftUI

struct PrepLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrepActivityAttributes.self) { context in
            lockScreenView(state: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    lockScreenView(state: context.state)
                }
            } compactLeading: {
                Image(systemName: "figure.walk")
            } compactTrailing: {
                Text(context.state.targetDepartureTime, style: .timer)
                    .foregroundStyle(context.state.targetDepartureTime < .now ? .red : .primary)
            } minimal: {
                Image(systemName: "figure.walk")
            }
        }
    }

    @ViewBuilder
    private func lockScreenView(state: PrepActivityAttributes.ContentState) -> some View {
        switch state.phase {
        case .inProgress(let currentTaskName, let remainingCount):
            VStack(alignment: .leading) {
                Text(currentTaskName)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("残り\(remainingCount)件・目標 \(state.targetDepartureTime.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
            }
            .padding()
        case .awaitingDeparture:
            Text("あとは家を出るだけ！")
                .font(.headline)
                .padding()
        }
    }
}

#Preview("Lock Screen", as: .content, using: PrepActivityAttributes(sessionStartedAt: .now)) {
    PrepLiveActivityWidget()
} contentStates: {
    PrepActivityAttributes.ContentState(
        phase: .inProgress(currentTaskName: "歯を磨く", remainingCount: 3),
        targetDepartureTime: .now.addingTimeInterval(15 * 60)
    )
    PrepActivityAttributes.ContentState(
        phase: .awaitingDeparture,
        targetDepartureTime: .now.addingTimeInterval(5 * 60)
    )
}
