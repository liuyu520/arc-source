#!/usr/bin/env python3
"""Verify real streamed downloads, source-tab disposal, pause and range resume without save dialogs."""
import json
import secrets
import tempfile
from pathlib import Path
import threading
import time

from arcdev.project import ROOT
from arcdev.validation import UI_REPORTS, run_app_check
from validate import Fixture, FixtureServer

PAYLOAD = bytes(range(256)) * 4096


class DownloadFixture(Fixture):

    def reply(self, body, mime, disposition=None):
        self.send_response(200)
        self.send_header('Content-Type', mime)
        if disposition:
            self.send_header('Content-Disposition', disposition)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if self.path != '/posted-link':
            return super().do_POST()
        body = self.rfile.read(int(self.headers['Content-Length']))
        self.reply(b'item=fixture' if body == b'item=fixture' else b'unexpected body', 'text/plain')

    def do_GET(self):
        if self.path == '/download-links':
            page = (ROOT / 'source/Fixtures/webkit/download-links.html').read_text().replace(
                '{{PORT}}', str(self.server.server_port))
            return self.reply(page.encode(), 'text/html')
        port = self.server.server_port
        origin = f'http://127.0.0.1:{port}/'
        has_login = ('arc_replica_download_profile=' + self.server.token) in self.headers.get('Cookie', '').split('; ')
        if self.path == '/resolve':
            if not has_login or self.headers.get('Referer') != origin:
                return self.send_error(403)
            self.send_response(302)
            self.send_header('Location', f'http://localhost:{port}/artifact?signature=a%2Bb%2Fc&part=1')
            self.end_headers()
            return
        if self.path == '/artifact?signature=a%2Bb%2Fc&part=1':
            if has_login or self.headers.get('Host') != f'localhost:{port}':
                return self.send_error(403)
            return self.reply(b'PK\x05\x06' + bytes(18), 'application/zip', 'attachment; filename="toolkit.zip"')
        if self.path in ('/peek', '/noreferrer'):
            expected = origin if self.path == '/peek' else None
            if has_login or self.headers.get('Referer') != expected:
                return self.send_error(403)
            name = self.path[1:]
            return self.reply(name.encode(), 'text/plain', f'attachment; filename="{name}.txt"')
        if self.path == '/inline.txt':
            return self.reply(b'inline', 'text/plain', 'inline')
        if self.path == '/text-attachment':
            return self.reply(b'attachment', 'text/plain', 'attachment; filename="attached.txt"')
        if self.path == '/new-attachment':
            return self.reply(b'attachment', 'text/plain', 'AtTaChMeNt; filename="child.txt"')
        if not self.path.startswith('/protected-download'):
            return super().do_GET()
        authorized = has_login
        payload = PAYLOAD if authorized else b'wrong-profile'
        offset = 0
        requested = self.headers.get('Range', '')
        if requested.startswith('bytes='):
            offset = int(requested[6:].split('-')[0])
        self.server.requests_observed.append(dict(authorized=authorized, range_offset=offset, payload_bytes=len(payload)))
        self.send_response(206 if offset else 200)
        self.send_header('Content-Type', 'application/octet-stream')
        self.send_header('Content-Disposition', 'attachment; filename="fixture.bin"')
        self.send_header('Accept-Ranges', 'bytes')
        self.send_header('ETag', '"arc-download-fixture-v1"')
        if offset:
            self.send_header('Content-Range', f'bytes {offset}-{len(payload)-1}/{len(payload)}')
        self.send_header('Content-Length', str(len(payload) - offset))
        self.end_headers()
        try:
            for index in range(offset, len(payload), 4096):
                self.wfile.write(payload[index:index + 4096])
                self.wfile.flush()
                time.sleep(0.01)
        except (BrokenPipeError, ConnectionResetError):
            pass


def main():
    for name in ('download-shutdown-checks.json', 'download-reopen-checks.json'):
        (UI_REPORTS / name).unlink(missing_ok=True)
    server = FixtureServer(DownloadFixture)
    server.requests_observed = []
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        arguments = ['--fixture', f'http://127.0.0.1:{server.server_port}']
        server.token = secrets.token_hex(16)
        report = run_app_check('--download-test', 'download-ui-checks', timeout=100, arguments=arguments,
                               extra_environment={'ARC_REPLICA_DOWNLOAD_TOKEN': server.token})
        server.token = secrets.token_hex(16)
        with tempfile.TemporaryDirectory(prefix='arc-download-relaunch-') as tmp:
            session = Path(tmp) / 'session.json'
            shutdown = run_app_check('--download-shutdown-test', 'download-shutdown-checks', timeout=70,
                                     arguments=arguments, state_file=session,
                                     extra_environment={'ARC_REPLICA_DOWNLOAD_TOKEN': server.token})
            if shutdown['failed']:
                raise SystemExit('Download shutdown failed; resume stage skipped')
            offset = len(server.requests_observed)

            def verify_resume(resumed):
                requests = server.requests_observed[offset:]
                files = list(session.parent.glob('arc-download-check-*/fixture.bin'))
                resumed['range_offsets'] = [r['range_offset'] for r in requests]
                resumed['checks'].append(dict(
                    name='Fresh process resumes from a nonzero offset with the original login',
                    passed=bool(requests) and all(r['authorized'] and r['range_offset'] > 0 for r in requests)))
                file_check = dict(name='The file on disk matches every byte of the HTTP fixture', passed=False)
                try:
                    file_check['passed'] = len(files) == 1 and files[0].read_bytes() == PAYLOAD
                except OSError as exc:
                    file_check['error'] = str(exc)
                resumed['checks'].append(file_check)
                resumed['failed'] = sum(not c['passed'] for c in resumed['checks'])
                resumed['passed'] = len(resumed['checks']) - resumed['failed']

            resumed = run_app_check('--download-test', 'download-reopen-checks', timeout=70,
                                    arguments=[*arguments, '--resume-after-quit'], state_file=session,
                                    finalize_report=verify_resume)
            print(json.dumps(resumed, indent=2))
    finally:
        server.shutdown()
    print(json.dumps(report, indent=2))
    print(json.dumps(shutdown, indent=2))
    (UI_REPORTS/'download-fixture-checks.json').write_text(json.dumps(dict(requests=server.requests_observed), indent=2))
    if report['failed'] or resumed['failed']:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
