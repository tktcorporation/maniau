import SwiftUI

/// 出発準備セッションの進行画面。`SessionController.currentPhase` に応じて
/// タスク一覧チェックリスト、または出発待ちの手動確定ボタンを表示する。
///
/// 「家を出た（手動）」ボタンはGPS権限が不足している場合のフォールバックとして、
/// 設計ドキュメントに明記された手動確定手段。GPSジオフェンス検知（`LocationMonitor`）の
/// 組み込みは別タスクで行うため、ここでは手動確定のみを扱う。
///
/// ナビゲーションへの組み込みは別タスクで行うため、ここでは単体の `View` として完結させる。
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
                        try? controller.complete(task: task)
                    } label: {
                        Label(task.name, systemImage: task.completedAt == nil ? "circle" : "checkmark.circle.fill")
                    }
                    .disabled(task.completedAt != nil)
                }
            case .awaitingDeparture:
                Text("あとは家を出るだけ！").font(.title)
                Button("家を出た（手動）") {
                    try? controller.recordDeparture()
                }
            }
        }
        .padding()
    }
}
