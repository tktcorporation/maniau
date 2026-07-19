import XCTest
import SwiftData
@testable import Maniau

final class SessionControllerTests: XCTestCase {
    func makeController() throws -> SessionController {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        let session = PrepSession(targetDepartureTime: Date())
        context.insert(session)
        context.insert(PrepSessionTask(name: "歯磨き", sortOrder: 0, session: session))
        context.insert(PrepSessionTask(name: "着替え", sortOrder: 1, session: session))
        try context.save()

        return SessionController(session: session, context: context)
    }

    func test_未完了タスクが残っていればinProgressになる() throws {
        let controller = try makeController()
        XCTAssertEqual(controller.currentPhase, .inProgress(currentTaskName: "歯磨き", remainingCount: 2))
    }

    func test_全タスク完了でawaitingDepartureになる() throws {
        let controller = try makeController()
        for task in controller.sortedTasks {
            try controller.complete(task: task)
        }
        XCTAssertEqual(controller.currentPhase, .awaitingDeparture)
    }

    func test_recordDepartureでsessionのdepartedAtが設定される() throws {
        let controller = try makeController()
        let departureDate = Date(timeIntervalSince1970: 1_700_000_000)
        try controller.recordDeparture(at: departureDate)
        XCTAssertEqual(controller.session.departedAt, departureDate)
    }

    func test_sortOrderが後のタスクを先に完了しても正しい現在タスクが得られる() throws {
        let controller = try makeController()
        let laterTask = controller.sortedTasks.first { $0.sortOrder == 1 }!
        try controller.complete(task: laterTask)
        XCTAssertEqual(controller.currentPhase, .inProgress(currentTaskName: "歯磨き", remainingCount: 1))
    }
}
