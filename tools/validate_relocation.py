#!/usr/bin/env python3
"""Exercise a copied app so SwiftPM resource lookup cannot rely on its original bundle location."""
import json
from pathlib import Path
import shutil
import tempfile
import threading

from arcdev.project import app_identity, app_path
from arcdev.validation import run_app_check
from validate import FixtureServer


def main():
    server = FixtureServer()
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        with tempfile.TemporaryDirectory(prefix='arc-relocated-app-') as temporary:
            destination = Path(temporary) / app_path().name
            shutil.copytree(app_path(), destination)
            executable = destination / 'Contents/MacOS' / app_identity()['executableName']
            report = run_app_check('--integration-test', 'relocated-app-checks', executable=executable,
                arguments=['--fixture', f'http://127.0.0.1:{server.server_port}'], timeout=160)
    finally:
        server.shutdown()
    print(json.dumps(report, indent=2))
    if report['failed']:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
