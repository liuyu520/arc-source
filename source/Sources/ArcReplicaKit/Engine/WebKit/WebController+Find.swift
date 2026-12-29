import WebKit

/// Positions are one-based. A zero position means the query has not produced a match yet.
struct PageFindResult: Decodable {
    var index = 0
    var total = 0
    var offset = 0
    var snippets: [String] = []
    var markers: [Double] = []
    var currentMarker: Double?
    struct MatchRect: Decodable {
        let x, y, width, height: Double
    }
    var matchRect: MatchRect?
    var error: String?
}

extension WebController {
    static let findChangeHandler = "arcFindChanged"

    func selectedFindText() async -> String {
        await waitUntilLive()
        guard !isDisposed, !Task.isCancelled else { return "" }
        let selection = await invokeWebScript(
            on: web, "return window.getSelection()?.toString().trim().slice(0, 4096) || ''",
            contentWorld: .defaultClient)
        return selection as? String ?? ""
    }

    func findMatches(
        _ text: String, literal: Bool, position: Int, previewOffset: Int? = nil,
        requestID: UUID? = nil, refresh: Bool = false, countOnly: Bool = false
    ) async -> PageFindResult? {
        // Counting another tab must never thaw it or alter its search, selection or scroll offset.
        if countOnly {
            guard canCountPageMatches else { return nil }
        } else {
            await waitUntilLive()
        }
        guard !isDisposed, !Task.isCancelled else { return nil }
        let request: [String: Any] = [
            "text": text, "literal": literal, "position": position,
            "preview": previewOffset ?? -1, "countOnly": countOnly,
            "id": requestID?.uuidString ?? "", "refresh": refresh,
        ]
        guard let value = await invokeWebScript(
            on: web, Self.findScript, arguments: ["request": request], contentWorld: .defaultClient,
            timeout: countOnly ? 1 : 5
        ) as? [String: Any], let data = try? JSONSerialization.data(withJSONObject: value)
        else { return nil }
        return try? JSONDecoder().decode(PageFindResult.self, from: data)
    }

    func endFind(restore: Bool, clearOnly: Bool = false) {
        guard !isDisposed else { return }
        invokeWebScript(
            on: web, "globalThis.arcPageFind?.finish(restore, clearOnly)",
            arguments: ["restore": restore, "clearOnly": clearOnly], contentWorld: .defaultClient
        ) { _ in }
    }

    // The index and the original scroll offsets live only in WebKit's isolated document world.
    // Page code cannot read the query. Keep the page's own highlights and DOM nodes intact.
    private static let findScript = #"""
        if (!document.body || !CSS.highlights || !globalThis.Highlight ||
            document.contentType === 'application/pdf') return null;

        function buildIndex() {
          const blocks = [];
          const parents = new Map();
          function blockFor(element) {
            if (!element) return null;
            if (parents.has(element)) return parents.get(element);
            let block = null;
            if (!element.matches('script,style,noscript,template,textarea,select,input')) {
              const style = getComputedStyle(element);
              if (style.display !== 'none' && style.visibility !== 'hidden' &&
                  style.contentVisibility !== 'hidden' && style.opacity !== '0') {
                const parent = element === document.body ? element : blockFor(element.parentElement);
                if (parent) block = ['inline', 'contents'].includes(style.display) ? parent : element;
              }
            }
            parents.set(element, block);
            return block;
          }
          const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
          for (let node; (node = walker.nextNode());) {
            if (!node.length) continue;
            const parent = blockFor(node.parentElement);
            if (!parent) continue;
            let block = blocks.at(-1);
            if (block?.parent !== parent) {
              block = { parent, text: '', nodes: [] };
              blocks.push(block);
            }
            block.nodes.push({ node, start: block.text.length });
            block.text += node.data;
          }
          return blocks;
        }

