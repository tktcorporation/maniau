import XCTest
import SwiftData
@testable import Maniau

final class SessionFactoryTests: XCTestCase {
    func test_テンプレートの並び順どおりにPrepSessionTaskが複製される() throws {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        let templates = [
            TodoTemplate(name: "着替え", sortOrder: 1),
            TodoTemplate(name: "歯磨き", sortOrder: 0),
        ]
        templates.forEach { context.insert($0) }

        let target = Date()
        let session = try SessionFactory.makeSession(
            targetDepartureTime: target,
            templates: templates,
            context: context
        )

        XCTAssertEqual(session.tasks.sorted { $0.sortOrder < $1.sortOrder }.map(\.name), ["歯磨き", "着替え"])
        XCTAssertEqual(session.targetDepartureTime, target)
    }
}
