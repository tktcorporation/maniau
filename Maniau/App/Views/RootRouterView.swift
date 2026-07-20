import SwiftUI
import SwiftData

/// アプリのルート画面を、未完了セッションの有無で `SessionView` / `TemplateListView` に
/// 直接切り替える。`TemplateListView` と `SessionView` はそれぞれ独立した `NavigationStack` を
/// 持つ、互いに排他的なルート画面として設計されている。
///
/// この切り替えを `TemplateListView` 内の `NavigationStack` への push（`.navigationDestination` 等）
/// として実装すると、戻るボタンでセッション進行中に `TemplateListView` へ戻れてしまい、
/// 二重セッション防止が崩れる。そのため `RootRouterView` は両者より上位の階層でルートを
/// 丸ごと差し替える単純な分岐に徹し、自身では `NavigationStack` を持たない。
struct RootRouterView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: SessionRestorer.ongoingSessionPredicate)
    private var ongoingSessions: [PrepSession]
    // SessionControllerをbody内で毎回newすると、@Queryが同一contextへの無関係なsave
    // (例: complete(task:)のチェックボックス操作そのもの)でも再評価されうるため、
    // そのたびにSessionViewへ別インスタンスが渡されてしまう。対象セッションが変わった
    // ときだけ作り直すよう@Stateに保持する。
    @State private var controller: SessionController?

    var body: some View {
        Group {
            if let controller {
                SessionView(controller: controller)
            } else {
                TemplateListView()
            }
        }
        .onChange(of: ongoingSessions.first?.persistentModelID) { _, _ in
            syncController()
        }
        .onAppear(perform: syncController)
    }

    private func syncController() {
        if let session = ongoingSessions.first {
            if controller?.session.persistentModelID != session.persistentModelID {
                controller = SessionController(session: session, context: context)
            }
        } else {
            controller = nil
        }
    }
}
