import ActivityKit
import Foundation

/// `PrepActivityAttributes` を用いた Live Activity の開始・更新・終了を扱う。
/// `Activity.request` の失敗（`areActivitiesEnabled == false` を含む）は
/// 設計ドキュメントのエラーハンドリング方針どおり、戻り値 `nil` をそのまま許容し
/// アプリの他機能をブロックしない。
enum LiveActivityController {
    static func start(session: PrepSession, phase: PrepPhase) -> Activity<PrepActivityAttributes>? {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return nil }

        let attributes = PrepActivityAttributes(sessionStartedAt: .now)
        let state = PrepActivityAttributes.ContentState(phase: phase, targetDepartureTime: session.targetDepartureTime)

        return try? Activity.request(attributes: attributes, content: .init(state: state, staleDate: nil))
    }

    static func update(phase: PrepPhase, targetDepartureTime: Date) async {
        for activity in Activity<PrepActivityAttributes>.activities {
            let state = PrepActivityAttributes.ContentState(phase: phase, targetDepartureTime: targetDepartureTime)
            await activity.update(.init(state: state, staleDate: nil))
        }
    }

    static func endAll() async {
        for activity in Activity<PrepActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .default)
        }
    }
}
