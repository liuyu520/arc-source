import ArcReplicaDesign
import SwiftUI

/// One chapter of the settings form. `all` is the order of the chapters and of the outline.
enum SettingsCategory: String, CaseIterable, Identifiable, Hashable {
    case general
    case appearance
    case profiles
    case tabs
    case search
    case routing
    case shortcuts
    case privacy
    case automation
    case resourceCache
    case passwords
    case boost
    case sync

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "通用"
        case .appearance: return "外观"
        case .profiles: return "Spaces 与 Profile"
        case .tabs: return "标签页"
        case .search: return "搜索"
        case .routing: return "链接分流"
        case .shortcuts: return "快捷键"
        case .privacy: return "隐私与安全"
        case .automation: return "网站自动化"
        case .resourceCache: return "资源缓存"
        case .passwords: return "密码与通行密钥"
        case .boost: return "Boost"
        case .sync: return "同步"
        }
    }

    /// Which of the four scopes a change in this chapter acts on. The form used to mix all four
    /// without saying which was which, so a change made to one Profile could read as a change
    /// to every Space.
    var scope: Scope {
        switch self {
        case .profiles, .search, .privacy, .automation: return .profile
        case .appearance: return .space
        case .boost: return .website
        case .general, .tabs, .routing, .shortcuts, .passwords, .resourceCache, .sync: return .global
        }
    }

    /// Setting names inside the chapter. The outline searches these, so "归档" finds the chapter
    /// that owns "标签页自动归档时间" without the user having to know where it lives.
    var keywords: String {
        switch self {
        case .general: return "默认浏览器 导入 书签 本地会话 路径 引擎"
        case .appearance: return "Space 配色 背景色 主题 颜色"
        case .profiles: return "Profile 新建 归档 时间 历史 条数 Cookie 隔离 站点 域名 子域 服务器 IP 续期 登录"
        case .tabs: return "保持打开 挂起 标签样式 网址 前缀 图标 实时文件夹 标记 Tag 启动 载入 文件夹 默认 折叠"
        case .search: return "搜索引擎 站点搜索 关键词 模板"
        case .routing: return "Air Traffic Control ATC Little Arc 小窗 外部链接 其他应用 全局快捷键 点击 自动归档 域名"
        case .shortcuts: return "快捷键 按键 修饰键 命令"
        case .privacy: return "广告 追踪 拦截 清除 浏览数据 历史 Cookie 缓存"
        case .passwords: return "密码 自动填充 通行密钥 钥匙串"
        case .automation: return "工作流 填写 点击 规则 版本 历史 恢复 暂停 录制 cURL"
        case .resourceCache: return "静态资源 缓存 网址 前缀 域名 有效期 下载"
        case .boost: return "Boost CSS 样式 脚本"
        case .sync: return "云同步 文件夹 冲突 原版 Arc 重新继承 离线数据 补齐 复用 Cookie 登录"
        }
    }

    func matches(_ query: String) -> Bool {
        (title + " " + keywords).localizedCaseInsensitiveContains(query)
    }

    static let all: [SettingsCategory] = allCases

    enum Scope {
        case global
        case space
        case profile
        case website

        /// What the outline row says. Short, so it fits beside the title.
        var shortLabel: String {
            switch self {
            case .global: return "全局"
            case .space: return "当前 Space"
            case .profile: return "当前 Profile"
            case .website: return "当前网站"
            }
        }

        /// What the chapter heading says. It names the Profile, so the scope is not a guess.
        func label(profileName: String) -> String {
            switch self {
            case .global: return "对所有 Space 生效"
            case .space: return "只影响当前的 Space"
            case .profile: return "只影响 Profile「\(profileName)」"
            case .website: return "只影响当前网站"
            }
        }
    }
}

/// The first row of a chapter, and the row the outline scrolls to.
struct SettingsCategoryHeading: View {
    let category: SettingsCategory
    let profileName: String
    /// The Spaces that use this Profile, by title. Only a Profile-scoped chapter says them.
    var profileSpaces: [String] = []

    /// What resting on the heading adds: for a Profile, every Space it is used in.
    var hint: String {
        switch category.scope {
        case .profile:
            return profileSpaces.isEmpty
                ? "只影响 Profile「\(profileName)」"
                : "只影响 Profile「\(profileName)」，它用于：\(profileSpaces.joined(separator: "、"))"
        case .space: return "只影响当前的 Space"
        case .global: return "对所有 Space 生效"
        case .website: return "只影响当前网站"
        }
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(category.title).font(.system(size: TypeScale.headline, weight: .semibold))
            Text(category.scope.label(profileName: profileName))
                .font(.system(size: TypeScale.caption))
                .foregroundStyle(.secondary)
        }
        .help(hint)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityHint(hint)
    }
}

/// A small scope label beside a control whose scope is narrower than its chapter's heading says.
/// Controls that share the chapter's scope carry none: the heading already says it.
struct SettingsScopeChip: View {
    let scope: SettingsCategory.Scope
    /// What resting on the label adds.
    let hint: String

    var body: some View {
        Text(scope.shortLabel)
            .font(.system(size: TypeScale.caption, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(.quaternary, in: Capsule())
            .help(hint)
            .accessibilityLabel("作用范围：\(scope.shortLabel)")
            .accessibilityHint(hint)
    }
}
