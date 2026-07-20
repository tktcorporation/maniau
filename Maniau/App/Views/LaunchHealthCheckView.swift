import SwiftUI
import CoreLocation
import ActivityKit

struct LaunchHealthCheckView<Content: View>: View {
    @ViewBuilder var content: () -> Content
    @Environment(\.scenePhase) private var scenePhase
    @State private var locationStatus = CLLocationManager().authorizationStatus
    @State private var activitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
    @State private var dismissedWarnings = false

    var body: some View {
        Group {
            if dismissedWarnings || (locationStatus == .authorizedAlways && activitiesEnabled) {
                content()
            } else {
                List {
                    if locationStatus != .authorizedAlways {
                        Section("位置情報") {
                            Text("「常に許可」に設定すると、家を出た瞬間を自動で検知できます。")
                            if locationStatus == .notDetermined {
                                Button("位置情報を許可する") { requestLocationPermission() }
                            } else {
                                Button("設定を開く") { openSettings() }
                            }
                        }
                    }
                    if !activitiesEnabled {
                        Section("Live Activities") {
                            Text("設定でLive Activitiesが無効になっています。ロック画面表示なしでも記録は続けられます。")
                            Button("設定を開く") { openSettings() }
                        }
                    }
                    Button("このまま進める") { dismissedWarnings = true }
                }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            refreshStatus()
        }
    }

    // バックグラウンド遷移から復帰した際に権限状態を再取得する。設定アプリで「常に許可」に
    // 変更してから戻ってきても、この再チェックがないと初期化時点の古いステータスのまま
    // 警告画面が表示され続けてしまう(ユーザーが操作しても反映されない詰み状態になる)。
    private func refreshStatus() {
        locationStatus = CLLocationManager().authorizationStatus
        activitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    // 位置情報が未確定(.notDetermined)の初回起動時は、設定アプリを開いても本アプリの
    // 位置情報項目がまだ存在しない(iOSはrequest系APIを一度も呼んでいないアプリを設定に出さない)。
    // そのため「設定を開く」ではなくOS標準のリクエストダイアログを直接呼び出す。
    // ここで得られるのは「使用中のみ許可」までで、「常に許可」への昇格は別途、設定アプリ経由の
    // 操作が必要(iOSの仕様上、常に許可を最初から直接リクエストする一段階フローは提供されない)。
    private func requestLocationPermission() {
        CLLocationManager().requestWhenInUseAuthorization()
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
