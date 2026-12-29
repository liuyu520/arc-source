import ArcReplicaCore
import Foundation
import WebKit

@MainActor protocol BrowserEngine: AnyObject {
    var displayName: String { get }
    func makeSession(id: UUID, profile: BrowserProfile, store: BrowserStore, transient: Bool)
        -> BrowserSession
}

@MainActor final class WebKitBrowserEngine: BrowserEngine {
    let displayName = "WebKit"

    static func isNavigationCancellation(_ error: Error) -> Bool {
        let error = error as NSError
        // A navigation handed to WKDownload reports a policy interruption to the original frame.
        return (error.domain == NSURLErrorDomain && error.code == NSURLErrorCancelled)
            || (error.domain == "WebKitErrorDomain"
                && error.code == WebKitErrorFrameLoadInterruptedByPolicyChange)
    }

    static func configuration(dataStore: WKWebsiteDataStore) -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = dataStore
        // Keep WebKit's platform and engine tokens, and identify as a desktop browser
        // so sites that detect Safari serve their full page instead of a redirect loop.
        configuration.applicationNameForUserAgent = "Version/17.0 Safari/605.1.15"
        return configuration
    }

    func makeSession(id: UUID, profile: BrowserProfile, store: BrowserStore, transient: Bool)
        -> BrowserSession
    {
        WebController(
            id: id, profileID: profile.id, store: store, dataStore: store.dataStore(profile.id),
            transient: transient)
    }
}
