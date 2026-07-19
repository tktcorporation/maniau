import SwiftUI
import CoreLocation
import ActivityKit

struct LaunchHealthCheckView<Content: View>: View {
    @ViewBuilder var content: () -> Content
    @State private var locationStatus = CLLocationManager().authorizationStatus
    @State private var activitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
    @State private var dismissedWarnings = false

    var body: some View {
        if dismissedWarnings || (locationStatus == .authorizedAlways && activitiesEnabled) {
            content()
        } else {
            List {
                if locationStatus != .authorizedAlways {
                    Section("位置情報") {
                        Text("「常に許可」に設定すると、家を出た瞬間を自動で検知できます。")
                        Button("設定を開く") { openSettings() }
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

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
