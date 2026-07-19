import XCTest
import CoreLocation
@testable import Maniau

final class LocationMonitorTests: XCTestCase {
    func test_自宅座標からジオフェンス半径100mのリージョンを作る() {
        let home = CLLocationCoordinate2D(latitude: 35.0, longitude: 139.0)
        let region = LocationMonitor.makeHomeRegion(center: home)

        XCTAssertEqual(region.center.latitude, 35.0)
        XCTAssertEqual(region.radius, 100)
        XCTAssertTrue(region.notifyOnExit)
        XCTAssertFalse(region.notifyOnEntry)
    }
}
