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

    var body: some View {
        if let ongoingSession = ongoingSessions.first {
            SessionView(controller: SessionController(session: ongoingSession, context: context))
        } else {
            TemplateListView()
        }
    }
}
