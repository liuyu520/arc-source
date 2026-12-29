import ArcReplicaCore
import WebKit

extension WebController {
    struct WebsiteCurlResponse {
        let status: Int
        let preview: String
        let truncated: Bool
    }

    /// Run inside this document's isolated world, using its actual Profile/Space store, including
    /// HttpOnly cookies and Set-Cookie updates. No cookie export, shell, or shared URLSession.
    func performWebsiteCurl(
        _ request: WebsiteCurlRequest, at address: String, document: String?, preview: Bool,
        onResponse: (WebsiteCurlResponse) -> Void
    ) async -> WebsiteStepResult {
        let id = UUID().uuidString
        let script = #"""
            if (location.href !== new URL(address).href || (token && window.arcCredentialDocument !== token))
              return 'unavailable';
            const url = new URL(endpoint);
            if (url.origin !== location.origin || url.username || url.password) return 'unavailable';
            const controller = new AbortController();
            window.arcWebsiteRequest = {id, controller};
            let timer;
            try {
              const signal = typeof AbortSignal.any === 'function' && typeof AbortSignal.timeout === 'function'
                ? AbortSignal.any([controller.signal, AbortSignal.timeout(deadline)])
                : controller.signal;
              if (signal === controller.signal) {
                timer = setTimeout(() => controller.abort(new DOMException('Timeout', 'TimeoutError')), deadline);
              }
              const response = await fetch(url, {
                method, headers, body: payload, signal, mode: 'same-origin', credentials: 'same-origin',
                redirect: follow ? 'follow' : 'manual', cache: 'no-store'
              });
              if (response.type === 'opaqueredirect') return 'redirected';
              const type = response.headers.get('content-type') || '';
              const text = preview && /^(text\/|application\/(?:[\w.+-]*json|[\w.+-]*xml|javascript|x-www-form-urlencoded))/i.test(type);
              const reader = response.body?.getReader();
              const decoder = new TextDecoder();
              let sample = '', remaining = 8192, truncated = false;
              // Drain to completion without retaining large responses, even when no preview is requested.
              if (reader) {
                while (true) {
                  const {value, done} = await reader.read();
                  if (done) break;
                  if (!text) continue;
                  const chunk = value.subarray(0, remaining);
                  sample += decoder.decode(chunk, {stream: true});
                  remaining -= chunk.length;
                  if (chunk.length < value.length) truncated = true;
                }
                if (!truncated) sample += decoder.decode();
              }
              if (location.href !== new URL(address).href) return 'unavailable';
              return {status: response.status, preview: sample, truncated};
            } catch (error) {
              if (error.name === 'TimeoutError') return 'timedOut';
              return controller.signal.aborted ? 'unavailable' : 'requestFailed';
            } finally {
              clearTimeout(timer);
              if (window.arcWebsiteRequest?.id === id) delete window.arcWebsiteRequest;
            }
            """#
        let deadline = 30
        // Fetch accepts byte strings for header values, just like the page-world header compatibility script.
        let headers = request.headers.map { field in
            let value = field[1]
            if value.unicodeScalars.allSatisfy({ $0.value <= 255 }) { return field }
            return [field[0], String(String.UnicodeScalarView(value.utf8.map { Unicode.Scalar($0) }))]
        }
        let arguments: [String: Any] = [
            "id": id, "address": address, "token": document ?? "", "endpoint": request.url.absoluteString,
            "headers": headers, "method": request.method, "payload": request.body as Any? ?? NSNull(),
            "preview": preview, "follow": request.followRedirects, "deadline": deadline * 1000,
        ]
        let raw = await withTaskCancellationHandler {
            guard !Task.isCancelled else { return nil as Any? }
            return await invokeWebScript(
                on: web, script, arguments: arguments, contentWorld: .defaultClient, timeout: TimeInterval(deadline + 2))
        } onCancel: { [weak self] in
            Task { @MainActor in self?.abortWebsiteCurl(id) }
        }
        guard !Task.isCancelled, websiteAutomationAddress == address else { return .unavailable }
        if let value = raw as? String { return WebsiteStepResult(rawValue: value) ?? .requestFailed }
        guard let row = raw as? [String: Any], let status = row["status"] as? Int else {
            abortWebsiteCurl(id)
            return .requestFailed
        }
        onResponse(WebsiteCurlResponse(
            status: status, preview: row["preview"] as? String ?? "", truncated: row["truncated"] as? Bool ?? false))
        return (200..<300).contains(status) ? .done : .httpFailure
    }

    private func abortWebsiteCurl(_ id: String) {
        guard !isDisposed else { return }
        invokeWebScript(
            on: web,
            "if (window.arcWebsiteRequest?.id === id) window.arcWebsiteRequest.controller.abort();",
            arguments: ["id": id], contentWorld: .defaultClient
        ) { _ in }
    }
}
