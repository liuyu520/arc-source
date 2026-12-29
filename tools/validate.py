#!/usr/bin/env python3
"""Exercise the actual macOS executable against an isolated loopback HTTP fixture."""
import argparse
import base64
from datetime import datetime
import http.server
import json
import math
import platform
import statistics
import tempfile
import threading
from html import escape
from pathlib import Path

from arcdev.project import ROOT, digest, executable_path
from arcdev.validation import UI_REPORTS, begin_report, bundle_executable, run_app_check

WEB_FIXTURES = ROOT / 'source' / 'Fixtures' / 'webkit'
PAGE_TEMPLATE = (WEB_FIXTURES / 'page.html').read_text()
# 0.5 s of 8 kHz mono 16-bit PCM silence is enough for WebKit to treat the element as playing.
TONE_WAV = (WEB_FIXTURES / 'tone.wav').read_bytes()
if not TONE_WAV.startswith(b'RIFF'):
    raise SystemExit(f'Fixture tone is not a WAV file: {WEB_FIXTURES / "tone.wav"}')


class Fixture(http.server.BaseHTTPRequestHandler):
    def asset_reload(self):
        # Publish a new module graph at the same cacheable entry URL after its first request.
        relative = self.path.partition('?')[0].removeprefix('/asset-reload/')
        case, _, filename = relative.partition('/')
        immutable = 'public, max-age=31536000, immutable'
        cache, mime, status = immutable, 'application/javascript', 200
        if filename == 'index':
            cache, mime = 'no-store', 'text/html; charset=utf-8'
            body = b'''<!doctype html><button id="retry" onclick="location.reload()">Reload</button>
                <script>sessionStorage.setItem(location.pathname, 1 + Number(sessionStorage.getItem(location.pathname)))</script>
                <script type="module" src="entry.js" onerror="document.title='Module failed'"></script>'''
        elif filename == 'entry.js':
            if self.headers.get('If-None-Match') == '"entry"':
                status, body = 304, b''
            elif case in self.server.served_entries and case != 'missing':
                body = b'import "./current.js";'
            elif case in ('healthy', 'force'):
                body = b'document.title = "Previous version";'
            elif case == 'chunk':
                # No element error event: webpack reports a hung chunk as an unhandled rejection.
                body = (
                    b'document.title = "Module failed";'
                    b'const error = new Error("Loading chunk 7 failed.\\n(timeout: " + location.origin + "/asset-reload/chunk/retired.js)");'
                    b'error.name = "ChunkLoadError";'
                    b'Promise.reject(error);'
                )
            else:
                body = b'import "./retired.js";'
            self.server.served_entries.add(case)
        elif filename == 'current.js':
            body = b'document.title = "Current version";'
        elif filename == 'retired.js':
            status, mime, body = 404, 'application/json', b'{}'
        else:
            return self.send_error(404)
        self.send_response(status)
        self.send_header('Cache-Control', cache)
        if filename == 'entry.js':
            self.send_header('ETag', '"entry"')
        self.send_header('Content-Type', mime)
        if status != 304:
            self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        self.rfile.read(int(self.headers.get('Content-Length', 0)))
        self.send_response(303)
        self.send_header('Location', '/two')
        self.end_headers()

    def do_GET(self):
        if self.path.startswith('/asset-reload/'):
            return self.asset_reload()
        if self.path == '/srcdoc-nonce':
            body = (
                b'<!doctype html><body><script nonce="srcdoc-nonce">'
                b'const frame = document.createElement("iframe");'
                b'frame.srcdoc = "<!doctype html><script nonce=\\"srcdoc-nonce\\">'
                b'parent.document.title=\\"srcdoc-ran\\"<" + "/script>";'
                b'document.body.appendChild(frame);</script></body>'
            )
            self.send_response(200)
            self.send_header('Content-Type', 'text/html; charset=utf-8')
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Content-Security-Policy', "script-src 'nonce-srcdoc-nonce'")
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        if self.path == '/one?focus=held':
            self.server.focus_started.set()
            if not self.server.focus_release.wait(15):
                return self.send_error(504)
        elif self.path in ('/__focus/pending', '/__focus/release'):
            if self.path.endswith('/pending') and not self.server.focus_started.wait(8):
                return self.send_error(504)
            if self.path.endswith('/release'):
                self.server.focus_release.set()
            self.send_response(204)
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
            return
        if self.path in ('/icons/brand.svg', '/favicon.ico', '/icons/missing.png'):
            if self.path == '/icons/missing.png':
                self.send_error(404)
                return
            if self.path == '/icons/brand.svg':
                mime = 'image/svg+xml'
                icon = b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect width="32" height="32" fill="#e31b70"/></svg>'
            else:
                mime = 'image/x-icon'
                # A 32px green ICO containing a PNG, visibly distinct from the declared SVG.
                icon = base64.b64decode(
                    'AAABAAEAICAAAAEAIAB1AAAAFgAAAIlQTkcNChoKAAAADUlIRFIAAAAgAAAAIAgGAAAAc3p69'
                    'AAAAAFzUkdCAK7OHOkAAAAvSURBVHja7c4hAQAACAMwMpCLUDSHGDcT86veuaQSEBAQEBAQ'
                    'EBAQEBAQEBBIBx6vW3Rq9yMErQAAAABJRU5ErkJggg==')
            self.send_response(200)
            self.send_header('Content-Type', mime)
            self.send_header('Content-Length', str(len(icon)))
            self.end_headers()
            self.wfile.write(icon)
            return
        if self.path.startswith('/tone.wav'):
            self.send_response(200)
            self.send_header('Content-Type', 'audio/wav')
            self.send_header('Content-Length', str(len(TONE_WAV)))
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
            self.wfile.write(TONE_WAV)
            return
        second = self.path.startswith('/two')
        icons = '' if second else f'''
        <link rel="apple-touch-icon" href="/favicon.ico">
        <link rel="alternate icon" type="image/svg+xml" href="//localhost:{self.server.server_port}/icons/brand.svg">
        <link rel="icon" sizes="64x64" href="/icons/missing.png">'''
        title = 'Fixture Two' if second else 'Fixture One'
        fixture_id = 'two' if second else 'one'
        user_agent = escape(self.headers.get('User-Agent', ''))
        username = '<label>Username <input id="user" name="user" autocomplete="username" required></label>'
        password = '<label>Password <input id="pass" name="pass" type="password" autocomplete="current-password" required></label>'
        if self.path == '/username':
            login = f'<form>{username}</form>'
        elif second:
            login = f'<form>{password}</form>'
        else:
            login = f'''<form>{username}{password}</form>
            <form><label>New password <input id="new" type="password" autocomplete="new-password"></label></form>'''
        key_probe = '''<script>
            document.addEventListener('keydown', event => {
                if (event.isTrusted) document.documentElement.dataset.lastKey = event.key;
            });
            </script>''' if self.path.startswith('/one?latency=') else ''
        note_probe = ('autofocus oninput="if (event.isTrusted) { this.dataset.typed = this.value; this.dataset.inputAt = Date.now() }"'
                      if self.path.startswith('/one?latency=') and self.path.endswith('&page-input') else '')
        html = (PAGE_TEMPLATE
            .replace('{{TITLE}}', title)
            .replace('{{FIXTURE}}', fixture_id)
            .replace('{{USER_AGENT}}', user_agent)
            .replace('{{ICONS}}', icons)
            .replace('{{KEY_PROBE}}', key_probe)
            .replace('{{LOGIN}}', login)
            .replace('{{NOTE_ATTRS}}', note_probe)
            .encode())
        self.send_response(200); self.send_header('Content-Type','text/html; charset=utf-8')
        self.send_header('Content-Length',str(len(html))); self.send_header('Cache-Control','no-store'); self.end_headers(); self.wfile.write(html)
    def log_message(self, *args): pass


