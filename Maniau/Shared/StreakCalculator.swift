import Foundation

enum StreakCalculator {
    struct SessionResult {
        var targetDepartureTime: Date
        var departedAt: Date?
    }

    /// sessions は作成日時の昇順を想定しない。内部で targetDepartureTime の降順に並べ替えてから判定する。
    static func currentStreak(sessions: [SessionResult]) -> Int {
        let sorted = sessions.sorted { $0.targetDepartureTime > $1.targetDepartureTime }
        var streak = 0
        for session in sorted {
            guard let departedAt = session.departedAt, departedAt <= session.targetDepartureTime else {
                break
            }
            streak += 1
        }
        return streak
    }
}
