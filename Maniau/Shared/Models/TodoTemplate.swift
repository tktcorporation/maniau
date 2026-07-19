import SwiftData

@Model
final class TodoTemplate {
    var name: String
    var sortOrder: Int

    init(name: String, sortOrder: Int) {
        self.name = name
        self.sortOrder = sortOrder
    }
}
