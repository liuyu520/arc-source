#!/usr/bin/env python3
"""Run the recovered ArcCore ABI with a disposable Profile and a loopback page."""
import argparse
import contextlib
import hashlib
import http.server
import json
import os
from pathlib import Path
import plistlib
import shutil
import sqlite3
import subprocess
import tempfile
import threading

from arcdev.project import ROOT
from arcdev.sqlite import quick_check
from arcdev.native import EXPECTED_VERSION, prepare_framework
parser=argparse.ArgumentParser()
parser.add_argument('--timeout',type=int,default=600,help='Seconds; 0 waits for the macOS authorization dialog without a deadline.')
parser.add_argument('--report-prefix',default='native-engine',help='Basename for independent diagnostic runs.')
parser.add_argument('--independent-profile',action='store_true',help='Use only the already imported private ArcReplica profile, never the original Arc directory.')
parser.add_argument('--require-clean-shutdown',action='store_true',help='Require the native message loop to return without the probe watchdog exit.')
args=parser.parse_args()
if not args.report_prefix.replace('-','').replace('_','').isalnum():raise SystemExit('Invalid report prefix')
app=ROOT/'.tools/Arc Native Probe.app';binary=app/'Contents/MacOS/ArcNativeProbe'
binary.parent.mkdir(parents=True,exist_ok=True)
framework=prepare_framework(app).parent
version=EXPECTED_VERSION
source=ROOT/'tools/native/engine_probe.m'
if not binary.exists() or binary.stat().st_mtime < source.stat().st_mtime:
    subprocess.run(['clang','-fobjc-arc','-framework','Cocoa',str(source),'-o',str(binary)],check=True)
    # Signing is cheap and keeps the staged bundle self-consistent after a framework swap.
    (app/'Contents/Info.plist').write_bytes(plistlib.dumps(dict(CFBundleIdentifier='local.arcreplica.native-probe',CFBundleName='Arc Native Probe',CFBundleExecutable='ArcNativeProbe',CFBundlePackageType='APPL',NSPrincipalClass='ProbeApplication',NSHighResolutionCapable=True)))
    subprocess.run(['codesign','--force','--sign','-',str(app)],check=True)


from arcdev.native_fixture import NativeFixture as Fixture


server=http.server.ThreadingHTTPServer(('127.0.0.1',0),Fixture)
threading.Thread(target=server.serve_forever,daemon=True).start()
report=ROOT/('analysis/'+args.report_prefix+'-probe.json');report.unlink(missing_ok=True)
status_file=ROOT/('analysis/'+args.report_prefix+'-status.json')
status=dict(framework_api_loaded=True,framework_version=version,initialization='initializing',real_arc_profile_requested=False,independent_profile_requested=args.independent_profile,profile_isolation_verified=False,key_material_exported=False,test_keychain=os.environ.get('ARC_NATIVE_TEST_KEYCHAIN') == '1',executable_sha256=hashlib.sha256(binary.read_bytes()).hexdigest())
status_file.write_text(json.dumps(status,indent=2))
private=Path.home()/'Library/Application Support/ArcReplica/Chromium'
if args.independent_profile and (not (private/'User Data').is_dir() or not (private/'ProfileImport.json').is_file()):raise SystemExit('Prepare the private copy with tools/clone_arc_profile.py first')
if args.independent_profile and status['test_keychain']:raise SystemExit('A real independent copy cannot use the synthetic test keychain')
source_before=None
if args.independent_profile:
    from clone_arc_profile import fingerprint_files
    source_before=fingerprint_files(Path.home()/'Library/Application Support/Arc/User Data')
try:
    profile_scope=contextlib.nullcontext(str(private)) if args.independent_profile else tempfile.TemporaryDirectory(prefix='arc-native-profile-')
    with profile_scope as profile:
        env=dict(os.environ,ARC_CORE_FRAMEWORK=str(framework/'ArcCore'))
        env['ARC_NATIVE_TRY_CLEAN_SHUTDOWN']='1'
        command=[str(binary),profile,f'http://127.0.0.1:{server.server_port}',str(report)]
        log_file=ROOT/('analysis/'+args.report_prefix+'-probe.log')
        if args.independent_profile:
            diagnostics=private.parent/'Diagnostics';diagnostics.mkdir(parents=True,exist_ok=True,mode=0o700)
            diagnostics.chmod(0o700);log_file=diagnostics/(args.report_prefix+'-probe.log')
            status['native_log_in_private_directory']=True
        descriptor=os.open(log_file,os.O_WRONLY|os.O_CREAT|os.O_TRUNC,0o600)
        os.chmod(log_file,0o600)
        with os.fdopen(descriptor,'w') as log:
            process=subprocess.run(command,env=env,stdout=log,stderr=subprocess.STDOUT,timeout=args.timeout or None)
        status['exit_code']=process.returncode
        status['initialization']='fixture_passed' if process.returncode == 0 and report.exists() else 'probe_failed'
        if report.exists():
            status['fixture']=json.loads(report.read_text())
            basename=status['fixture'].get('contextDirectory','Default')
            expected=Path(profile)/'User Data'/basename
            status['profile_isolation_verified']=bool(basename) and expected.resolve().is_relative_to(Path(profile).resolve()) and expected.is_dir()
            status['temporary_profile_file_count']=sum(1 for p in Path(profile).rglob('*') if p.is_file())
            status['fixture_cookie_database_present']=(expected/'Cookies').is_file() or (expected/'Network/Cookies').is_file()
            database=expected/'Network/Cookies' if (expected/'Network/Cookies').is_file() else expected/'Cookies'
            if database.is_file():
                status['cookie_database_integrity_verified']=quick_check(database)
                with sqlite3.connect(database.as_uri()+'?mode=ro',uri=True) as connection:
                    status['fixture_cookie_persisted']=connection.execute("SELECT 1 FROM cookies WHERE name=? LIMIT 1",('arc_replica_native_fixture',)).fetchone() is not None
            orderly=status['fixture'].get('nativeRunLoopReturned') is True or status['fixture'].get('nativeHostTerminationObserved') is True or status['fixture'].get('nativeTerminationAccepted') is True
            status['clean_shutdown_verified']=process.returncode == 0 and orderly and status['fixture'].get('forcedExit') is False and status.get('cookie_database_integrity_verified') is True and status.get('fixture_cookie_persisted') is True
            status['fixture']['preferences_present_after_shutdown']=(expected/'Preferences').is_file()
            if args.independent_profile:status['original_profile_unchanged']=source_before == fingerprint_files(Path.home()/'Library/Application Support/Arc/User Data')
        if args.require_clean_shutdown and status['initialization'] == 'fixture_passed' and not status.get('clean_shutdown_verified'):
            status['initialization']='native_shutdown_not_verified'
except subprocess.TimeoutExpired:
    status['initialization']='probe_timed_out'
    status['timeout_seconds']=args.timeout
finally:
    server.shutdown();status_file.write_text(json.dumps(status,indent=2,sort_keys=True))
print(json.dumps(status,indent=2))
if status['initialization'] != 'fixture_passed':raise SystemExit(1)
