#!/usr/bin/env python3
"""Create a private, independent Arc/Chromium profile copy without exporting its contents."""
import argparse
from datetime import datetime,timezone
import json
import os
from pathlib import Path
import shutil
import sqlite3
import stat
import subprocess
import tempfile
from arcdev.project import ROOT,digest
from arcdev.sqlite import quick_check

IPC_NAMES={'SingletonLock','SingletonSocket','SingletonCookie','RunningChromeVersion','DevToolsActivePort'}


def fingerprint_files(directory):
    candidates=['Local State']
    for profile in directory.iterdir():
        if profile.is_dir() and (profile.name == 'Default' or profile.name.startswith('Profile ')):
            candidates += [str(profile.relative_to(directory)/name) for name in ['Preferences','Secure Preferences','Cookies','Network/Cookies','Login Data','History','Web Data']]
    return {name:digest(directory/name) for name in candidates if (directory/name).is_file()}


def clone(source,destination,refresh=False,check_running=True):
    source=source.resolve();destination=destination.resolve()
    if destination.is_relative_to(source) or source.is_relative_to(destination):raise ValueError('Source and independent destination must not overlap')
    if destination.is_relative_to(ROOT.resolve()):raise ValueError('Personal profile data must remain outside the project/delivery directory')
    if not (source/'Local State').is_file() or not (source/'Default/Preferences').is_file():raise ValueError('Source is not an Arc/Chromium User Data directory')
    if check_running and subprocess.run(['pgrep','-x','Arc'],capture_output=True).returncode == 0:raise ValueError('Arc is running; close it before taking a consistent independent copy')
    singleton=source/'SingletonLock'
    if check_running and singleton.is_symlink():
        try:
            pid=int(os.readlink(singleton).rsplit('-',1)[1]);os.kill(pid,0)
        except (ValueError,ProcessLookupError):pass
        else:raise ValueError('The source Chromium profile is still owned by a live process')
    destination.parent.mkdir(parents=True,exist_ok=True,mode=0o700)
    manifest_file=destination.parent/'ProfileImport.json'
    if destination.exists() and not refresh:
        if manifest_file.exists():
            previous=json.loads(manifest_file.read_text())
            return dict(reused_existing_copy=True,independent=True,files=previous['files'],bytes=previous['bytes'],source_changed_after_import=fingerprint_files(source) != previous['source_fingerprints'])
        raise ValueError('Destination exists without this importer provenance; refusing to replace it')
    before=fingerprint_files(source)
    skipped=[];files=0;total=0
    with tempfile.TemporaryDirectory(prefix='.arc-import-',dir=destination.parent) as temp:
        staging=Path(temp)/'User Data';staging.mkdir(mode=0o700)
        for current,directories,names in os.walk(source,followlinks=False):
            relative=Path(current).relative_to(source);target=staging/relative
            target.mkdir(parents=True,exist_ok=True,mode=0o700)
            for name in list(directories)+names:
                item=Path(current)/name
                if relative == Path('.') and name in IPC_NAMES:
                    skipped.append(name)
                    if name in directories:directories.remove(name)
                    continue
                if item.is_symlink():raise ValueError('Unexpected profile symlink; inspect it before copying')
                if name in directories:continue
                if not item.is_file():raise ValueError('Unexpected non-regular profile item')
                copy=target/name;shutil.copyfile(item,copy)
                copy.chmod(0o700 if item.stat().st_mode & 0o111 else 0o600)
                files+=1;total+=copy.stat().st_size
        after=fingerprint_files(source)
        if before != after:raise ValueError('The source changed while copying; no independent profile was installed')
        copied=fingerprint_files(staging)
        if copied != before:raise ValueError('Independent profile verification failed')
        checked=0
        for name in copied:
            database=staging/name
            if database.name not in {'Cookies','Login Data','History','Web Data'}:continue
            if not quick_check(database):raise ValueError('A copied profile database failed integrity validation')
            checked+=1
        if destination.exists():
            backup=destination.with_name(destination.name+'.before-import-'+datetime.now().strftime('%Y%m%d-%H%M%S'))
            destination.rename(backup)
        staging.rename(destination)
    manifest=dict(schema_version=1,imported_at=datetime.now(timezone.utc).isoformat(),source=str(source),destination=str(destination),source_fingerprints=before,files=files,bytes=total,excluded_process_files=skipped,sqlite_integrity_checked=checked,independent=True,key_material_exported=False)
    manifest_file.write_text(json.dumps(manifest,indent=2,sort_keys=True));manifest_file.chmod(0o600)
    return dict(reused_existing_copy=False,independent=True,files=files,bytes=total,sqlite_integrity_checked=checked,source_unchanged=before == fingerprint_files(source),critical_files_byte_identical=True,key_material_exported=False,excluded_process_files=len(skipped))


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--source',type=Path,default=Path.home()/'Library/Application Support/Arc/User Data')
    parser.add_argument('--destination',type=Path,default=Path.home()/'Library/Application Support/ArcReplica/Chromium/User Data')
    parser.add_argument('--refresh',action='store_true',help='Manually replace an existing independent copy, keeping a backup.')
    args=parser.parse_args()
    try:result=clone(args.source,args.destination,args.refresh)
    except (OSError,ValueError,sqlite3.Error) as error:raise SystemExit(f'Profile copy stopped: {error}')
    print(json.dumps(result,indent=2,sort_keys=True))


if __name__ == '__main__':main()
