import XCTest
@testable import Maniau

final class StreakCalculatorTests: XCTestCase {
    private func session(target: Date, departed: Date?) -> StreakCalculator.SessionResult {
        StreakCalculator.SessionResult(targetDepartureTime: target, departedAt: departed)
    }

    func test_全て成功なら件数がそのままストリークになる() {
        let base = Date(timeIntervalSince1970: 0)
        let sessions = [
            session(target: base, departed: base.addingTimeInterval(-60)),
            session(target: base.addingTimeInterval(86_400), departed: base.addingTimeInterval(86_400 - 60)),
        ]

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: sessions), 2)
    }

    func test_直近が失敗ならストリークは0になる() {
        let base = Date(timeIntervalSince1970: 0)
        let sessions = [
            session(target: base, departed: base.addingTimeInterval(-60)),
            session(target: base.addingTimeInterval(86_400), departed: base.addingTimeInterval(86_400 + 60)),
        ]

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: sessions), 0)
    }

    func test_departedAtがnil_つまり未完了セッションは失敗扱いになる() {
        let base = Date(timeIntervalSince1970: 0)
        let sessions = [session(target: base, departed: nil)]

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: sessions), 0)
    }

    func test_空配列なら0を返す() {
        XCTAssertEqual(StreakCalculator.currentStreak(sessions: []), 0)
    }

    func test_入力順序が新しい順逆順どちらでも結果は同じになる() {
        let base = Date(timeIntervalSince1970: 0)
        let oldest = session(target: base, departed: base.addingTimeInterval(-60))
        let newest = session(target: base.addingTimeInterval(86_400), departed: base.addingTimeInterval(86_400 - 60))

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: [oldest, newest]), 2)
        XCTAssertEqual(StreakCalculator.currentStreak(sessions: [newest, oldest]), 2)
    }

    func test_departedAtが目標出発時刻と完全一致なら成功扱いになる() {
        let base = Date(timeIntervalSince1970: 0)
        let sessions = [session(target: base, departed: base)]

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: sessions), 1)
    }

    func test_途中で失敗を挟むと途中までしかカウントしない() {
        let base = Date(timeIntervalSince1970: 0)
        let sessions = [
            session(target: base, departed: base.addingTimeInterval(-60)),
            session(target: base.addingTimeInterval(86_400), departed: base.addingTimeInterval(86_400 + 60)),
            session(target: base.addingTimeInterval(2 * 86_400), departed: base.addingTimeInterval(2 * 86_400 - 60)),
        ]

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: sessions), 1)
    }
}
