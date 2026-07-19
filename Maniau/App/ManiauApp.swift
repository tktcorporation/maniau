import SwiftUI
import SwiftData

@main
struct ManiauApp: App {
    var body: some Scene {
        WindowGroup {
            TemplateListView()
        }
        .modelContainer(for: [TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
    }
}
