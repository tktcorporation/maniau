import Foundation
import SwiftData

@Model
final class PrepSession {
    var targetDepartureTime: Date
    var departedAt: Date?
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \PrepSessionTask.session)
    var tasks: [PrepSessionTask] = []

    init(targetDepartureTime: Date, createdAt: Date = .now) {
        self.targetDepartureTime = targetDepartureTime
        self.createdAt = createdAt
    }
}
