import CoreLocation
import Foundation

/// 自宅位置の永続化キーと読み出しロジックの単一の定義元。
/// `HomeLocationSetupView` の書き込み（`@AppStorage`）と、セッション開始時のGPS監視起動
/// （`RootRouterView`）の読み出しが同じキー文字列を参照するようにするため、ここに集約する。
enum HomeLocationStore {
    static let latitudeKey = "homeLatitude"
    static let longitudeKey = "homeLongitude"

    static func load() -> CLLocationCoordinate2D? {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: latitudeKey) != nil,
              defaults.object(forKey: longitudeKey) != nil else {
            return nil
        }
        let latitude = defaults.double(forKey: latitudeKey)
        let longitude = defaults.double(forKey: longitudeKey)
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
