import Foundation
import SwiftData
import Observation

/// 進行中の `PrepSession` に対するタスク消化・出発確定を扱う状態管理。
/// `SessionView` から `@Bindable` で参照され、タスク完了や出発確定のたびに
/// SwiftData へ即時保存する。
@Observable
final class SessionController {
    private(set) var session: PrepSession
    private let context: ModelContext

    init(session: PrepSession, context: ModelContext) {
        self.session = session
        self.context = context
    }

    var sortedTasks: [PrepSessionTask] {
        session.tasks.sorted { $0.sortOrder < $1.sortOrder }
    }

    /// 未完了タスクが残っていれば次にやるタスクを指す `.inProgress`、
    /// 全タスク完了済みなら `.awaitingDeparture` を返す。
    var currentPhase: PrepPhase {
        if let next = sortedTasks.first(where: { $0.completedAt == nil }) {
            let remaining = sortedTasks.filter { $0.completedAt == nil }.count
            return .inProgress(currentTaskName: next.name, remainingCount: remaining)
        }
        return .awaitingDeparture
    }

    func complete(task: PrepSessionTask) throws {
        task.completedAt = .now
        do {
            try context.save()
        } catch {
            // save失敗時にメモリ上の変更だけが残ると、永続化されていないのに
            // completedAtが設定済みに見えてしまう(UIとディスクの状態が食い違う)ため巻き戻す。
            task.completedAt = nil
            throw error
        }
        // Task {} のクロージャは Main Actor で実行される保証がないため、
        // @Model への参照 (currentPhase / session.targetDepartureTime) は
        // Task 生成前に Sendable な値としてローカルに退避しておく。
        let phase = currentPhase
        let targetDepartureTime = session.targetDepartureTime
        // Live Activity 更新はベストエフォート。失敗しても本体の永続化はブロックしない
        Task {
            await LiveActivityController.update(phase: phase, targetDepartureTime: targetDepartureTime)
        }
    }

    func recordDeparture(at date: Date = .now) throws {
        session.departedAt = date
        do {
            try context.save()
        } catch {
            // save失敗時にdepartedAtがメモリ上だけ設定された状態を放置すると、
            // RootRouterViewの@Queryがセッション完了と誤認してTemplateListViewへ
            // ルーティングしてしまう(ディスク上はdepartedAt == nilのまま)ため巻き戻す。
            session.departedAt = nil
            throw error
        }
        Task {
            // Live Activity 終了はベストエフォート。失敗しても本体の永続化はブロックしない
            await LiveActivityController.endAll()
        }
    }
}
