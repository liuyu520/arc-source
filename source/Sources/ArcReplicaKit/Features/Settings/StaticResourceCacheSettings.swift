import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

/// 「设置 → 资源缓存」: 网址前缀规则和缓存占用。改规则走 `store.change`, 进入统一的保存和撤销。
struct StaticResourceCacheSettings: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject private var cache: StaticResourceCache
    @State private var prefix = ""
    @State private var days = String(StaticResourceCacheRule.defaultMaxAgeDays)
    @State private var rejected = false
    @State private var confirmed = false

    init(store: BrowserStore) {
        self.store = store
        self.cache = store.staticResourceCache
    }

    private var rules: [StaticResourceCacheRule] { store.state.staticResourceCacheRules ?? [] }
    private var draft: StaticResourceCacheRule? {
        StaticResourceCacheRule(urlPrefix: prefix, maxAgeDays: Int(days.trimmingCharacters(in: .whitespaces)) ?? 0)
    }

    var body: some View {
        Section("按网址缓存静态资源") {
            Text(
                "地址以前缀开头的资源由应用保存，有效期内再次请求时直接读取，不重新下载。规则适用于所有 Space、Profile 和隐私窗口；同时命中多条规则时，使用最长的前缀。已打开的页面立即生效。"
            )
            .font(.caption).foregroundStyle(.secondary)
            ForEach(rules) { rule in
                HStack {
                    Text(rule.urlPrefix).lineLimit(1).truncationMode(.middle).help(rule.urlPrefix)
                    Spacer()
                    Text("\(rule.maxAgeDays) 天").foregroundStyle(.secondary).monospacedDigit()
                    Button("删除") {
                        store.change { $0.staticResourceCacheRules?.removeAll { $0.id == rule.id } }
                    }.accessibilityLabel("删除缓存规则 \(rule.urlPrefix)")
                }
            }
            TextField("网址前缀", text: $prefix, prompt: Text("https://chatgpt.com/cdn/assets/"))
                .accessibilityLabel("缓存网址前缀")
                .onSubmit(add)
            HStack {
                TextField("有效期（天）", text: $days, prompt: Text("30"))
                    .accessibilityLabel("缓存有效期天数")
                Button("添加缓存规则", action: add).disabled(draft == nil)
            }
            if rejected {
                Text("请输入 http 或 https 地址前缀，有效期为 1–\(StaticResourceCacheRule.longestMaxAgeDays) 天。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        Section("缓存内容") {
            LabeledContent("已保存") {
                Text("\(statistics.entries) 项，\(ByteCountFormatter.string(fromByteCount: Int64(statistics.bytes), countStyle: .file))")
                    .monospacedDigit()
            }
            Text("缓存与网页的 Cookie、历史相互独立，清除浏览数据不会清掉这里。脚本、样式表和图片等由页面标签发起的请求仍使用 WebKit 自己的缓存。")
                .font(.caption).foregroundStyle(.secondary)
            Button("清空资源缓存…") { confirmed = true }
                .disabled(statistics.entries == 0)
                .accessibilityLabel("清空资源缓存")
                .confirmationDialog("清空已保存的静态资源？", isPresented: $confirmed, titleVisibility: .visible) {
                    Button("清空资源缓存", role: .destructive) { cache.removeAll() }
                } message: {
                    Text("已保存的 \(statistics.entries) 项静态资源会被删除，之后按规则重新下载。")
                }
        }
        .task { cache.refreshStatistics() }
    }

    private var statistics: StaticResourceCache.Statistics { cache.statistics }

    private func add() {
        guard let draft else { rejected = true; return }
        rejected = false
        var updated = rules
        if let index = updated.firstIndex(where: { $0.id == draft.id }) {
            updated[index] = draft
        } else {
            updated.append(draft)
        }
        if store.change({ $0.staticResourceCacheRules = updated }) {
            prefix = ""
            days = String(StaticResourceCacheRule.defaultMaxAgeDays)
        }
    }
}
