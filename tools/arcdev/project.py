"""Stable project paths, application identity and streaming fingerprints."""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'source'
ANALYSIS = ROOT / 'analysis'
ARTIFACTS = ROOT / 'artifacts'
DESIGN_RESOURCES = SOURCE / 'Sources/ArcReplicaDesign/Resources'


def app_identity():
    return json.loads((DESIGN_RESOURCES / 'AppIdentity.json').read_text())


def app_path():
    return SOURCE / '.build' / (app_identity()['displayName'] + '.app')


def executable_path():
    return app_path() / 'Contents/MacOS' / app_identity()['executableName']


def digest(file):
    checksum = hashlib.sha256()
    with Path(file).open('rb') as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            checksum.update(block)
    return checksum.hexdigest()


if __name__ == '__main__':
    import argparse
    import subprocess
    parser = argparse.ArgumentParser(description='Locate or open the app built from shared identity metadata.')
    parser.add_argument('--open', action='store_true')
    arguments = parser.parse_args()
    if arguments.open:
        subprocess.run(['open', str(app_path())], check=True)
    else:
        print(app_path())
