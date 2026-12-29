import ArcReplicaCore
import Foundation
import WebKit

/// One compiled rule list per Profile. The source is the same built-in set until a Profile stores
/// its own rules; the identifier stays separate so lists are not one global installation.
@MainActor final class ContentRuleCenter {
    static let encodedRules = """
        [
          {"trigger":{"url-filter":"https?://([^/]*\\\\.)?doubleclick\\\\.net/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"https?://([^/]*\\\\.)?googlesyndication\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"https?://([^/]*\\\\.)?google-analytics\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"https?://([^/]*\\\\.)?googletagmanager\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"https?://([^/]*\\\\.)?googletagservices\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"https?://([^/]*\\\\.)?facebook\\\\.net/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"https?://([^/]*\\\\.)?scorecardresearch\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"https?://([^/]*\\\\.)?adnxs\\\\.com/"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"https?://adservice\\\\.google\\\\.com/"},"action":{"type":"block"}}
        ]
        """
    private var lists: [UUID: WKContentRuleList] = [:]
    private typealias Completion = (WKContentRuleList?, Error?) -> Void
    private var pending: [UUID: [Completion]] = [:]

    func prepare(_ page: WebController, completion: @escaping (Bool) -> Void = { _ in }) {
        let profile = page.profileID
        guard page.store?.blocksContent(for: profile) == true else {
            page.removeContentRules()
            completion(!page.isDisposed)
            return
        }
        if let list = lists[profile] {
            page.installContentRules(list)
            completion(!page.isDisposed)
            return
        }
        let waiting = pending[profile] != nil
        pending[profile, default: []].append { [weak page, weak web = page.web] list, error in
            guard let page, !page.isDisposed, page.web === web, let store = page.store else {
                completion(false)
                return
            }
            if !store.blocksContent(for: profile) {
                page.removeContentRules()
            } else if let list {
                page.installContentRules(list)
            } else {
                let message = "内容规则编译失败：" + (error?.localizedDescription ?? "无法载入规则")
                store.message = message
                page.failure = message
                completion(false)
                return
            }
            completion(true)
        }
        guard !waiting else { return }
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "arc-replica.blockers.\(profile.uuidString)",
            encodedContentRuleList: Self.encodedRules
        ) { [self] list, error in
            if let list { lists[profile] = list }
            let waiters = pending.removeValue(forKey: profile) ?? []
            for waiter in waiters { waiter(list, error) }
        }
    }
}