        // This function is also used in the time-limited regular expression worker.
        function matchText(texts, query, literal, countOnly) {
          // Store UTF-16 offsets, not live Range objects. Other tabs only need the count.
          const hits = { count: 0, chunks: [], parts: [] };
          function add(block, start, length, parts) {
            const index = hits.count++;
            if (countOnly) return;
            const chunk = Math.floor(index / 1024), offset = (index % 1024) * 3;
            const data = hits.chunks[chunk] ??= new Uint32Array(3072);
            data[offset] = block;
            data[offset + 1] = start;
            data[offset + 2] = length;
            if (parts) hits.parts[index] = parts;
          }
          const escape = s => s.replace(/[.*+?^$()|[\]\\]/g, '\\$&');
          let source, terms;
          if (literal) source = escape(query);
          else if (query.length > 2 && query.startsWith('/') && query.endsWith('/')) {
            source = query.slice(1, -1);
          } else if (query.length >= 2 && query.startsWith('"') && query.endsWith('"')) {
            source = escape(query.slice(1, -1));
          } else if (query.includes('|')) {
            source = query.split('|').map(s => s.trim()).filter(Boolean).map(escape).join('|');
          } else {
            terms = query.trim().split(/\s+/);
            source = escape(terms[0]);
          }
          if (!source) return hits;
          const re = new RegExp(source, 'giu');
          const words = terms?.length > 1 ? terms.map(word => new RegExp(escape(word), 'iu')) : null;
          for (const [i, text] of texts.entries()) {
            if (words) {
              // One stop per paragraph. Keep every term visible, even when their order differs.
              const parts = [];
              for (const word of words) {
                const match = word.exec(text);
                if (!match) break;
                parts.push([match.index, match[0].length]);
              }
              if (parts.length !== words.length) continue;
              parts.sort((a, b) => a[0] - b[0]);
              add(i, ...parts[0], parts);
            } else {
              for (const match of text.matchAll(re)) {
                if (!match[0].length) continue;
                add(i, match.index, match[0].length);
              }
            }
          }
          return hits;
        }

        async function matches(blocks) {
          const texts = blocks.map(block => block.text);
          const args = [texts, request.text, request.literal, request.countOnly];
          if (request.literal || !/^\/.+\/$/s.test(request.text)) return matchText(...args);
          // Even a short expression can backtrack indefinitely on an untrusted document.
          const code = 'onmessage = e => { try { postMessage((' + matchText.toString() +
            ')(...e.data)) } catch { postMessage(null) } }';
          const url = URL.createObjectURL(new Blob([code], {type: 'text/javascript'}));
          let worker, timer;
          try {
            worker = new Worker(url);
            return await new Promise((resolve, reject) => {
              timer = setTimeout(() => reject('正则超时'), 800);
              worker.onmessage = e => e.data ? resolve(e.data) : reject('正则无效');
              worker.onerror = () => reject('正则不可用');
              worker.postMessage(args);
            });
          } finally {
            clearTimeout(timer);
            worker?.terminate();
            URL.revokeObjectURL(url);
          }
        }

        function makeRange(block, start, length) {
          const nodes = block.nodes;
          function point(offset) {
            let low = 0, high = nodes.length;
            while (low + 1 < high) {
              const mid = (low + high) >> 1;
              if (nodes[mid].start <= offset) low = mid;
              else high = mid;
            }
            return nodes[low];
          }
          const first = point(start), last = point(start + length - 1);
          const range = new Range();
          range.setStart(first.node, start - first.start);
          range.setEnd(last.node, start + length - last.start);
          return range;
        }

        function hitAt(hits, index) {
          const data = hits.chunks[Math.floor(index / 1024)], offset = (index % 1024) * 3;
          return [data[offset], data[offset + 1], data[offset + 2]];
        }

        function rangesAt(state, index) {
          const [i, start, length] = hitAt(state.hits, index);
          const parts = state.hits.parts[index] || [[start, length]];
          return parts.map(([at, size]) => makeRange(state.blocks[i], at, size));
        }

        // When text is prepended, an existing live Range still points at the original text node.
        function anchoredPosition(state, fallback) {
          const range = state.active;
          if (!range || !range.startContainer.isConnected || range.collapsed) return fallback;
          const node = range.startContainer;
          const block = state.blocks.findIndex(b => b.nodes.some(n => n.node === node));
          if (block < 0) return fallback;
          const start = state.blocks[block].nodes.find(n => n.node === node).start + range.startOffset;
          let low = 0, high = state.hits.count;
          while (low < high) {
            const mid = Math.floor((low + high) / 2);
            const [i, at] = hitAt(state.hits, mid);
            if (i === block && at === start) return mid;
            if (i < block || (i === block && at < start)) low = mid + 1;
            else high = mid;
          }
          return fallback;
        }

