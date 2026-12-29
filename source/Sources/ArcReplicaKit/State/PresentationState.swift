import AppKit
import ArcReplicaCore

enum LibraryPage: String, Identifiable {
    case archive = "归档"
    case history = "历史"
    case downloads = "下载"
    case activity = "任务管理器"
    case passwords = "密码"
    case settings = "设置"
    case notes = "笔记"
    case files = "文件"
    case canvas = "画布"
    var id: String { rawValue }

    init?(_ destination: ArcInternalScheme.Destination) {
        switch destination {
        case .notes: self = .notes
        case .files: self = .files
        case .canvas: self = .canvas
        case .searchEngines, .shortcuts, .settings: self = .settings
        default: return nil
        }
    }
}
struct PeekRequest: Identifiable {
    let id = UUID()
    let navigation: URLRequest
    let profileID: UUID
    let websiteSpace: UUID?
}
struct SidebarIconRequest: Identifiable {
    let id: SidebarIconTarget
    let title: String
    let current: JSONValue?
}
/// A captured login offered as an unobtrusive save bar after a form submit.
struct PendingCredentialSave: Identifiable, Equatable {
    let id = UUID()
    let pageID: UUID
    let profileID: UUID
    let login: CapturedLogin
    let previous: Credential?
}
struct CapturedLogin: Equatable {
    let site: CredentialSite
    let username: String
    let password: String
}
struct CredentialTarget {
    weak var page: WebController?
    weak var window: NSWindow?
    let site: CredentialSite
    let document: String
}

struct CredentialPickerRequest: Identifiable {
    let target: CredentialTarget
    let id = UUID()
    let host: String
    let credentials: [Credential]
}
enum PaletteMode: Hashable {
    case newTab, navigate
    // Reopening the same tab starts a fresh draft even within one SwiftUI update.
    case editAddress(tabID: UUID, presentationID: UUID = UUID())
}

struct PageSummary: Identifiable {
    let id = UUID()
    let title: String
    let text: String
}

struct SnapshotAnnotation: Identifiable {
    let id = UUID()
    let image: NSImage
    var cropping = false
}
