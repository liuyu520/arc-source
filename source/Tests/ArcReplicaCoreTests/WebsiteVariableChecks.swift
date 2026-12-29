import ArcReplicaCore
import Foundation

func checkWebsiteVariables() throws {
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    let page = try url("https://example.com/a?q=hello%20world&flag=&solo=1&solo=2&keep=ok")
    let empty = URL(string: "https://example.com/a")!

    check("plain", WebsiteVariables.expand("hello", url: page, input: nil, clipboard: nil, responses: [:], now: now) == "hello")
    check("date", WebsiteVariables.expand("{{date}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == localDay(now))
    check("yesterday", WebsiteVariables.expand("{{yesterday}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == localDay(previousDay(now)))
    check("timestamp", WebsiteVariables.expand("{{timestamp}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == "1700000000")
    check("url decoded", WebsiteVariables.expand("{{url.param.q}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == "hello world")
    check("url empty", WebsiteVariables.expand("{{url.param.flag}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == "")
    check("url duplicate", WebsiteVariables.expand("{{url.param.solo}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == nil)
    check("url missing", WebsiteVariables.expand("{{url.param.missing}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == nil)
    check("url absent query", WebsiteVariables.expand("{{url.param.q}}", url: empty, input: nil, clipboard: nil, responses: [:], now: now) == nil)

    check("manual", WebsiteVariables.expand("{{input}}/{{clipboard}}", url: page, input: "typed", clipboard: "copied", responses: [:], now: now) == "typed/copied")
    check("missing input", WebsiteVariables.expand("{{input}}", url: page, input: nil, clipboard: "copied", responses: [:], now: now) == nil)
    check("missing clipboard", WebsiteVariables.expand("{{clipboard}}", url: page, input: "typed", clipboard: nil, responses: [:], now: now) == nil)
    check("no recursion", WebsiteVariables.expand("{{input}}", url: page, input: "{{date}}", clipboard: nil, responses: [:], now: now) == "{{date}}")
    check("json no recursion", WebsiteVariables.expand("{{step1.response.note}}", url: page, input: nil, clipboard: nil, responses: [1: "{\"note\":\"{{timestamp}}\"}"], now: now) == "{{timestamp}}")

    let body = "{\"data\":{\"id\":\"abc\",\"n\":42,\"ok\":true,\"items\":[{\"name\":\"zed\"},\"tail\"]},\"root\":false}"
    check("json string", WebsiteVariables.expand("{{step1.response.data.id}}", url: page, input: nil, clipboard: nil, responses: [1: body], now: now) == "abc")
    check("Large JSON identifiers remain exact", WebsiteVariables.expand("{{step1.response}}", url: page,
        input: nil, clipboard: nil, responses: [1: "9223372036854775807"]) == "9223372036854775807")
    check("json number", WebsiteVariables.expand("{{step1.response.data.n}}", url: page, input: nil, clipboard: nil, responses: [1: body], now: now) == "42")
    check("json bool", WebsiteVariables.expand("{{step1.response.data.ok}}", url: page, input: nil, clipboard: nil, responses: [1: body], now: now) == "true")
    check("json array", WebsiteVariables.expand("{{step1.response.data.items.0.name}}", url: page, input: nil, clipboard: nil, responses: [1: body], now: now) == "zed")
    check("json array scalar", WebsiteVariables.expand("{{step1.response.data.items.1}}", url: page, input: nil, clipboard: nil, responses: [1: body], now: now) == "tail")
    check("json object", WebsiteVariables.expand("{{step1.response.data}}", url: page, input: nil, clipboard: nil, responses: [1: body], now: now) == nil)
    check("json root bool", WebsiteVariables.expand("{{step2.response}}", url: page, input: nil, clipboard: nil, responses: [2: "false"], now: now) == "false")
    check("json missing", WebsiteVariables.expand("{{step1.response.data.nope}}", url: page, input: nil, clipboard: nil, responses: [1: body], now: now) == nil)
    check("bad json", WebsiteVariables.expand("{{step1.response.id}}", url: page, input: nil, clipboard: nil, responses: [1: "{"], now: now) == nil)
    check("missing step", WebsiteVariables.expand("{{step3.response.id}}", url: page, input: nil, clipboard: nil, responses: [1: body], now: now) == nil)
    check("numeric dict key", WebsiteVariables.expand("{{step1.response.0}}", url: page, input: nil, clipboard: nil, responses: [1: "{\"0\":\"key\"}"], now: now) == "key")

    check("unknown", WebsiteVariables.expand("{{nope}}", url: page, input: "x", clipboard: "y", responses: [:], now: now) == nil)
    check("malformed", WebsiteVariables.expand("{{date}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == nil)
    check("empty token", WebsiteVariables.expand("{{}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == nil)
    check("bad step", WebsiteVariables.expand("{{step0.response}}", url: page, input: nil, clipboard: nil, responses: [0: "1"], now: now) == nil)
    check("shell untouched", WebsiteVariables.expand("{{$(whoami)}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == nil)
    check("mixed", WebsiteVariables.expand("d={{date}} q={{url.param.keep}}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == "d=\(localDay(now)) q=ok")
    check("oversized", WebsiteVariables.expand(String(repeating: "a", count: 65_537), url: page, input: nil, clipboard: nil, responses: [:], now: now) == nil)
    check("oversized value", WebsiteVariables.expand("{{input}}", url: page, input: String(repeating: "a", count: 262_145), clipboard: nil, responses: [:], now: now) == nil)

    check("needs input", WebsiteVariables.requiresInput("pre {{input}}") && !WebsiteVariables.requiresInput("{{inputX}} {{clipboard}}"))
    check("needs clipboard", WebsiteVariables.requiresClipboard("{{clipboard}}") && !WebsiteVariables.requiresClipboard("{{input}}"))
    check("single brace literal", WebsiteVariables.expand("{date}", url: page, input: nil, clipboard: nil, responses: [:], now: now) == "{date}")
}

private func url(_ text: String) throws -> URL {
    guard let url = URL(string: text) else {
        throw URLError(.badURL)
    }
    return url
}

private func localDay(_ day: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.timeZone = .current
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter.string(from: day)
}

private func previousDay(_ day: Date) -> Date {
    Calendar.current.date(byAdding: .day, value: -1, to: day) ?? day
}
