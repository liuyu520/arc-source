import ArcReplicaCore
import Foundation

extension BrowserStore {
    /// 规则变化后同步到缓存对象, 并送到所有已经打开的页面。隐私窗口和临时页面也在其中:
    /// 它们没有工作区状态, 但共用同一份缓存。
    func applyStaticResourceCacheRules() {
        let rules = state.staticResourceCacheRules ?? []
        staticResourceCache.update(rules: rules)
        let script = staticResourceCache.rulesScript()
        for page in controllers.values { page.staticResourceCacheRulesChanged(script) }
        for case let page? in transientControllers.values.map(\.value) {
            page.staticResourceCacheRulesChanged(script)
        }
    }
}
