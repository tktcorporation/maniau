import Foundation
import SwiftData

@Model
final class PrepSessionTask {
    var name: String
    var sortOrder: Int
    var completedAt: Date?
    var session: PrepSession?

    init(name: String, sortOrder: Int, session: PrepSession?) {
        self.name = name
        self.sortOrder = sortOrder
        self.session = session
    }
}
