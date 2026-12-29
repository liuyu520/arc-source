#!/usr/bin/env python3
"""Synthetic consistency and privacy checks for the independent profile copier."""
import json
import os
from pathlib import Path
import sqlite3
import stat
import tempfile
from clone_arc_profile import clone,fingerprint_files,ROOT

checks=[]
def check(name,result):checks.append(dict(name=name,passed=bool(result)))
with tempfile.TemporaryDirectory(prefix='arc-profile-copy-check-') as directory:
    root=Path(directory);source=root/'source';target=root/'copy/User Data'
    (source/'Default').mkdir(parents=True)
    (source/'Local State').write_text('{}');(source/'Default/Preferences').write_text('{"fixture":"original"}')
    with sqlite3.connect(source/'Default/Cookies') as connection:
        connection.execute('create table fixture (value blob)');connection.execute('insert into fixture values (?)',(b'fixture-encrypted-bytes',))
    (source/'SingletonLock').symlink_to('fixture-host-123456')
    before=fingerprint_files(source)
    result=clone(source,target,check_running=False)
    check('Independent profile critical bytes verified',result['critical_files_byte_identical'])
    check('Profile source remains unchanged',fingerprint_files(source) == before)
    check('Copied databases pass integrity check',result['sqlite_integrity_checked'] == 1)
    check('Source process lock is not inherited',not (target/'SingletonLock').exists() and not (target/'SingletonLock').is_symlink())
    check('Copied profile files are private',stat.S_IMODE((target/'Default/Cookies').stat().st_mode) == 0o600)
    check('Profile provenance is private',stat.S_IMODE((target.parent/'ProfileImport.json').stat().st_mode) == 0o600)
    (target/'Default/Preferences').write_text('{"fixture":"independent edit"}')
    (source/'Default/Preferences').write_text('{"fixture":"source changed later"}')
    reused=clone(source,target,check_running=False)
    check('Repeated clone reuses the existing independent copy',reused['reused_existing_copy'])
    check('Later source changes do not overwrite independent edits','independent edit' in (target/'Default/Preferences').read_text())
    check('Source divergence is reported without merging',reused['source_changed_after_import'])
    refreshed=clone(source,target,refresh=True,check_running=False)
    check('Explicit refresh preserves a backup',len(list(target.parent.glob('User Data.before-import-*'))) == 1)
    check('Explicit refresh installs latest source bytes',fingerprint_files(target) == fingerprint_files(source))
    rejected=False
    try:clone(source,source/'nested',check_running=False)
    except ValueError:rejected=True
    check('Overlapping profile destinations rejected',rejected)
    rejected=False
    try:clone(source,ROOT/'analysis/private-data-must-not-land-here',check_running=False)
    except ValueError:rejected=True
    check('Personal profiles cannot be copied into delivery sources',rejected)
failed=sum(not item['passed'] for item in checks)
print(json.dumps(dict(checks=checks,passed=len(checks)-failed,failed=failed),indent=2))
if failed:raise SystemExit(1)
