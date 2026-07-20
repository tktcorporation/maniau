import XCTest
import CoreLocation
@testable import Maniau

final class HomeLocationStoreTests: XCTestCase {
    /// スイート名には `#file`（"/" を含む絶対パス文字列）を使わない。`UserDefaults(suiteName:)`
    /// はこの環境では "/" を含む名前をそのままファイルパスとして解決し、リポジトリ内に
    /// 実ファイルとして書き出してしまう（`removePersistentDomain` は呼び出し後の状態しか
    /// クリアせず、書き出し自体は防げない）。テストごとに一意な UUID 文字列を使うことで、
    /// 実 `UserDefaults.standard` は汚さず、テスト間の干渉も防ぐ。
    private func makeStore() -> UserDefaults {
        let suiteName = UUID().uuidString
        let store = UserDefaults(suiteName: suiteName)!
        store.removePersistentDomain(forName: suiteName)
        return store
    }

    func test_両方のキーが存在すれば座標を返す() {
        let store = makeStore()
        store.set(35.0, forKey: HomeLocationStore.latitudeKey)
        store.set(139.0, forKey: HomeLocationStore.longitudeKey)

        let coordinate = HomeLocationStore.load(store: store)

        XCTAssertEqual(coordinate?.latitude, 35.0)
        XCTAssertEqual(coordinate?.longitude, 139.0)
    }

    func test_どちらのキーも無ければnilを返す() {
        let store = makeStore()
        XCTAssertNil(HomeLocationStore.load(store: store))
    }

    func test_片方のキーしか無ければnilを返す() {
        let store = makeStore()
        store.set(35.0, forKey: HomeLocationStore.latitudeKey)
        XCTAssertNil(HomeLocationStore.load(store: store))
    }
}
