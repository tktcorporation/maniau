import Foundation
import SwiftData

/// アプリ起動時に、前回終了時点で完了していなかった `PrepSession`(`departedAt == nil`)を
/// 検出するためのユーティリティ。クラッシュや強制終了で `recordDeparture` に到達しないまま
/// 終了した場合、次回起動時にこのセッションへ復帰させることで二重セッションの開始を防ぐ。
enum SessionRestorer {
    /// 「未完了セッション」の定義そのもの。`RootRouterView` の `@Query` からも参照し、
    /// 判定条件を1箇所にまとめることで両者の定義がズレることを防ぐ。
    static let ongoingSessionPredicate = #Predicate<PrepSession> { $0.departedAt == nil }

    static func findOngoingSession(context: ModelContext) throws -> PrepSession? {
        var descriptor = FetchDescriptor<PrepSession>(predicate: ongoingSessionPredicate)
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
