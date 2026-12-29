#!/usr/bin/env python3
"""Exercise the packaged WebKit browser with ZIP, Chrome CRX and an optional local sample."""
import argparse
from http.cookies import SimpleCookie
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import struct
import subprocess
import tempfile
import threading
import zlib
from zipfile import ZipFile

from arcdev.project import executable_path


class Page(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/cookie':
            cookies = SimpleCookie(self.headers.get('Cookie', ''))
            value = cookies.get('fixture')
            body = value.value if value else 'unset'
        else:
            marker = {'/one': 'A', '/two': 'B', '/three': 'C'}.get(self.path, '?')
            body = f'<!doctype html><title>Extension fixture</title><body data-marker="{marker}"></body>'
        self.send_response(200)
        self.send_header('Content-Type', 'text/plain' if self.path == '/cookie' else 'text/html')
        self.end_headers()
        self.wfile.write(body.encode())

    def log_message(self, *_):
        pass


POPUP = '''
(async () => {
    const [tab] = await chrome.tabs.query({active: true, currentWindow: true});
    const marker = new URL(tab.url).pathname === '/one' ? 'A' : 'B';
    const tabs = await chrome.tabs.query({});
    const isolated = !tabs.some(other => other.url && other.url !== tab.url &&
        new URL(other.url).origin === new URL(tab.url).origin);
    const stored = await chrome.storage.local.get('marker');
    const previousCookie = await chrome.cookies.get({url: tab.url, name: 'fixture'});
    const cookie = await chrome.cookies.set({url: tab.url, name: 'fixture', value: marker, path: '/',
        expirationDate: Date.now() / 1000 + 3600});
    const read = await chrome.cookies.get({url: tab.url, name: 'fixture'});
    const [script] = await chrome.scripting.executeScript({target: {tabId: tab.id},
        func: () => document.body.dataset.marker});
    await chrome.storage.local.set({marker});
    document.body.dataset.result = [read?.value, script?.result, stored.marker ?? 'unset', isolated,
        cookie?.value === marker ? 'verified' : 'mismatch', previousCookie?.value ?? 'unset'].join('|');
    window.checkFixtureNavigation = async () => {
        const target = new URL('/updated', tab.url).href;
        const updated = await chrome.tabs.update(tab.id, {url: target});
        return updated.id === tab.id;
    };
})().catch(error => { document.body.dataset.result = String(error); });
'''


def fixture_icon():
    def chunk(kind, data):
        return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data))

    size = 32
    row = b'\x00' + b'\xf0\x30\x40' * (size // 2) + b'\x20\xa0\xe0' * (size // 2)
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 2, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(row * size)) + chunk(b'IEND', b''))


def make_packages(root, chrome):
    package = root / 'crx-source'
    package.mkdir()
    manifest = {
        'manifest_version': 3, 'name': 'WebExtension ZIP fixture', 'version': '1.0',
        'action': {'default_popup': 'popup.html'},
        'permissions': ['tabs', 'cookies', 'scripting', 'storage'],
        'host_permissions': ['http://127.0.0.1/*'],
    }
    sources = {'manifest.json': json.dumps(manifest),
               'popup.html': '<!doctype html><body><script src="popup.js"></script></body>', 'popup.js': POPUP}
    archive = root / 'fixture.zip'
    zip_manifest = {**manifest, 'action': {**manifest['action'], 'default_icon': {'32': 'icon.png'}}}
    with ZipFile(archive, 'w') as output:
        for filename, contents in sources.items():
            output.writestr(filename, json.dumps(zip_manifest) if filename == 'manifest.json' else contents)
        output.writestr('icon.png', fixture_icon())
    manifest['name'] = 'WebExtension CRX fixture'
    sources['manifest.json'] = json.dumps(manifest)
    for filename, contents in sources.items():
        (package / filename).write_text(contents)
    packed = package.with_suffix('.crx')
    result = subprocess.run([str(chrome), '--headless', '--no-first-run', '--disable-background-networking',
                             f'--user-data-dir={root / "chrome-profile"}', f'--pack-extension={package}'],
                            capture_output=True, text=True, timeout=30)
    if result.returncode or not packed.is_file():
        raise SystemExit(f'Chrome could not pack the CRX fixture: {result.stderr}')
    invalid = root / 'invalid.crx'
    invalid.write_bytes(b'Cr24\x03\x00\x00\x00\xff\xff\xff\xff')
    return archive, packed, invalid


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--chrome', type=Path, default=Path('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'))
    parser.add_argument('--original', type=Path, help='unmodified chrome-switch-user directory; opens popup but does not switch accounts')
    args = parser.parse_args()
    executable = executable_path()
    if not executable.is_file():
        raise SystemExit('Build the packaged app first: make debug')
    if args.original and not (args.original / 'manifest.json').is_file():
        parser.error('--original must be a directory with manifest.json')
    with tempfile.TemporaryDirectory(prefix='arc-extension-check-') as tmp, ThreadingHTTPServer(('127.0.0.1', 0), Page) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        root = Path(tmp)
        archive, packed, invalid = make_packages(root, args.chrome)
        fixture = f'http://127.0.0.1:{server.server_port}'
        environment = dict(os.environ, ARC_REPLICA_STATE=str(root / 'session.json'))
        environment.pop('ARC_REPLICA_DISABLE_NETWORK', None)
        for stage in ('install', 'restore'):
            output = root / f'{stage}.json'
            command = [executable, '--web-extension-test', output, '--fixture', fixture, '--extension-stage', stage,
                       '--extension-zip', archive, '--extension-crx', packed, '--extension-invalid', invalid]
            if args.original:
                command.extend(['--extension-original', args.original.resolve()])
            log = subprocess.run(command, env=environment, capture_output=True, text=True, timeout=65)
            if log.returncode or not output.exists():
                raise SystemExit(f'{stage} produced no report (exit {log.returncode}):\n{log.stderr[-4000:]}')
            report = json.loads(output.read_text())
            print(json.dumps({'stage': stage, **report}, indent=2, ensure_ascii=False), flush=True)
            if report['failed']:
                raise SystemExit(1)
        server.shutdown()


if __name__ == '__main__':
    main()
