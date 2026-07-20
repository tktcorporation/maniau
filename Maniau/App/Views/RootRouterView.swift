import SwiftUI
import SwiftData
import ActivityKit
import CoreLocation

/// アプリのルート画面を、未完了セッションの有無で `SessionView` / `TemplateListView` に
/// 直接切り替える。`TemplateListView` と `SessionView` はそれぞれ独立した `NavigationStack` を
/// 持つ、互いに排他的なルート画面として設計されている。
///
/// この切り替えを `TemplateListView` 内の `NavigationStack` への push（`.navigationDestination` 等）
/// として実装すると、戻るボタンでセッション進行中に `TemplateListView` へ戻れてしまい、
/// 二重セッション防止が崩れる。そのため `RootRouterView` は両者より上位の階層でルートを
/// 丸ごと差し替える単純な分岐に徹し、自身では `NavigationStack` を持たない。
///
/// 新規セッションを検知した際（`TemplateListView` からの新規作成／コールドスタート時の復元、
/// どちらも同じ経路）に、Live Activity 開始とGPSジオフェンス監視の起動を行う。
struct RootRouterView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: SessionRestorer.ongoingSessionPredicate)
    private var ongoingSessions: [PrepSession]
    // SessionControllerをbody内で毎回newすると、@Queryが同一contextへの無関係なsave
    // (例: complete(task:)のチェックボックス操作そのもの)でも再評価されうるため、
    // そのたびにSessionViewへ別インスタンスが渡されてしまう。対象セッションが変わった
    // ときだけ作り直すよう@Stateに保持する。
    @State private var controller: SessionController?
    // LocationMonitorはCLLocationManagerDelegateを保持するクラスであり、セッション進行中
    // ずっと生存させる必要がある。@Stateに保持しないとViewの再生成のたびに解放されてしまう。
    @State private var locationMonitor: LocationMonitor?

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
                let newController = SessionController(session: session, context: context)
                controller = newController
                startTracking(session: session, controller: newController)
            }
        } else {
            controller = nil
            locationMonitor?.stopMonitoringHome()
            locationMonitor = nil
        }
    }

    /// 新規に検知したセッションに対して、Live Activity開始とGPS監視開始を行う。
    private func startTracking(session: PrepSession, controller: SessionController) {
        // コールドスタート時の復元では、プロセス再起動前から既にLive Activityが動作している
        // 場合があるため、重複起動を避けるためactivitiesが空のときだけ開始する。
        if Activity<PrepActivityAttributes>.activities.isEmpty {
            _ = LiveActivityController.start(session: session, phase: controller.currentPhase)
        }

        // 自宅位置が未設定の場合はGPS監視をスキップする。設計ドキュメントの方針どおり、
        // SessionView内の「家を出た（手動）」ボタンがフォールバックとして機能する。
        guard let home = HomeLocationStore.load() else { return }

        let monitor = LocationMonitor()
        monitor.requestAlwaysAuthorization()
        // RootRouterViewはstruct(View)であり、この後何度も再生成され得るため、selfではなく
        // 具体的なSessionControllerインスタンスを直接キャプチャする。[weak controller]により、
        // このクロージャ自体がcontrollerの寿命を不必要に延長しないようにする。
        monitor.startMonitoringHome(center: home) { [weak controller] in
            // CLLocationManagerDelegateのコールバックはメインアクタ上とは限らないため、
            // @MainActor隔離されたSessionControllerへのアクセスをTaskで包む。
            Task { @MainActor in
                try? controller?.recordDeparture()
            }
        }
        locationMonitor = monitor
    }
}
