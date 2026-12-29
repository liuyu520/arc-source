import ArcReplicaDesign
import SwiftUI

/// The settings table of contents. Every control stays in one form, so nothing here decides what
/// exists; the outline only says where a chapter starts and what that chapter acts on.
struct SettingsOutline: View {
    let profileName: String
    let choose: (SettingsCategory) -> Void
    @State private var query = ""

    private var shown: [SettingsCategory] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? SettingsCategory.all : SettingsCategory.all.filter { $0.matches(trimmed) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(symbol: .search).font(.system(size: TypeScale.callout)).foregroundStyle(.secondary)
                TextField("搜索设置", text: $query).textFieldStyle(.plain).font(.system(size: TypeScale.body))
                    .accessibilityIdentifier(InterfaceID.settingsSearch)
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(symbol: .close).font(.system(size: TypeScale.caption, weight: .semibold))
                            .foregroundStyle(.secondary).padding(3).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).accessibilityLabel("清除搜索")
                }
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: Radius.sm))
            .padding(12)
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(shown) { category in row(category) }
                    if shown.isEmpty {
                        Text("没有匹配的设置").font(.system(size: TypeScale.callout)).foregroundStyle(.secondary)
                            .padding(.horizontal, 8).padding(.vertical, 12)
                    }
                }
                .padding(.horizontal, 8).padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
        }
        .frame(width: 216)
        .background(.quaternary.opacity(0.3))
    }

    private func row(_ category: SettingsCategory) -> some View {
        SidebarHoverReader { hovering in
            Button {
                choose(category)
            } label: {
                HStack(spacing: 8) {
                    Text(category.title).font(.system(size: TypeScale.callout))
                    Spacer(minLength: 0)
                    Text(category.scope.shortLabel)
                        .font(.system(size: TypeScale.caption))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 8).padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(
                hovering ? Color.primary.opacity(0.06) : .clear, in: RoundedRectangle(cornerRadius: Radius.sm)
            )
            .motionAnimation(Motion.quick, value: hovering)
        }
        .accessibilityLabel("\(category.title)，\(category.scope.shortLabel)")
        .accessibilityIdentifier(InterfaceID.settingsCategory(category))
        .accessibilityHint("跳到\(category.title)")
    }
}