        function documentHeight() {
          return Math.max(document.scrollingElement?.scrollHeight || 0, innerHeight, 1);
        }

        // WebKit resolves both endpoints of each highlight against every line in a long text node.
        // Interpolate from the scrollbar samples, then paint just the viewport plus a small margin.
        function paint(state) {
          if (!state.blocks || !state.hits?.count) return;
          const total = state.hits.count;
          let start = 0, end = total;
          if (total > 120) {
            const middle = (scrollY + innerHeight / 2) / documentHeight();
            const { samples, markers } = state;
            let nearest = 0;
            for (let i = 1; i < markers.length; i++) {
              if (Math.abs(markers[i] - middle) < Math.abs(markers[nearest] - middle)) nearest = i;
            }
            const adjacent = nearest + (markers[nearest] > middle ? -1 : 1);
            const span = markers[adjacent] - markers[nearest];
            const slope = span ? (samples[adjacent] - samples[nearest]) / span : 0;
            const center = Math.round(samples[nearest] + (middle - markers[nearest]) * slope);
            const visible = Math.ceil(Math.abs(slope) * innerHeight / documentHeight());
            const radius = Math.min(60, Math.max(18, visible));
            start = Math.max(0, Math.min(total - 2 * radius, center - radius));
            end = start + 2 * radius;
          }
          if (state.paintStart != null && Math.abs(state.paintStart - start) < 6 && state.paintEnd >= end - 5) return;
          state.paintStart = start;
          state.paintEnd = end;
          const ranges = [];
          for (let i = start; i < end; i++) {
            for (const range of rangesAt(state, i)) ranges.push(range);
          }
          CSS.highlights.set('arc-replica-find', new Highlight(...ranges));
        }

        function createSession() {
          const sheet = new CSSStyleSheet();
          sheet.replaceSync(
            '::highlight(arc-replica-find) { background-color: #ffea86; color: #211900 }' +
            '::highlight(arc-replica-current) { background-color: #ff9f43; color: #211900; text-decoration: underline }');
          document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
          const positions = new Map();
          const state = { revision: 0, positions, finish };
          let timer, frame;
          function invalidate() {
            state.blocks = null;
            state.key = null;
            if (!state.requestID || timer) return;
            timer = setTimeout(() => {
              timer = null;
              if (state.requestID && !state.blocks)
                window.webkit.messageHandlers.arcFindChanged.postMessage(state.requestID);
            }, 350);
          }
          function scrolled() {
            if (frame || !state.blocks || state.hits?.count <= 120) return;
            frame = requestAnimationFrame(() => {
              frame = null;
              paint(state);
            });
          }
          const observer = new MutationObserver(invalidate);
          observer.observe(document.documentElement, {subtree:true, characterData:true, childList:true,
            attributes:true, attributeFilter:['class', 'style', 'hidden', 'open']});
          window.addEventListener('resize', invalidate);
          window.addEventListener('scroll', scrolled, {passive:true});
          function finish(restore = false, clearOnly = false) {
            state.revision++;
            clearTimeout(timer);
            cancelAnimationFrame(frame);
            timer = frame = null;
            state.requestID = state.key = state.active = state.paintStart = null;
            state.hits = state.blocks = state.samples = state.markers = null;
            CSS.highlights.delete('arc-replica-current');
            CSS.highlights.delete('arc-replica-find');
            if (clearOnly) return;
            observer.disconnect();
            window.removeEventListener('resize', invalidate);
            window.removeEventListener('scroll', scrolled);
            if (restore) {
              for (const [element, offset] of positions) {
                if (element === window || element.isConnected) element.scrollTo(offset);
              }
            }
            document.adoptedStyleSheets = document.adoptedStyleSheets.filter(s => s !== sheet);
            window.removeEventListener('pagehide', hide);
            delete globalThis.arcPageFind;
          }
          function hide() { finish(); }
          window.addEventListener('pagehide', hide);
          return state;
        }

