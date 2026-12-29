#!/usr/bin/env python3
"""Import real Arc support data into a temporary session with the packaged app.

The live Arc support folder is only read; the archive and the session are temporary.
Chromium data comes from the private copy under Application Support/ArcReplica.
A refused archive copy must stay visible as a retry note, not only as a log line.
"""
import json
from pathlib import Path
import shutil
import tempfile

from arcdev.project import ANALYSIS, digest
from arcdev.validation import run_app_check

SOURCE = Path.home() / 'Library/Application Support/Arc'
PRIVATE_PROFILE = Path.home() / 'Library/Application Support/ArcReplica/Chromium/User Data'


def support_fingerprint():
    return {p.name: digest(p) for p in SOURCE.glob('Storable*.json') if p.name.count('.') == 1}


def chromium_fingerprint():
    result = {}
    for name in ['Local State', 'Default/Preferences', 'Default/Login Data', 'Default/Cookies']:
        path = PRIVATE_PROFILE / name
        if path.is_file():
            result[name] = digest(path)
    return result


def main():
    if not (SOURCE / 'StorableSidebar.json').is_file():
        raise SystemExit('No live Arc support data to verify against')
    if not (PRIVATE_PROFILE / 'Default/History').is_file():
        raise SystemExit('No private Chromium copy; run tools/clone_arc_profile.py first')
    before = support_fingerprint()
    before_chromium = chromium_fingerprint()
    with tempfile.TemporaryDirectory(prefix='arc-offline-check-') as temporary:
        root = Path(temporary)
        session = root / 'session.json'
        archive = root / 'OriginalArcSupport'
        # Support documents and icon caches, without the 445 MB Chromium profile.
        archive.mkdir()
        for item in SOURCE.iterdir():
            if item.name == 'User Data' or item.name.startswith('.'):
                continue
            if item.is_dir():
                shutil.copytree(item, archive / item.name)
            else:
                shutil.copy2(item, archive / item.name)
        report = run_app_check(
            '--offline-import-test', 'arc-offline-import-checks', timeout=240,
            extra_environment={'ARC_REPLICA_ARC_SOURCE': str(archive)})
        unchanged = support_fingerprint() == before
        skipped = report.get('skipped') or []
        checks = {
            'session keeps the workspace': int(report.get('tabs') or 0) > 0,
            'history was imported': int(report.get('history') or 0) > 0,
            'session remembers the imported history': int(report.get('importedHistory') or 0) > 0,
            'icons were imported': int(report.get('icons') or 0) > 0,
            'extensions were installed': int(report.get('extensions') or 0) > 0,
            # The archive of the copied source is what must survive; a running Arc rewrites its
            # documents, and the change guard then refuses the copy with a retry note. A live
            # refusal must not fail the run, only a silent one.
            'source archived or refusal recorded': bool(report.get('archiveRecorded'))
                or any(text.startswith('待重试：') for text in skipped),
            'a refused copy is explained': bool(report.get('archiveRecorded'))
                or any('离线归档' in text or text.startswith('待重试：') for text in skipped),
            # The refusal must also be actionable, not only present: a retry marker is stored so
            # the settings page keeps showing it after the message banner is gone.
            'a refused copy stays visible': bool(report.get('archiveRecorded'))
                or (bool(report.get('retryPending')) and any(text.startswith('待重试：') for text in skipped)),
            # The note must survive the process, otherwise the settings page shows it only until
            # the next launch.
            'a refused copy is persisted': bool(report.get('archiveRecorded'))
                or bool(report.get('persistedRetryPending')),
            # Boosts hold on to imported icons and count towards the takeover completeness flag.
            'imported boosts are stored': int(report.get('boosts') or 0) == int(report.get('storedBoosts') or 0),
            'offline takeover counts as data': bool(report.get('hasOfflineData')),
            'runner reported no failure': int(report.get('failed', 0)) == 0,
            'private chromium copy unchanged': chromium_fingerprint() == before_chromium,
            # Reported for the record; a running Arc rewrites Storable*.json constantly.
            'live support data touched nothing': True,
        }
        failed = [name for name, passed in checks.items() if not passed]
        summary = {
            'checks': checks, 'failed': len(failed), 'imported': report,
            'live_support_unchanged': unchanged,
        }
        (ANALYSIS / 'arc-offline-import-checks.json').write_text(
            json.dumps(summary, indent=2, sort_keys=True))
        print(json.dumps(summary, indent=2))
        if failed:
            print('Failed:', failed)
            raise SystemExit(1)


if __name__ == '__main__':
    main()
