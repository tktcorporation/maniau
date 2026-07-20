import SwiftUI
import SwiftData
import OSLog

private let logger = Logger(subsystem: "com.tktcorporation.maniau", category: "TemplateListView")

struct TemplateListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoTemplate.sortOrder) private var templates: [TodoTemplate]
    @State private var newTemplateName = ""
    @State private var targetDepartureTime = Date()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker("目標出発時刻", selection: $targetDepartureTime, displayedComponents: .hourAndMinute)
                    Button("準備を始める", action: startSession)
                        .disabled(templates.isEmpty)
                }

                Section {
                    ForEach(templates) { template in
                        Text(template.name)
                    }
                    .onDelete(perform: delete)
                    .onMove(perform: move)
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink(destination: HomeLocationSetupView()) {
                        Image(systemName: "house")
                    }
                    .accessibilityLabel("自宅の位置を設定")
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink(destination: HistoryView()) {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                    .accessibilityLabel("履歴")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack {
                    TextField("新しいタスク", text: $newTemplateName)
                        .textFieldStyle(.roundedBorder)
                    Button("追加", action: addTemplate)
                        .disabled(newTemplateName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding()
            }
            .navigationTitle("出発準備タスク")
        }
    }

    /// セッション開始後は `RootRouterView` の `@Query` が新規 `PrepSession` を検知して
    /// `SessionView` へルーティングするため、生成結果を自身では使わない。
    /// 保存失敗時はUI上でユーザーに通知しない（`SessionView` の既存方針に合わせる）が、
    /// 診断できるようログにだけ残す。
    private func startSession() {
        do {
            _ = try SessionFactory.makeSession(
                targetDepartureTime: targetDepartureTime,
                templates: templates,
                context: context
            )
        } catch {
            logger.error("Failed to start session: \(error)")
        }
    }

    private func addTemplate() {
        let trimmed = newTemplateName.trimmingCharacters(in: .whitespaces)
        let nextOrder = (templates.map(\.sortOrder).max() ?? -1) + 1
        context.insert(TodoTemplate(name: trimmed, sortOrder: nextOrder))
        newTemplateName = ""
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(templates[index])
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var reordered = templates
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, template) in reordered.enumerated() {
            template.sortOrder = index
        }
    }
}