        const result = {index:0, total:0, offset:0, snippets:[], markers:[]};
        const state = request.countOnly ? {} : (globalThis.arcPageFind ??= createSession());
        const revision = request.countOnly ? 0 : ++state.revision;
        state.requestID = request.id;
        const key = JSON.stringify([request.text, request.literal]);
        if (state.key !== key) {
          const blocks = state.blocks ??= buildIndex();
          let hits;
          try {
            hits = await matches(blocks);
          } catch (error) {
            result.error = typeof error === 'string' ? error : '正则不可用';
            hits = {count:0};
          }
          if (request.countOnly) return {...result, total:hits.count};
          if (revision !== state.revision) return null;
          if (state.blocks !== blocks) return {...result, error:'页面已更新'};
          CSS.highlights.delete('arc-replica-current');
          CSS.highlights.delete('arc-replica-find');
          state.paintStart = null;
          state.key = result.error ? null : key;
          state.hits = hits;
          state.samples = [];
          state.markers = [];
          const height = documentHeight();
          const samples = Math.min(hits.count, 200);
          for (let n = 0; n < samples; n++) {
            const i = Math.round(n * (hits.count - 1) / Math.max(samples - 1, 1));
            state.samples.push(i);
            state.markers.push((rangesAt(state, i)[0].getBoundingClientRect().top + scrollY) / height);
          }
        }

        result.total = state.hits.count;
        if (!result.total) {
          state.active = null;
          return result;
        }
        const requested = ((request.position - 1) % result.total + result.total) % result.total;
        const position = request.refresh ? anchoredPosition(state, Math.min(request.position - 1, result.total - 1)) : requested;
        result.index = position + 1;
        result.markers = state.markers;
        const ranges = rangesAt(state, position);
        const range = state.active = ranges[0];
        const active = new Highlight(...ranges);
        active.priority = 1;
        CSS.highlights.set('arc-replica-current', active);
        if (request.preview < 0 && !request.refresh) {
          const rect = range.getBoundingClientRect();
          if (!state.positions.has(window)) {
            state.positions.set(window, {left:scrollX, top:scrollY, behavior:'instant'});
          }
          for (let el = range.startContainer.parentElement; el && el !== document.scrollingElement; el = el.parentElement) {
            if (!state.positions.has(el) && (el.scrollHeight > el.clientHeight || el.scrollWidth > el.clientWidth)) {
              state.positions.set(el, {left:el.scrollLeft, top:el.scrollTop, behavior:'instant'});
            }
          }
          // Scroll the match itself, including a line within a long paragraph or a nested scroller.
          if (rect.top < 0 || rect.bottom > innerHeight || rect.left < 0 || rect.right > innerWidth) {
            range.startContainer.parentElement.scrollIntoView({block:'center',inline:'nearest',behavior:'instant'});
          }
          for (let el = range.startContainer.parentElement; el && el !== document.scrollingElement; el = el.parentElement) {
            if (!state.positions.has(el)) continue;
            const bounds = el.getBoundingClientRect(), r = range.getBoundingClientRect();
            if (r.top < bounds.top || r.bottom > bounds.bottom || r.left < bounds.left || r.right > bounds.right)
              el.scrollBy({top:r.top-bounds.top-el.clientHeight/2, left:r.left-bounds.left-el.clientWidth/2, behavior:'instant'});
          }
          const r = range.getBoundingClientRect();
          if (r.top < 0 || r.bottom > innerHeight || r.left < 0 || r.right > innerWidth)
            window.scrollBy({top:r.top-innerHeight/2, left:r.left-innerWidth/2, behavior:'instant'});
        }
        const rect = range.getBoundingClientRect();
        paint(state);
        result.currentMarker = (rect.top + scrollY) / documentHeight();
        result.matchRect = {x:rect.left / Math.max(innerWidth, 1), y:rect.top / Math.max(innerHeight, 1),
          width:rect.width / Math.max(innerWidth, 1), height:rect.height / Math.max(innerHeight, 1)};
        const offset = request.preview >= 0 ? request.preview : Math.floor(position / 50) * 50;
        result.offset = Math.min(offset, Math.floor((result.total - 1) / 50) * 50);
        const rows = Math.min(50, result.total - result.offset);
        result.snippets = Array.from({length:rows}, (_, row) => {
          const [i, start, length] = hitAt(state.hits, result.offset + row);
          const text = state.blocks[i].text;
          const end = start + Math.min(length, 60) + 42;
          return (start > 32 ? '…' : '') + text.slice(Math.max(0, start-32), end).replace(/\s+/g, ' ').trim()
            + (end < text.length ? '…' : '');
        });
        return result;
        """#
}
