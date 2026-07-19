import Foundation
import SwiftData

enum SessionFactory {
    static func makeSession(
        targetDepartureTime: Date,
        templates: [TodoTemplate],
        context: ModelContext
    ) throws -> PrepSession {
        let session = PrepSession(targetDepartureTime: targetDepartureTime)
        context.insert(session)

        for template in templates.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            let task = PrepSessionTask(name: template.name, sortOrder: template.sortOrder, session: session)
            context.insert(task)
        }

        try context.save()
        return session
    }
}
