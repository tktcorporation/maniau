import XCTest
import SwiftData
@testable import Maniau

final class SwiftDataModelTests: XCTestCase {
    func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    func test_TodoTemplateを保存して取得できる() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)

        let template = TodoTemplate(name: "歯磨き", sortOrder: 0)
        context.insert(template)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<TodoTemplate>())
        XCTAssertEqual(fetched.map(\.name), ["歯磨き"])
    }

    func test_PrepSessionはPrepSessionTaskを複数保持できる() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)

        let session = PrepSession(targetDepartureTime: Date())
        let task1 = PrepSessionTask(name: "歯磨き", sortOrder: 0, session: session)
        let task2 = PrepSessionTask(name: "着替え", sortOrder: 1, session: session)
        context.insert(session)
        context.insert(task1)
        context.insert(task2)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<PrepSession>())
        XCTAssertEqual(fetched.first?.tasks.count, 2)

        XCTAssertTrue(task1.session === fetched.first)
        XCTAssertTrue(task2.session === fetched.first)
    }

    func test_PrepSessionを削除するとPrepSessionTaskも削除される() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)

        let session = PrepSession(targetDepartureTime: Date())
        let task = PrepSessionTask(name: "歯磨き", sortOrder: 0, session: session)
        context.insert(session)
        context.insert(task)
        try context.save()

        context.delete(session)
        try context.save()

        let fetchedTasks = try context.fetch(FetchDescriptor<PrepSessionTask>())
        XCTAssertTrue(fetchedTasks.isEmpty)
    }
}
