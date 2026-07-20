import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \PrepSession.targetDepartureTime, order: .reverse) private var sessions: [PrepSession]

    private var streak: Int {
        StreakCalculator.currentStreak(
            sessions: sessions.map { .init(targetDepartureTime: $0.targetDepartureTime, departedAt: $0.departedAt) }
        )
    }

    var body: some View {
        List {
            Section {
                Text("現在のストリーク: \(streak)日")
                    .font(.headline)
            }
            Section("履歴") {
                ForEach(sessions) { session in
                    HStack {
                        Text(session.targetDepartureTime.formatted(date: .abbreviated, time: .shortened))
                        Spacer()
                        if let departedAt = session.departedAt {
                            Text(departedAt <= session.targetDepartureTime ? "成功" : "遅刻")
                        } else {
                            Text("未完了")
                        }
                    }
                }
            }
        }
        .navigationTitle("履歴")
    }
}
