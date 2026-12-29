#!/usr/bin/env python3
"""Exercise real HTTP logins, last-window exits and relaunches of the packaged app."""
import http.server
import json
import os
from pathlib import Path
import secrets
import subprocess
import sys
import tempfile
import threading
import time

from arcdev.project import ROOT, digest, executable_path
from arcdev.validation import begin_report

COOKIE_RESPONSES = json.loads((ROOT / 'source/Fixtures/cookie/responses.json').read_text())


class LoginFixture(http.server.BaseHTTPRequestHandler):
    token = secrets.token_hex(16)

    def do_GET(self):
        path = self.path.split('?')[0]
        fields = []
        if path in ('/slow-retry', '/slow-direct'):
            body = 'restored-tab'
            pending = self.server.pending_quit
            if pending and path == '/slow-' + pending[0]:
                stage, output, release = pending
                Path(str(output) + '.pending').touch()
                if not release.wait(45) or stage == 'direct':
                    return
                fields = [f'auth={self.token}; HttpOnly; SameSite=Lax; Path=/']
                body = 'slow-complete'
        elif path == '/protected':
            cookies = self.headers.get('Cookie', '').split('; ')
            body = ('signed-in' if f'auth={self.token}' in cookies else
                    'account-B' if f'auth=B{self.token}' in cookies else 'signed-out')
        elif path in ('/space-account', '/space-redirect-account'):
            cookies = self.headers.get('Cookie', '').split('; ')
            body = next((c.removeprefix('space_auth=') for c in cookies if c.startswith('space_auth=')), 'none')
            if path == '/space-redirect-account':
                self.server.redirect_accounts.append(body)
        elif path == '/space-redirect':
            self.send_response(302)
            port = self.server.server_port_for_isolation
            self.send_header('Location', f'http://127.0.0.1:{port}/space-redirect-account')
            self.end_headers()
            return
        elif path in COOKIE_RESPONSES:
            spec = COOKIE_RESPONSES[path]
            fields = [item.replace('{{TOKEN}}', self.token) for item in spec.get('cookies', [])]
            body = spec['body'].replace('{{TOKEN}}', self.token)
        else:
            self.send_error(404)
            return
        self.send_response(200)
        for value in fields:
            self.send_header('Set-Cookie', value)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        self.wfile.write(body.encode())

    def log_message(self, *args):
        pass


def run_quit(server, args, environment, stage, output):
    release = threading.Event()
    server.pending_quit = stage, output, release
    choice = Path(str(output) + '.choice')
    checks = []
    try:
        with subprocess.Popen(args, env=environment) as app:
            try:
                deadline = time.monotonic() + 35
                while not choice.exists() and app.poll() is None and time.monotonic() < deadline:
                    time.sleep(0.025)
                if choice.exists():
                    checks.extend(json.loads(choice.read_text()))
                else:
                    checks.append({'name': f'Cookie timeout dialog choice recorded: {stage}', 'passed': False})
                if stage == 'retry':
                    # The process must stay alive with the response held, then quit after renewal.
                    try:
                        app.wait(timeout=0.4)
                        waiting = False
                    except subprocess.TimeoutExpired:
                        waiting = True
                    checks.append({'name': 'Retry keeps the process alive with HTTP pending', 'passed': waiting})
                    release.set()
                try:
                    exited = app.wait(timeout=max(1, deadline - time.monotonic())) == 0
                except subprocess.TimeoutExpired:
                    exited = False
                label = ('Direct quit exits while the server still holds the HTTP response' if stage == 'direct'
                         else 'Retry exits normally after the server releases the HTTP response')
                checks.append({'name': label, 'passed': exited})
            finally:
                if app.poll() is None:
                    app.kill()
                    app.wait()
    finally:
        server.pending_quit = None
        release.set()
    return checks


def main():
    executable = executable_path()
    fingerprint = digest(executable)
    report_file = begin_report('cookie-lifetime-ui-checks')
    with http.server.ThreadingHTTPServer(('127.0.0.1', 0), LoginFixture) as server, \
            http.server.ThreadingHTTPServer(('127.0.0.1', 0), LoginFixture) as shared, \
            tempfile.TemporaryDirectory(prefix='arc-cookie-check-') as tmp:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        threading.Thread(target=shared.serve_forever, daemon=True).start()
        server.redirect_accounts = []
        server.pending_quit = None
        shared.server_port_for_isolation = server.server_port
        fixture = f'http://127.0.0.1:{server.server_port}'
        shared_url = f'http://127.0.0.1:{shared.server_port}'
        root = Path(tmp)
        environment = dict(os.environ, ARC_REPLICA_STATE=str(root / 'session.json'))
        environment.pop('ARC_REPLICA_DISABLE_NETWORK', None)
        checks = []

        def write_report():
            if digest(executable) != fingerprint:
                raise SystemExit('Application changed during verification')
            failed = sum(not item['passed'] for item in checks)
            result = json.dumps({'executable_path': str(executable), 'executable_sha256': fingerprint,
                                 'passed': len(checks) - failed, 'failed': failed, 'checks': checks}, indent=2)
            report_file.write_text(result)
            print(result)

        def collect(output, external=()):
            if output.is_file():
                checks.extend(json.loads(output.read_text())['checks'])
            else:
                checks.append({'name': f'App produced {output.name}', 'passed': False})
            checks.extend(external)
            failures = [item['name'] for item in checks if not item['passed']]
            if failures:
                write_report()
                raise SystemExit('Failed: ' + ', '.join(failures))

        try:
            for stage in ('seed', 'reopen', 'logged-out', 'retry', 'restore-retry', 'direct', 'restore-direct'):
                output = root / f'{stage}.json'
                args = [str(executable), '--cookie-lifetime-test', stage, str(output), '--fixture', fixture]
                external = []
                if stage in ('retry', 'direct'):
                    environment['ARC_REPLICA_STATE'] = str(root / f'{stage}-session.json')
                    external = run_quit(server, args, environment, stage, output)
                else:
                    subprocess.run(args, env=environment, check=True, timeout=40)
                collect(output, external)
                print(stage, json.loads(Path(str(output) + '.metrics').read_text()), file=sys.stderr)
            environment['ARC_REPLICA_STATE'] = str(root / 'space-session.json')
            for phase in ('initial', 'reopen', 'clear'):
                output = root / f'space-{phase}.json'
                subprocess.run([str(executable), '--cookie-lifetime-test', 'space-isolation', str(output),
                                '--fixture', fixture, '--shared-fixture', shared_url, '--phase', phase],
                               env=environment, check=True, timeout=40)
                collect(output)
            redirects_ok = bool(server.redirect_accounts) and all(account == 'b' for account in server.redirect_accounts)
            checks.append({'name': 'Every redirected HTTP request sends only the Space B cookie', 'passed': redirects_ok})
            write_report()
            if not redirects_ok:
                raise SystemExit(f'Unexpected cookies on redirected HTTP requests: {server.redirect_accounts!r}')
        finally:
            server.shutdown()
            shared.shutdown()


if __name__ == '__main__':
    main()
