import ArcReplicaCore
import Foundation

func runTextConversionChecks() {
    let input = "你好 +/?a=1&b#%\n~-._"
    let encoded = TextConversions.encodeURLComponent(input)
    check("URL components encode delimiters and round-trip UTF-8 without treating plus as space",
        encoded == "%E4%BD%A0%E5%A5%BD%20%2B%2F%3Fa%3D1%26b%23%25%0A~-._"
            && encoded?.removingPercentEncoding == input && "a+b".removingPercentEncoding == "a+b")
    check("HTML entities decode once without parsing surrounding markup or Markdown",
        TextConversions.unescapeHTML("  <b>**&lt;**</b>\n&amp;gt; &bogus; &amp") == "  <b>**<**</b>\n&gt; &bogus; &amp")
    check("Named, decimal, hexadecimal and multi-scalar entities can be mixed",
        TextConversions.unescapeHTML("&nbsp;&copy;&#20013;&#x1F600;&NotEqualTilde;&apos;&quot;") == "\u{a0}©中😀≂̸'\"")
    let snippet = "<a href=\"?a=1&b=2\">'&lt;'</a>"
    check("Escaping HTML protects quotes, brackets and ampersands and is reversible",
        TextConversions.escapeHTML(snippet) == "&lt;a href=&quot;?a=1&amp;b=2&quot;&gt;&#39;&amp;lt;&#39;&lt;/a&gt;"
            && TextConversions.unescapeHTML(TextConversions.escapeHTML(snippet)) == snippet)
}