class FixtureServer(http.server.ThreadingHTTPServer):
    def __init__(self, handler=Fixture):
        self.served_entries = set()
        self.focus_started = threading.Event()
        self.focus_release = threading.Event()
        super().__init__(('127.0.0.1', 0), handler)


def measure_latency(arguments, executable, launches=10, foreground=False, tabs_per_space=50):
    page_input = '--page-input' in arguments
    sidebar_tabs = '--sidebar-tabs' in arguments
    name = 'sidebar-tab-input' if sidebar_tabs else ('workspace-page-input' if page_input else 'workspace-latency')
    if '--immediate-input' in arguments:
        name += '-immediate'
    if tabs_per_space != 50:
        name += f'-{2 * tabs_per_space}-tabs'
    arguments = [*arguments, '--tabs-per-space', str(tabs_per_space)]
    output = begin_report(name + ('-foreground' if foreground else ''))
    fingerprint = digest(executable or executable_path())
    samples = []
    with tempfile.TemporaryDirectory(prefix='arc-ui-latency-') as directory:
        root = Path(directory)
        session = root / 'session.json'

        def stage(name, extra=()):
            result = run_app_check('--integration-test', name, arguments=[*arguments, '--workspace-stage', name, *extra],
                                   executable=executable, foreground=foreground, state_file=session, report_directory=root)
            if result['failed'] or result.get('workspace_stage') != name or result['executable_sha256'] != fingerprint:
                raise SystemExit(f'{name} failed: {result.get("checks")}')
            return result

        seed = stage('latency-seed')
        baseline = session.read_bytes()
        sequences = [(), ('--switch-on-launch',)] if page_input and not sidebar_tabs else [()]
        for launch in range(launches):
            for extra in sequences:
                session.write_bytes(baseline)
                for sample in stage('latency', extra)['latency_samples']:
                    samples.append(dict(launch=launch + 1, **sample))
    metrics = {}
    if sidebar_tabs:
        names = ('launch_to_page_input', 'sidebar_tab_to_page_input')
    elif page_input:
        names = ('launch_to_page_input', 'space_to_page_input', 'launch_then_space_to_page_input')
    else:
        names = ('command_to_editor', 'input_to_candidate', 'space_to_interactive_page', 'launch_to_editor')
    for metric in names:
        metrics[metric] = {}
        for mode in (('cold',) if metric.startswith('launch_') else ('cold', 'warm')):
            times = sorted(s['ms'] for s in samples if s['metric'] == metric and s['mode'] == mode)
            if len(times) != launches * (1 if mode == 'cold' else 3) or not all(math.isfinite(t) and t >= 0 for t in times):
                raise SystemExit(f'Missing or invalid timing samples for {metric}/{mode}')
            metrics[metric][mode] = dict(samples=len(times), median_ms=statistics.median(times),
                                         p95_ms=times[math.ceil(len(times) * 0.95) - 1])
    report = dict(measured_at=datetime.now().astimezone().isoformat(timespec='seconds'),
                  executable_sha256=fingerprint, os=seed['os'], architecture=platform.machine(), engine=seed['engine'],
                  launches=launches, measured_processes=launches * len(sequences), tabs=2 * tabs_per_space, seeded_history_entries=1000,
                  launch_method='launch_services' if foreground else 'executable',
                  cold='first interaction of each fresh process', percentile_method='nearest_rank',
                  metrics=metrics, observations=samples)
    action = 'sidebar_tab' if sidebar_tabs else 'space'
    report[action + '_activation'] = 'window_mouse_down_up'
    report[action + '_ready'] = 'trusted_input_and_field_value_in_target_document' if page_input else 'trusted_keydown_in_target_document'
    if sidebar_tabs:
        report['warm_key_delivery'] = 'queued_after_mouse_up' if '--immediate-input' in arguments else 'after_document_focus_check'
    output.write_text(json.dumps(report, indent=2))
    print(json.dumps(metrics, indent=2))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--app', type=Path, help='Validate this Arc Replica .app instead of the build output')
    parser.add_argument('--foreground', action='store_true', help='Launch a separate foreground instance with Launch Services')
    parser.add_argument('--tabs-per-space', type=int, default=50, help='Number of tabs in each of the two latency fixture Spaces')
    parser.add_argument('--immediate-input', action='store_true', help='Queue the first key immediately after clicking a previously opened sidebar tab')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--password-panel', action='store_true', help='Open and dismiss the macOS password chooser on the loopback fixture')
    mode.add_argument('--workspace', action='store_true', help='Exercise everyday browsing controls, then quit and reopen the same temporary session')
    parser.add_argument('--scenario', help='Run one workspace scenario and the steps it depends on')
    mode.add_argument('--ui-latency', action='store_true', help='Measure first-use and warm interactions in the packaged app')
    mode.add_argument('--page-input-latency', action='store_true', help='Measure process launch and Space clicks through typing into the target webpage')
    mode.add_argument('--sidebar-tab-latency', action='store_true', help='Click two visible tabs in one Space and measure through trusted text input')
    args = parser.parse_args()
    if args.tabs_per_space < 2:
        parser.error('--tabs-per-space must be at least 2')
    if args.immediate_input and not args.sidebar_tab_latency:
        parser.error('--immediate-input requires --sidebar-tab-latency')
    if args.scenario and not args.workspace:
        parser.error('--scenario requires --workspace')
    try:
        executable = bundle_executable(args.app) if args.app is not None else None
    except ValueError as error:
        parser.error(str(error))
    with FixtureServer() as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            arguments = ['--fixture', f'http://127.0.0.1:{server.server_port}']
            if args.ui_latency or args.page_input_latency or args.sidebar_tab_latency:
                if args.page_input_latency or args.sidebar_tab_latency:
                    arguments.append('--page-input')
                if args.sidebar_tab_latency:
                    arguments.append('--sidebar-tabs')
                if args.immediate_input:
                    arguments.append('--immediate-input')
                measure_latency(arguments, executable, foreground=args.foreground, tabs_per_space=args.tabs_per_space)
                return
            if args.workspace:
                catalog = json.loads((ROOT / 'source/Fixtures/scenarios/workspace.json').read_text())
                browse_names = [item['name'] for item in catalog['browse']]
                reopen_names = [item['name'] for item in catalog['reopen']]
                if browse_names != ['command-bar', 'reload-and-find', 'second-space', 'address-editor'] or reopen_names != ['reopen']:
                    raise SystemExit('workspace scenario catalog drifted from the runner')
                if args.scenario and args.scenario not in browse_names + reopen_names:
                    parser.error(f'unknown workspace scenario: {args.scenario}')
                prefix = 'installed-workspace' if args.app is not None else 'workspace'
                # A failed first launch skips reopening. Do not leave an older reopen report in its place.
                (UI_REPORTS / f'{prefix}-reopen-checks.json').unlink(missing_ok=True)
                fingerprint = None
                stages = ('browse',) if args.scenario in browse_names else ('browse', 'reopen')
                with tempfile.TemporaryDirectory(prefix='arc-workspace-ui-') as directory:
                    for stage in stages:
                        extra = []
                        # Reopen needs the full browse session, so the dependency stage stays unfiltered.
                        if args.scenario and not (args.scenario in reopen_names and stage == 'browse'):
                            extra = ['--scenario', args.scenario]
                        name = f'{prefix}-{stage}-checks'
                        result = run_app_check('--integration-test', name,
                            arguments=[*arguments, '--workspace-stage', stage, *extra],
                            executable=executable, foreground=args.foreground,
                            state_file=Path(directory) / 'session.json')
                        print(json.dumps(result, indent=2), flush=True)
                        if result.get('workspace_stage') != stage:
                            raise SystemExit('This build did not run the requested workspace stage')
                        if result['failed']:
                            raise SystemExit(1)
                        if fingerprint is not None and result['executable_sha256'] != fingerprint:
                            raise SystemExit('Executable changed between workspace launches')
                        fingerprint = result['executable_sha256']
                return
            if args.password_panel:
                arguments.append('--password-panel')
            report_name = 'installed-app-checks' if args.app is not None else 'integration-checks'
            result = run_app_check('--integration-test', report_name, arguments=arguments, timeout=160,
                executable=executable, foreground=args.foreground)
        finally:
            server.shutdown()
    print(json.dumps(result, indent=2))
    if result['failed']: raise SystemExit(1)


if __name__ == '__main__': main()
