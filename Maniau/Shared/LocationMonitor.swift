import CoreLocation
import OSLog

private let logger = Logger(subsystem: "com.tktcorporation.maniau", category: "LocationMonitor")

/// 自宅ジオフェンスの監視を担当する。`CLLocationManager` への依存は薄く保ち、
/// リージョン組み立てロジック（`makeHomeRegion`）だけを純粋関数としてユニットテスト対象にする。
///
/// ジオフェンス脱出検知には OS レベルで数十秒〜数分の遅延が起こり得る（設計上許容している遅延であり、
/// 実機・シミュレータの環境依存が大きいためこのクラス自体は直接テストしない）。
final class LocationMonitor: NSObject {
    static let homeRegionIdentifier = "home-departure-region"

    private let manager: CLLocationManager
    private var onExitHome: (() -> Void)?

    init(manager: CLLocationManager = CLLocationManager()) {
        self.manager = manager
        super.init()
        self.manager.delegate = self
    }

    /// 自宅座標を中心に半径100mのジオフェンスリージョンを作る。入室通知は不要（在宅中の再入室は無関係）で、
    /// 退出通知のみを有効にする。
    static func makeHomeRegion(center: CLLocationCoordinate2D) -> CLCircularRegion {
        let region = CLCircularRegion(center: center, radius: 100, identifier: homeRegionIdentifier)
        region.notifyOnEntry = false
        region.notifyOnExit = true
        return region
    }

    func requestAlwaysAuthorization() {
        manager.requestAlwaysAuthorization()
    }

    func startMonitoringHome(center: CLLocationCoordinate2D, onExit: @escaping () -> Void) {
        onExitHome = onExit
        manager.startMonitoring(for: Self.makeHomeRegion(center: center))
    }

    func stopMonitoringHome() {
        for region in manager.monitoredRegions where region.identifier == Self.homeRegionIdentifier {
            manager.stopMonitoring(for: region)
        }
    }
}

extension LocationMonitor: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        guard region.identifier == Self.homeRegionIdentifier else { return }
        onExitHome?()
    }

    /// リージョン登録失敗（例: `.authorizedWhenInUse` しか許可されていない、監視中に許可が
    /// 取り消された等）はOSからの通知が無いと完全に不可視になるため、ログにだけ残す。
    /// ユーザー向けの通知は別タスクの範囲。
    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        logger.error("Region monitoring failed for \(region?.identifier ?? "unknown"): \(error)")
    }
}
