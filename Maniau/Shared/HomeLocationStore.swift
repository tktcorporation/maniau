import CoreLocation
import Foundation

/// 自宅位置の永続化キーと読み出しロジックの単一の定義元。
/// `HomeLocationSetupView` の書き込み（`@AppStorage`）と、セッション開始時のGPS監視起動
/// （`RootRouterView`）の読み出しが同じキー文字列を参照するようにするため、ここに集約する。
enum HomeLocationStore {
    static let latitudeKey = "homeLatitude"
    static let longitudeKey = "homeLongitude"

    /// `store` はテストで実 `UserDefaults.standard` を汚さずに検証できるよう注入可能にしている
    /// （`LocationMonitor.init(manager:)` と同じDI方針）。本番コードの呼び出し側は省略時の
    /// デフォルト引数 `.standard` に依存する。
    static func load(store: UserDefaults = .standard) -> CLLocationCoordinate2D? {
        guard store.object(forKey: latitudeKey) != nil,
              store.object(forKey: longitudeKey) != nil else {
            return nil
        }
        let latitude = store.double(forKey: latitudeKey)
        let longitude = store.double(forKey: longitudeKey)
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
