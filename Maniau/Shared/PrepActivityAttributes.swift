import ActivityKit
import Foundation

struct PrepActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var phase: PrepPhase
        var targetDepartureTime: Date
    }

    var sessionStartedAt: Date
}

enum PrepPhase: Codable, Hashable {
    case inProgress(currentTaskName: String, remainingCount: Int)
    case awaitingDeparture
}
