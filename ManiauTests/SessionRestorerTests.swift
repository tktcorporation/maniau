import XCTest
import SwiftData
@testable import Maniau

final class SessionRestorerTests: XCTestCase {
    func test_departedAtがnilのセッションのみ未完了として検出する() throws {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        let finished = PrepSession(targetDepartureTime: .now)
        finished.departedAt = .now
        let ongoing = PrepSession(targetDepartureTime: .now)
        context.insert(finished)
        context.insert(ongoing)
        try context.save()

        let result = try SessionRestorer.findOngoingSession(context: context)
        XCTAssertEqual(result?.persistentModelID, ongoing.persistentModelID)
    }

    func test_未完了セッションが無ければnilを返す() throws {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        XCTAssertNil(try SessionRestorer.findOngoingSession(context: context))
    }
}
