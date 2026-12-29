#!/usr/bin/env python3
"""Run the actual workspace UI on ArcCore with disposable profiles and loopback content only."""
import http.server
import json
from pathlib import Path
import tempfile
import threading
import shutil
import subprocess
import hashlib

from arcdev.native_fixture import NativeFixture, install_navigation_fixture
from arcdev.validation import run_app_check
from arcdev.native import keep_private_copy, prepare_framework
from arcdev.project import ANALYSIS, app_path, app_identity, executable_path, digest
from recon import MachO


def code_digest(file):
    image = MachO(file)
    section = next(item for item in image.sections if item['name'] == '__text')
    return hashlib.sha256(image.raw[section['offset']:section['offset'] + section['size']]).hexdigest()


def main():
    server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), NativeFixture)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        with tempfile.TemporaryDirectory(prefix='arc-native-ui-') as temporary:
            source_hash = digest(executable_path())
            source_code = code_digest(executable_path())
            root = Path(temporary) / 'Chromium'
            root.mkdir(mode=0o700)
            host = Path(temporary) / app_path().name
            shutil.copytree(app_path(), host, symlinks=True)
            native_executable = host/'Contents/MacOS'/app_identity()['executableName']
            if digest(native_executable) != source_hash:
                raise SystemExit('Native host copy differs before signing')
            framework = prepare_framework(host)
            kept = keep_private_copy()
            fixture_origin = f'http://127.0.0.1:{server.server_port}'
            install_navigation_fixture(host, fixture_origin)
            subprocess.run(['codesign', '--force', '--sign', '-', str(host)], check=True)
            if code_digest(native_executable) != source_code:
                raise SystemExit('Native host signing changed application code')
            report = run_app_check('--native-ui-test', 'native-ui-checks', timeout=100,
                executable=native_executable,
                extra_environment={'ARC_CORE_FRAMEWORK': str(framework)},
                arguments=['--native-root', root, '--fixture', fixture_origin, '--check-navigation-extension'])
            if digest(executable_path()) != source_hash:
                raise SystemExit('Source executable changed during native verification')
            report['private_framework'] = str(kept)
            report['source_executable_sha256'] = source_hash
            report['native_host_code_sha256'] = source_code
            report['application_code_unchanged_after_signing'] = True
            (ANALYSIS/'native-ui-checks.json').write_text(json.dumps(report, indent=2, sort_keys=True))
    finally:
        server.shutdown()
    print(json.dumps(report, indent=2))
    if report['failed']:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
