import SwiftUI

/// The JSON feature's sidebar: tools grouped by category, selection-driven.
struct JSONSidebarView: View {
    @Bindable var store: JSONStore

    var body: some View {
        List(selection: $store.selection) {
            ForEach(JSONTool.Category.allCases) { category in
                Section(category.title) {
                    ForEach(JSONTool.allCases.filter { $0.category == category }) { tool in
                        Label(tool.title, systemImage: tool.systemImage)
                            .tag(tool)
                    }
                }
            }
        }
        .navigationTitle("JSON")
    }
}
