import SwiftUI
import SwiftData

struct TemplateListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoTemplate.sortOrder) private var templates: [TodoTemplate]
    @State private var newTemplateName = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(templates) { template in
                    Text(template.name)
                }
                .onDelete(perform: delete)
                .onMove(perform: move)
            }
            .toolbar {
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
