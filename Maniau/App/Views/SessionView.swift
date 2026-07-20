import SwiftUI
import OSLog

private let logger = Logger(subsystem: "com.tktcorporation.maniau", category: "SessionView")

/// 出発準備セッションの進行画面。`SessionController.currentPhase` に応じて
/// タスク一覧チェックリスト、または出発待ちの手動確定ボタンを表示する。
///
/// 「家を出た（手動）」ボタンはGPS権限が不足している場合のフォールバックとして、
/// 設計ドキュメントに明記された手動確定手段。
///
/// `RootRouterView` が進行中の `PrepSession` を検知した際にルートをこの画面へ差し替える形で
/// 表示される。タスク完了・出発確定の保存失敗はUI上でユーザーに通知しない。失敗を診断できる
/// よう、ログにだけ残す。
struct SessionView: View {
    @Bindable var controller: SessionController

    var body: some View {
        VStack(spacing: 16) {
            switch controller.currentPhase {
            case .inProgress(let currentTaskName, let remainingCount):
                Text(currentTaskName).font(.title)
                Text("残り\(remainingCount)件")
                ForEach(controller.sortedTasks) { task in
                    Button {
                        do {
                            try controller.complete(task: task)
                        } catch {
                            logger.error("Failed to complete task: \(error)")
                        }
                    } label: {
                        Label(task.name, systemImage: task.completedAt == nil ? "circle" : "checkmark.circle.fill")
                    }
                    .disabled(task.completedAt != nil)
                }
            case .awaitingDeparture:
                Text("あとは家を出るだけ！").font(.title)
                Button("家を出た（手動）") {
                    do {
                        try controller.recordDeparture()
                    } catch {
                        logger.error("Failed to record departure: \(error)")
                    }
                }
            }
        }
        .padding()
    }
}
