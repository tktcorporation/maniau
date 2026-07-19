import XCTest
@testable import Maniau

final class PrepActivityAttributesTests: XCTestCase {
    func test_contentStateはJSONラウンドトリップできる() throws {
        let state = PrepActivityAttributes.ContentState(
            phase: .inProgress(currentTaskName: "歯磨き", remainingCount: 2),
            targetDepartureTime: Date(timeIntervalSince1970: 1_700_000_000)
        )

        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(PrepActivityAttributes.ContentState.self, from: data)

        XCTAssertEqual(decoded, state)
    }

    func test_awaitingDepartureフェーズもラウンドトリップできる() throws {
        let state = PrepActivityAttributes.ContentState(
            phase: .awaitingDeparture,
            targetDepartureTime: Date(timeIntervalSince1970: 1_700_000_000)
        )

        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(PrepActivityAttributes.ContentState.self, from: data)

        XCTAssertEqual(decoded, state)
    }
}
