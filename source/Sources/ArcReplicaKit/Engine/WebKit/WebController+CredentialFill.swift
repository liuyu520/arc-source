import AppKit
import ArcReplicaCore
import WebKit

extension WebController {
    static let credentialHandlerName = "arcCredential"
    static let loginFields = #"""
        function purpose(input) {
          return input.autocomplete.toLowerCase().split(/\s+/).filter(token => token !== 'webauthn').at(-1);
        }
        function role(input) {
          if (!(input instanceof HTMLInputElement) || input.matches(':disabled') || input.readOnly ||
              input.closest('[inert]') || !input.getClientRects().length ||
              getComputedStyle(input).visibility !== 'visible' ||
              !['text', 'email', 'tel', 'password'].includes(input.type)) return null;
          const field = purpose(input);
          if (field === 'current-password' || field === 'username') return field;
          if (field && !['on', 'off', 'email'].includes(field)) return null;
          const hint = [input.name, input.id, input.getAttribute('aria-label')].join(' ');
          if (input.type === 'password') return /confirm|repeat|new/i.test(hint) ? null : 'current-password';
          return input.type === 'email' || /user|email|login|account/i.test(hint) ? 'username' : null;
        }

        function fields(form, root) {
          const inputs = Array.from(form ? form.elements : root.querySelectorAll('input'))
            .filter(input => input instanceof HTMLInputElement);
          const passwords = inputs.filter(input => role(input) === 'current-password');
          const password = passwords.find(input => purpose(input) === 'current-password') || passwords[0];
          const signups = new Set(inputs.filter(input => purpose(input) === 'new-password').map(input => input.form));
          const users = inputs.filter(input => role(input) === 'username' &&
            (password ? input.form === password.form : !signups.has(input.form)));
          const user = users.find(input => purpose(input) === 'username') || users[0];
          return {user, password, ambiguous: new Set(passwords.map(input => input.form)).size > 1};
        }
        function context() {
          let root = document;
          while (root.activeElement?.shadowRoot?.activeElement) root = root.activeElement.shadowRoot;
          const active = root.activeElement;
          return {root, active, ...fields(active?.form || active?.closest('form'), root)};
        }
        """# + "\n"

    static var credentialObserver: WKUserScript {
        let script =
            loginFields + #"""
                window.arcCredentialDocument = Array.from(crypto.getRandomValues(new Uint32Array(4))).join('-');
                document.addEventListener('submit', event => {
                  if (!isSecureContext || !['https:', 'http:'].includes(location.protocol) ||
                      !event.isTrusted || !(event.target instanceof HTMLFormElement)) return;
                  const pair = fields(event.target, document);
                  if (!pair.password?.value) return;
                  window.webkit.messageHandlers.arcCredential.postMessage({
                    origin: self.origin, username: pair.user?.value ?? '', password: pair.password.value
                  });
                }, true);
                """#
        return WKUserScript(
            source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .defaultClient)
    }

    /// Mirrors the tab's persisted mute onto media elements. It must live in the page world so
    /// `evaluateJavaScript` — which runs there — can both drive and observe it; the credentials
    /// observer stays in `defaultClient` because sites must not see its internals. WebKit page mute also covers
    /// WebAudio, but only the DOM flag is observable from a page and survives the private bit
    /// being reset by engine quirks; both are applied together.
    static var muteObserver: WKUserScript {
        let script = #"""
            (() => {
              let muted = false, level = 1;
              const savedMute = new WeakMap(), savedVolume = new WeakMap();
              function mirror(element, key, override, saved) {
                const current = element[key];
                const prior = saved.get(element);
                if (override === null) {
                  if (prior && current === prior.applied && current !== prior.original) element[key] = prior.original;
                  saved.delete(element);
                } else {
                  const original = prior && current === prior.applied ? prior.original : current;
                  saved.set(element, {original, applied: override});
                  if (current !== override) element[key] = override;
                }
              }
              function apply(element) {
                if (!(element instanceof HTMLMediaElement)) return;
                mirror(element, 'muted', element.isConnected && muted ? true : null, savedMute);
                mirror(element, 'volume', element.isConnected && level < 1 ? level : null, savedVolume);
              }
              function visit(node) {
                if (!(node instanceof Element)) return;
                apply(node);
                node.querySelectorAll('audio,video').forEach(apply);
              }
              const observer = new MutationObserver(records => {
                for (const record of records) {
                  record.removedNodes.forEach(visit);
                  record.addedNodes.forEach(visit);
                }
              });
              const changed = event => apply(event.target);
              function update(nextMute, nextLevel) {
                if (muted === nextMute && level === nextLevel) return;
                // Flush removals before disconnecting so detached elements regain their own settings.
                for (const record of observer.takeRecords()) record.removedNodes.forEach(visit);
                muted = nextMute;
                level = nextLevel;
                if (muted || level < 1) {
                  observer.observe(document, {childList: true, subtree: true});
                  document.addEventListener('volumechange', changed, true);
                } else {
                  observer.disconnect();
                  document.removeEventListener('volumechange', changed, true);
                }
                document.querySelectorAll('audio,video').forEach(apply);
              }
              window.__arcReplicaSetMuted = flag => update(flag, level);
              window.__arcReplicaSetVolume = value => update(muted, value);
            })();
            """#
        return WKUserScript(
            source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true)
    }

    var credentialWindow: NSWindow? {
        guard !isDisposed, !isChoosingPassword, let store, store.palette == nil, store.library == nil,
            store.peek == nil || transient, let window = web.window, window.isKeyWindow,
            window.attachedSheet == nil, !web.isHiddenOrHasHiddenAncestor,
            transient || (store.owns(self) && store.state.presentedTabIDs.contains(id))
        else { return nil }
        return window
    }

    func credentialTarget(manual: Bool = false) -> CredentialTarget? {
        guard let window = credentialWindow, let document = credentialDocument,
            let site = CredentialSite(web.url), manual || site.allowsAutomaticLogin
        else { return nil }
        return CredentialTarget(page: self, window: window, site: site, document: document)
    }

    func probeLoginForm() async -> Bool {
        await waitUntilLive()
        let result = await invokeWebScript(
            on: web, Self.loginFields + "return Boolean(context().password);",
            contentWorld: .defaultClient)
        return result as? Bool == true
    }

    @discardableResult
    func autoFillLoginForm() async -> Bool {
        guard !transient, let store, store.credentials.autofill,
            let target = credentialTarget()
        else { return false }
        let matches = store.credentials.candidates(for: target.site, profileID: profileID, manual: true)
        guard matches.count == 1, let credential = matches.first else { return false }
        return await fillCredential(credential, target: target, automatic: true)
    }

    func fillCredential(_ credential: Credential, target: CredentialTarget, automatic: Bool = false) async
        -> Bool
    {
        await waitUntilLive()
        guard let current = credentialTarget(manual: !automatic), target.page === self,
            target.window === current.window,
            let window = current.window, target.document == current.document, target.site == current.site,
            credential.available(at: current.site, in: profileID, manual: !automatic),
            let store, store.credentials.error == nil,
            store.credentials.all.contains(where: { $0.hasSameEdit(as: credential) }),
            automatic ? store.credentials.autofill : (Self.focused(in: window) ?? self) === self
        else { return false }
        let script =
            Self.loginFields + #"""
                if (window.arcCredentialDocument !== token || self.origin !== origin || document.hidden) return false;
                const {user, password: field, active, ambiguous} = context();
                if (!field || ambiguous || active instanceof HTMLIFrameElement || active?.isContentEditable ||
                    active instanceof HTMLTextAreaElement || (active instanceof HTMLInputElement && !role(active))) return false;
                if (automatic && (field.value || user?.value)) return false;
                function set(input, value) {
                  Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(input, value);
                }
                // Set both before dispatch: the first input event can synchronously replace the form.
                if (user) set(user, username);
                set(field, secret);
                for (const input of [user, field].filter(Boolean)) {
                  input.dispatchEvent(new Event('input', {bubbles: true}));
                  input.dispatchEvent(new Event('change', {bubbles: true}));
                }
                return true;
                """#
        let result = await invokeWebScript(
            on: web, script,
            arguments: [
                "origin": target.site.origin, "token": target.document, "automatic": automatic,
                "username": credential.username, "secret": credential.password,
            ],
            contentWorld: .defaultClient)
        return result as? Bool == true
    }

    /// Runs the automatic fill shortly after load so late client-side renders
    /// have produced their form. Cancelled by the next navigation.
    func scheduleAutoFill() {
        autoFillTask?.cancel()
        guard store?.credentials.autofill == true else { return }
        autoFillTask = Task { [weak self] in
            guard let self else { return }
            // Two bounded attempts cover both server-rendered and deferred forms.
            for attempt in 0..<2 {
                if attempt > 0 {
                    try? await Task.sleep(nanoseconds: 700_000_000)
                    guard !Task.isCancelled else { return }
                }
                guard !isDisposed, !Task.isCancelled else { return }
                if await autoFillLoginForm() { return }
            }
        }
    }

    func receiveCredential(_ message: WKScriptMessage) {
        guard !privateSession, let store,
            let site = CredentialSite(message.frameInfo.request.url), site.allowsAutomaticLogin,
            let body = message.body as? [String: String], body["origin"] == site.origin,
            let username = body["username"], let password = body["password"],
            !password.isEmpty
        else { return }
        store.offerCredentialSave(
            CapturedLogin(site: site, username: username, password: password), from: self)
    }
}
