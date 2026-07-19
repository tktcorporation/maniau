import SwiftUI
import SwiftData

@main
struct ManiauApp: App {
    var body: some Scene {
        WindowGroup {
            LaunchHealthCheckView {
                TemplateListView()
            }
        }
        .modelContainer(for: [TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
    }
}
