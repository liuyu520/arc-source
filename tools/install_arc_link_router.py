#!/usr/bin/env python3
"""Install a separate original-Arc URL router; does not change default handlers."""
from pathlib import Path
import plistlib
import shutil
import subprocess
import tempfile

from arc_open_url import SCRIPT


def main():
    tools = Path(__file__).resolve().parent
    destination = Path('/Applications/Arc Link Router.app')
    if destination.exists():
        raise SystemExit('Router already exists; refusing to overwrite a signed application.')
    with tempfile.TemporaryDirectory(prefix='arc-link-router-') as temporary:
        root = Path(temporary)
        bundle = root / destination.name
        contents = bundle / 'Contents'
        executable = contents / 'MacOS' / 'ArcLinkRouter'
        resources = contents / 'Resources'
        executable.parent.mkdir(parents=True)
        resources.mkdir()
        (resources / 'arc_open_url.applescript').write_text(SCRIPT)
        info = {
            'CFBundleIdentifier': 'local.arc-replica.link-router',
            'CFBundleName': 'Arc Link Router',
            'CFBundleDisplayName': 'Arc Link Router',
            'CFBundleExecutable': 'ArcLinkRouter',
            'CFBundlePackageType': 'APPL',
            'CFBundleVersion': '1',
            'CFBundleShortVersionString': '1.0',
            'LSMinimumSystemVersion': '12.0',
            'LSUIElement': True,
            'NSAppleEventsUsageDescription': '查找原版 Arc 的已有标签并切换，仅在没有相同网址时新建标签。',
            'CFBundleURLTypes': [{
                'CFBundleURLName': 'HTTP and HTTPS links via original Arc',
                'CFBundleTypeRole': 'Viewer',
                'CFBundleURLSchemes': ['http', 'https'],
            }],
        }
        (contents / 'Info.plist').write_bytes(plistlib.dumps(info))
        entitlements = root / 'entitlements.plist'
        entitlements.write_bytes(plistlib.dumps({'com.apple.security.automation.apple-events': True}))
        subprocess.run(['/usr/bin/xcrun', 'swiftc', '-O', str(tools / 'arc_link_router.swift'),
                        '-o', str(executable)], check=True)
        subprocess.run(['/usr/bin/codesign', '--force', '--sign', '-', '--options', 'runtime',
                        '--entitlements', str(entitlements), str(bundle)], check=True)
        subprocess.run(['/usr/bin/codesign', '--verify', '--strict', str(bundle)], check=True)
        shutil.copytree(bundle, destination)
    subprocess.run(['/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister',
                    '-f', str(destination)], check=True)
    print(f'Installed and registered: {destination}')
    print('Default browser unchanged. Use Contents/MacOS/ArcLinkRouter --set-default after validating URL delivery.')


if __name__ == '__main__':
    main()
