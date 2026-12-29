#!/usr/bin/env python3
"""Prepare and launch a disposable, sandboxed original-Arc icon experiment.

Never modifies the installed application or imports personal Arc data. No service
registration, browser-default changes, security-policy changes or installation.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import subprocess

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path('/Applications/Arc.app')
EXPECTED_SHA256 = '95b7a2c0860a33f5d26506148b78fefd100d387885d79bd6606ca6218b9b6788'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--launch', action='store_true', help='Launch the isolated GUI experiment.')
    args = parser.parse_args()
    # Use local APFS: external volumes may synthesize unsignable AppleDouble files.
    lab = Path('/private/tmp') / f'arc-space-icon-lab-{os.getuid()}'
    if lab.is_symlink() or (lab.exists() and lab.stat().st_uid != os.getuid()):
        raise SystemExit('Refusing an unowned or symlinked experiment directory.')
    app = lab / 'Arc Icon Lab.app'
    binary = SOURCE / 'Contents/MacOS/Arc'
    if digest(binary) != EXPECTED_SHA256:
        raise SystemExit('Original Arc sample changed; re-establish the ABI contract first.')
    lab.mkdir(mode=0o700, parents=True, exist_ok=True)
    lab.chmod(0o700)
    home = lab / 'home'
    for path in (home / 'Library/Application Support', home / 'Library/Preferences', lab / 'tmp'):
        path.mkdir(mode=0o700, parents=True, exist_ok=True)
    if not app.exists():
        subprocess.run(['/usr/bin/ditto', '--clone', '--norsrc', '--noextattr', '--noacl',
                        '--noqtn', str(SOURCE), str(app)], check=True)
    info_path = app / 'Contents/Info.plist'
    info = plistlib.loads(info_path.read_bytes())
    info.update(CFBundleIdentifier='local.arc.SpaceIconLab', CFBundleName='Arc Icon Lab',
                CFBundleDisplayName='Arc Icon Lab')
    info_path.write_bytes(plistlib.dumps(info))
    library = lab / 'space-icon-probe.dylib'
    subprocess.run(['xcrun', 'clang', '-fobjc-arc', '-dynamiclib', '-framework', 'AppKit',
                    '-o', str(library), str(ROOT / 'tools/native/space_icon_probe.m')], check=True)
    subprocess.run(['/usr/bin/codesign', '--force', '--sign', '-', str(library)], check=True)
    # Finder metadata from the source is forbidden in an ad-hoc signed bundle.
    # Restrict cleanup to this disposable copy, never the installed application.
    subprocess.run(['/usr/bin/xattr', '-cr', str(app)], check=True)
    # Only the disposable top-level app is re-signed; no original team/keychain entitlements.
    subprocess.run(['/usr/bin/codesign', '--force', '--sign', '-', str(app)], check=True)
    # NSHomeDirectory, Chromium's explicit data path and the kernel sandbox are separate guards.
    # A clone must never read/write the real browser state, even if it ignores HOME.
    real_home = Path.home()
    protected = [real_home / 'Library/Application Support/Arc',
                 real_home / 'Library/Preferences/company.thebrowser.Browser.plist',
                 real_home / 'Library/Caches/company.thebrowser.Browser',
                 real_home / 'Library/HTTPStorages/company.thebrowser.Browser',
                 real_home / 'Library/WebKit/company.thebrowser.Browser',
                 real_home / 'Library/Saved Application State/company.thebrowser.Browser.savedState',
                 real_home / 'Library/Keychains',
                 real_home / 'Library/Mobile Documents',
                 real_home / 'Library/CloudStorage',
                 real_home / 'Library/Containers/com.apple.CloudKit.CloudKitDaemon',
                 SOURCE]
    # Deny real-home writes entirely; only the private lab is writable under that home.
    quote = lambda value: json.dumps(str(value))
    profile = ['(version 1)', '(allow default)', '(deny network*)',
               '(allow network-bind (local unix-socket))',
               '(allow network-inbound (local unix-socket))',
               '(allow network-outbound (remote unix-socket))',
               '(deny file-write* (subpath ' + quote(real_home) + '))',
               '(allow file-write* (subpath ' + quote(lab) + '))']
    profile += ['(deny file-read* file-write* (subpath ' + quote(path) + '))' for path in protected]
    profile += ['(deny mach-lookup (global-name "com.apple.securityd"))',
                '(deny mach-lookup (global-name "com.apple.cloudd"))',
                '(deny mach-lookup (global-name "com.apple.accountsd"))',
                '(deny appleevent-send)']
    profile_path = lab / 'isolation.sb'
    profile_path.write_text('\n'.join(profile) + '\n')
    result = {'original_unchanged': digest(binary) == EXPECTED_SHA256,
              'lab': str(lab), 'process_running': False,
              'gui_verified': False, 'custom_image_verified': False}
    if args.launch:
        env = dict(os.environ, HOME=str(home), CFFIXED_USER_HOME=str(home),
                   TMPDIR=str(lab / 'tmp') + '/', ARC_SPACE_ICON_LAB_ROOT=str(lab))
        # Do not inject into sandbox-exec itself (a system arm64e executable).
        env.pop('DYLD_INSERT_LIBRARIES', None)
        command = ['/usr/bin/sandbox-exec', '-f', str(profile_path), '/usr/bin/env',
                   'DYLD_INSERT_LIBRARIES=' + str(library),
                   str(app / 'Contents/MacOS/Arc'), '--user-data-dir=' + str(home / 'chromium'),
                   '--no-first-run', '--disable-background-networking']
        # Do not mistake a previous attempt's receipt for a successful attachment.
        with (lab / 'image-calls.jsonl').open('wb'):
            pass
        with (lab / 'launch.log').open('wb') as output:
            process = subprocess.Popen(command, env=env, stdout=output, stderr=subprocess.STDOUT)
        try:
            exit_code = process.wait(timeout=8)
            result.update(pid=process.pid, exit_code=exit_code)
        except subprocess.TimeoutExpired:
            result.update(process_running=True, pid=process.pid)
        result['probe_attached'] = any(
            json.loads(line).get('api') == 'probe'
            for line in (lab / 'image-calls.jsonl').read_text().splitlines() if line.strip()
        )
        log = (lab / 'launch.log').read_text(errors='replace')
        if 'sandbox initialization failed' in log or 'Failed to initialize sandbox' in log:
            result['blocker'] = 'Chromium child sandbox initialization denied by outer isolation sandbox.'
            if process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
            result.update(process_running=False, exit_code=process.returncode)
        elif not result['process_running']:
            result['blocker'] = 'Arc exited before GUI verification; inspect launch.log.'
    result['original_unchanged'] = digest(binary) == EXPECTED_SHA256
    (lab / 'status.json').write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, indent=2))
    if args.launch and result.get('blocker'):
        raise SystemExit(1)


if __name__ == '__main__':
    main()
