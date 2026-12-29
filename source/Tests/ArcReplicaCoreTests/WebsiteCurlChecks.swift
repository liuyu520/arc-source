import ArcReplicaCore
import Foundation

func checkWebsiteCurlRequests() throws {
    let address = "https://filters.example.test/work?tenant=a#/dictionary"
    func parse(_ command: String) throws -> WebsiteCurlRequest {
        try WebsiteCurlRequest(command, relativeTo: address)
    }
    let copied = #"""
        curl 'https://FILTERS.example.test:443/api?q=x&filter=abc' \
          -H 'Content-Type: application/json; charset=utf-8' \
          -H 'X-Note: 研发' -H 'Sec-Fetch-Mode: cors' -H 'Content-Length: 999' \
          -H 'CoOkIe: stale=secret1' -b 'session=secret2' --cookie=secret3 \
          --data-raw '{"name":"O'\''Reilly","path":"a\\b"}' --compressed
        """#
    let request = try parse(copied.replacingOccurrences(of: "\n", with: "\r\n"))
    check("A multiline browser cURL preserves JSON, escapes, query and custom headers",
        request.method == "POST" && request.url.query == "q=x&filter=abc"
            && request.body == #"{"name":"O'Reilly","path":"a\\b"}"#
            && request.headers == [["Content-Type", "application/json; charset=utf-8"], ["X-Note", "研发"]])
    let step = WebsiteFillRule.Step(.curl, target: copied, text: "unused")
    let prepared = step.prepared(for: address)
    let rule = WebsiteFillRule(steps: [prepared ?? step], onVisit: false)
    let encoded = try JSONEncoder().encode(rule)
    let decoded = try JSONDecoder().decode(WebsiteFillRule.self, from: encoded)
    let restored = try parse(decoded.steps[0].target)
    check("Only the editable cookie-free cURL survives a profile round trip",
        prepared != nil && request.removedCookies && !restored.removedCookies
            && !String(decoding: encoded, as: UTF8.self).contains("secret")
            && restored.body == request.body && restored.headers == request.headers
            && restored.url == request.url && decoded == rule && prepared?.text == ""
            && prepared?.prepared(for: address) == prepared)
    var paused = step
    paused.isEnabled = false
    let sanitized = paused.prepared(for: address)
    check("Pausing cURL preserves its switch without saving copied cookies or unsupported credentials",
        sanitized?.isEnabled == false && sanitized?.target == prepared?.target && sanitized?.text == ""
            && WebsiteFillRule.Step(.curl, isEnabled: false).prepared(for: address)?.target == ""
            && WebsiteFillRule.Step(.curl, target: "curl /api -H 'Authorization: Bearer abc'", isEnabled: false)
                .prepared(for: address) == nil)
    let form = try parse(#"curl /api -XPATCH -H'X-Test: a:b' -d 'a=b' --data-urlencode 'q=甲 & x' -LsS"#)
    let query = try parse(#"curl --url=/items?limit=2 -G -d offset=1 --data-urlencode 'q=x+y'"#)
    let json = try parse(#"curl /api --json "{\"key\":\"value\"}""#)
    let raw = try parse(#"curl /api --data-raw '@literal'"#)
    let blank = try parse(#"curl /api -d ''"#)
    let ansi = try parse(#"curl /api --data-raw $'one\ntwo\t\'three\''"#)
    check("Method, form encoding, query append, empty body, ANSI and JSON quoting match browser cURL",
        form.method == "PATCH" && form.body == "a=b&q=%E7%94%B2%20%26%20x" && form.followRedirects
            && form.headers == [["X-Test", "a:b"], ["Content-Type", "application/x-www-form-urlencoded"]]
            && query.url.absoluteString == "https://filters.example.test/items?limit=2&offset=1&q=x%2By"
            && query.method == "GET" && query.body == nil && raw.body == "@literal"
            && json.body == #"{"key":"value"}"# && json.headers.contains(["Content-Type", "application/json"])
            && blank.body == "" && blank.method == "POST" && ansi.body == "one\ntwo\t'three'")
    let invalid = [
        "curl", "curl file:///etc/passwd", "curl https://other.example.test/", "curl //other.example.test/",
        "curl http://filters.example.test/api", "curl https://filters.example.test:8443/api",
        "curl https://user@filters.example.test/", "curl https://filters.example.test.evil.test/",
        "curl /one /two", "curl /api -H 'X: a\r\nb'", "curl /api -H 'Authorization: Bearer abc'",
        "curl /api --data @file", "curl /api --data-binary @-", "curl /api -H @file",
        "curl /api -K config", "curl /api --output file", "curl /api -X TRACE", "curl /api -X GET -d x",
        "curl /api | cat", "curl /api; echo hi", "curl /api\ncurl /api", "curl /api > file",
        "curl /api -H \"X: $(echo hi)\"", "curl /api -d 'unterminated", "curl /api -H", "curl /api -d \\",
    ]
    check("Website cURL rejects foreign origins, file access, shell expressions and invalid options",
        invalid.allSatisfy { WebsiteFillRule.Step(.curl, target: $0).prepared(for: address) == nil })
}
