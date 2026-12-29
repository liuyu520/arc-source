import SwiftUI

struct HistoryView: View {
    @ObservedObject var store: BrowserStore
    let filter: String
    @State private var limit = 200
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let entries = store.historyEntries(query: filter, limit: limit + 1)
        List {
            if entries.isEmpty { Text("此 Profile 没有匹配的历史记录。").foregroundStyle(.secondary) }
            ForEach(Array(entries.prefix(limit))) { entry in
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(entry.title).lineLimit(1)
                        Text(entry.url).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Text(entry.visitedAt, style: .date).font(.caption).foregroundStyle(.secondary)
                    Button("打开") {
                        store.open(entry.url, profileID: entry.profileID)
                        dismiss()
                    }
                }.padding(.vertical, 7)
            }
            if entries.count > limit { Button("加载更多") { limit += 200 } }
        }.listStyle(.inset).padding(.horizontal, 9).onChange(of: filter) { _, _ in limit = 200 }
    }
}
