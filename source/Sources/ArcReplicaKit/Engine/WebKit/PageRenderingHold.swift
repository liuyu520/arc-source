import ArcNativeBridge
import WebKit

/// Freezes animation frames, short timers, and CSS in every frame of one document.
///
/// Runs before `_suspendPage:` once a visit is older than fifteen minutes and still
/// inside an hour. The script runs first; animation pause waits for its own callback.
/// A page left less than fifteen minutes ago does not use this. The script runs in every frame,
/// including cross-origin ads, and the main frame asks children to take the same hold.
/// While the page is live, intervals stay on the native timer so the wrapper does not
/// add a callback to the foreground path.
enum PageRenderingHold {
    static let userScript = WKUserScript(
        source: #"""
            (() => {
              if (window.__arcReplicaHoldRendering) return;
              const raf = window.requestAnimationFrame.bind(window);
              const caf = window.cancelAnimationFrame.bind(window);
              const st = window.setTimeout.bind(window);
              const cto = window.clearTimeout.bind(window);
              const si = window.setInterval.bind(window);
              const ci = window.clearInterval.bind(window);
              let held = false;
              let rafSerial = 1;
              let timerSerial = 1000000000;
              const jobs = new Map();
              const pending = new Map();
              const style = document.createElement('style');
              style.textContent = 'html.__arcReplicaHold, html.__arcReplicaHold * { animation-play-state: paused !important; }';
              const mountStyle = () => {
                const parent = document.head || document.documentElement;
                if (parent && !style.isConnected) parent.appendChild(style);
              };
              const post = (frame, on) => {
                try { frame.contentWindow?.postMessage({ source: 'arc-replica', hold: on }, '*'); }
                catch (e) {}
              };
              const broadcast = (on) => {
                for (const frame of document.querySelectorAll('iframe,frame')) post(frame, on);
              };
              // A large document mutates on every inserted node. Scanning the whole
              // tree each time pegs the web process until WebKit kills it.
              const watch = new MutationObserver((records) => {
                if (!held) return;
                for (const record of records) {
                  for (const node of record.addedNodes) {
                    if (!(node instanceof Element)) continue;
                    if (node.matches('iframe,frame')) post(node, true);
                    for (const frame of node.querySelectorAll('iframe,frame')) post(frame, true);
                  }
                }
              });
              let watching = false;
              const setWatch = (on) => {
                const root = document.documentElement;
                if (on && !watching && root) {
                  watch.observe(root, { childList: true, subtree: true });
                  watching = true;
                } else if (!on && watching) {
                  watch.disconnect();
                  watching = false;
                }
              };
              const arm = (job) => {
                if (job.cancelled) return;
                if (job.native) { ci(job.native); job.native = 0; }
                cto(job.timer);
                job.timer = 0;
                if (!held) {
                  job.native = si(() => job.fn(...job.args), job.delay);
                  return;
                }
                const ms = Math.max(Number(job.delay) || 0, 1000);
                const tick = () => {
                  if (job.cancelled || !held) return;
                  job.fn(...job.args);
                  job.timer = st(tick, ms);
                };
                job.timer = st(tick, ms);
              };
              window.__arcReplicaHoldRendering = (on) => {
                const next = !!on;
                if (next === held) {
                  if (next) broadcast(true);
                  return;
                }
                held = next;
                const root = document.documentElement;
                if (root) root.classList.toggle('__arcReplicaHold', held);
                if (held) mountStyle();
                setWatch(held);
                for (const job of jobs.values()) arm(job);
                broadcast(held);
                if (held) return;
                const queued = Array.from(pending.values());
                pending.clear();
                for (const cb of queued) raf(cb);
              };
              window.addEventListener('message', (event) => {
                const data = event.data;
                if (!data || data.source !== 'arc-replica' || typeof data.hold !== 'boolean') return;
                if (event.source === window) return;
                window.__arcReplicaHoldRendering(data.hold);
              });
              window.addEventListener('load', (event) => {
                if (!held) return;
                try { event.target.contentWindow?.postMessage({ source: 'arc-replica', hold: true }, '*'); }
                catch (e) {}
              }, true);
              window.requestAnimationFrame = (cb) => {
                if (!held) return raf(cb);
                if (pending.size > 64) pending.delete(pending.keys().next().value);
                const id = ++rafSerial;
                pending.set(id, cb);
                return id;
              };
              window.cancelAnimationFrame = (id) => {
                if (pending.delete(id)) return;
                caf(id);
              };
              window.setTimeout = (fn, delay, ...args) => {
                const ms = held ? Math.max(Number(delay) || 0, 1000) : delay;
                return st(fn, ms, ...args);
              };
              window.setInterval = (fn, delay, ...args) => {
                const id = ++timerSerial;
                const job = { cancelled: false, native: 0, timer: 0, fn, delay, args };
                jobs.set(id, job);
                arm(job);
                return id;
              };
              const cancelJob = (id) => {
                const job = jobs.get(id);
                if (!job) return false;
                job.cancelled = true;
                if (job.native) ci(job.native);
                cto(job.timer);
                jobs.delete(id);
                return true;
              };
              window.clearTimeout = (id) => { if (!cancelJob(id)) cto(id); };
              window.clearInterval = (id) => { if (!cancelJob(id)) ci(id); };
            })();
            """#,
        injectionTime: .atDocumentStart, forMainFrameOnly: false, in: .defaultClient)

    /// Page-wide, including subframes. The script cannot reach a frame that has not loaded yet;
    /// WebKit's own animation pause does.
    @MainActor static func setAnimationsPaused(
        _ paused: Bool, on web: WKWebView, done: @escaping () -> Void = {}
    ) {
        var failure: NSString?
        guard !ARWebSetAnimationsPaused(web, paused, done, &failure) else { return }
        (web as? PageWebView)?.noteIfSuspended(failure)
        done()
    }
}
