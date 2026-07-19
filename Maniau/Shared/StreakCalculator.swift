import Foundation

enum StreakCalculator {
    struct SessionResult {
        let targetDepartureTime: Date
        let departedAt: Date?
    }

    /// sessions は作成日時の昇順を想定しない。内部で targetDepartureTime の降順に並べ替えてから判定する。
    ///
    /// 1 セッション = 1 日として数える。同一カレンダー日に複数の `PrepSession` が存在する運用は
    /// 想定しておらず、その場合は「連続成功日数」ではなく「連続成功セッション数」としてカウントされる。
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
