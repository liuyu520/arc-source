#!/usr/bin/env python3
"""Build and sign the application with its SwiftPM resources and shared artwork."""
import argparse
from datetime import datetime, timezone
import hashlib
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
from arcdev.native import framework_version, source_framework
from arcdev.project import SOURCE, app_identity, app_path

PASSKEY_ENTITLEMENT = 'com.apple.developer.web-browser.public-key-credential'
APP_ID_ENTITLEMENT = 'com.apple.application-identifier'
TEAM_ENTITLEMENT = 'com.apple.developer.team-identifier'


def passkey_entitlements(profile, bundle_id):
    """Select only the profile claims needed by this macOS browser."""
    if not isinstance(profile, dict):
        raise ValueError('Expected a provisioning profile dictionary.')
    platforms = profile.get('Platform', [])
    if not {'OSX', 'macOS', 'MacOSX'}.intersection(platforms):
        raise ValueError('Expected a macOS provisioning profile.')
    expires = profile.get('ExpirationDate')
    if not isinstance(expires, datetime) or expires.replace(tzinfo=timezone.utc) <= datetime.now(timezone.utc):
        raise ValueError('The provisioning profile has expired or has no expiration date.')
    allowed = profile.get('Entitlements', {})
    if not isinstance(allowed, dict) or allowed.get(PASSKEY_ENTITLEMENT) is not True:
        raise ValueError(f'The provisioning profile must authorize {PASSKEY_ENTITLEMENT}.')
    team = allowed.get(TEAM_ENTITLEMENT)
    if (not isinstance(team, str) or not re.fullmatch(r'[A-Za-z0-9]+', team)
            or team not in profile.get('TeamIdentifier', [])):
        raise ValueError('The provisioning profile has inconsistent team identifiers.')
    # The App ID prefix may differ from the Team ID. Expand a permitted trailing
    # wildcard to this bundle only, never into the application's signed claims.
    pattern = allowed.get(APP_ID_ENTITLEMENT)
    if isinstance(pattern, str):
        for prefix in profile.get('ApplicationIdentifierPrefix', []):
            app_id = f'{prefix}.{bundle_id}'
            if pattern == app_id or (pattern.endswith('*') and app_id.startswith(pattern[:-1])):
                return {APP_ID_ENTITLEMENT: app_id, TEAM_ENTITLEMENT: team, PASSKEY_ENTITLEMENT: True}
    raise ValueError(f'The provisioning profile does not cover bundle identifier {bundle_id}.')


def select_signer(identities, *, profile=None, fingerprint=None):
    # security lists valid identities with a private key. Pass the exact certificate to codesign.
    available = [value.upper() for value in re.findall(
        r'^\s*\d+\)\s+([0-9A-Fa-f]{40})\s', identities, flags=re.MULTILINE)]
    if fingerprint is not None:
        if not re.fullmatch(r'[0-9A-Fa-f]{40}', fingerprint):
            raise ValueError('Expected the 40-digit certificate fingerprint from security find-identity.')
        if fingerprint.upper() not in available:
            raise ValueError('The selected code-signing identity is unavailable in the keychain.')
        available = [fingerprint.upper()]
    if profile is not None:
        allowed = {hashlib.sha1(cert).hexdigest().upper() for cert in profile.get('DeveloperCertificates', [])}
        for value in available:
            if value in allowed:
                return value
        raise ValueError('Select a valid code-signing identity matching the provisioning profile.')
    if fingerprint is None:
        raise ValueError('Select a signing identity or a provisioning profile.')
    return available[0]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--debug', action='store_true')
    parser.add_argument('--provisioning-profile', type=Path,
                        default=os.environ.get('ARC_REPLICA_PROVISIONING_PROFILE') or None,
                        help='Apple macOS profile granting browser passkeys (also ARC_REPLICA_PROVISIONING_PROFILE)')
    parser.add_argument('--signing-identity', metavar='SHA1',
                        default=os.environ.get('ARC_REPLICA_SIGNING_IDENTITY') or None,
                        help='Apple team signing certificate fingerprint (also ARC_REPLICA_SIGNING_IDENTITY)')
    args = parser.parse_args()
    configuration = 'debug' if args.debug else 'release'
    environment = dict(os.environ, COPYFILE_DISABLE='1')

    def run(command):
        subprocess.run(command, cwd=SOURCE, env=environment, check=True)

    identity = app_identity()
    entitlements = SOURCE / 'ArcReplica.entitlements'
    with entitlements.open('rb') as file:
        signing_entitlements = plistlib.load(file)
    # Managed claims come exclusively from the explicitly selected profile.
    restricted = {
        'com.apple.developer.web-browser',
        PASSKEY_ENTITLEMENT, APP_ID_ENTITLEMENT, TEAM_ENTITLEMENT, 'keychain-access-groups',
    }
    if restricted.intersection(signing_entitlements):
        parser.error('Keep managed signing claims out of the base entitlements. Use --provisioning-profile for passkeys.')
    signer = '-'
    profile_data = None
    if args.provisioning_profile is not None or args.signing_identity is not None:
        profile = None
        try:
            if args.provisioning_profile is not None:
                profile_data = args.provisioning_profile.expanduser().read_bytes()
                decoded = subprocess.run(['/usr/bin/security', 'cms', '-D'], input=profile_data,
                                         stdout=subprocess.PIPE, check=True)
                profile = plistlib.loads(decoded.stdout)
                signing_entitlements.update(passkey_entitlements(profile, identity['bundleIdentifier']))
            identities = subprocess.check_output(['/usr/bin/security', 'find-identity', '-v', '-p', 'codesigning'],
                                                 text=True)
            signer = select_signer(identities, profile=profile, fingerprint=args.signing_identity)
        except (OSError, ValueError, plistlib.InvalidFileException, subprocess.CalledProcessError) as error:
            parser.error(f'Cannot sign this macOS browser: {error}')
    for product in [identity['executableName'], 'ArcAssetTool']:
        run(['swift', 'build', '-c', configuration, '-j', '4', '--product', product])
    binpath = Path(subprocess.check_output(
        ['swift', 'build', '-c', configuration, '--show-bin-path'], cwd=SOURCE, text=True).strip())
    app = app_path()
    # Assemble away from the current bundle; an asset or signing failure leaves it intact.
    with tempfile.TemporaryDirectory(prefix='arc-app-', dir=SOURCE / '.build') as temporary:
        staging = Path(temporary) / app.name
        macos = staging / 'Contents/MacOS'
        resources = staging / 'Contents/Resources'
        macos.mkdir(parents=True)
        resources.mkdir(parents=True)
        executable = macos / identity['executableName']
        shutil.copyfile(binpath / identity['executableName'], executable)
        executable.chmod(0o755)
        bundles = list(binpath.glob('ArcReplica_*.bundle'))
        if not bundles:
            raise SystemExit('SwiftPM design resource bundle is missing')
        for bundle in bundles:
            shutil.copytree(bundle, resources / bundle.name)
        # The experimental native host needs the original engine; a copy inside the bundle keeps
        # working once /Applications/Arc.app is gone. Any known source counts, so a machine with
        # only ARC_REPLICA_FRAMEWORK (e.g. from a delivery archive) still produces a full app.
        framework = source_framework()
        if framework is not None:
            shutil.copytree(
                framework, staging / 'Contents/Frameworks/ArcCore.framework', symlinks=True)
            print(f"ArcCore {framework_version(framework)}", file=sys.stderr)
        else:
            print('ArcCore.framework not staged; run make native-framework or set '
                  'ARC_REPLICA_FRAMEWORK', file=sys.stderr)
        assets = SOURCE / '.build/DesignAssets'
        run([str(binpath / 'ArcAssetTool'), str(assets)])
        run(['iconutil', '-c', 'icns', str(assets / 'ArcReplica.iconset'),
             '-o', str(resources / (identity['iconName'] + '.icns'))])
        info = dict(
            CFBundleName=identity['displayName'], CFBundleDisplayName=identity['displayName'],
            CFBundleIdentifier=identity['bundleIdentifier'], CFBundleExecutable=identity['executableName'],
            CFBundlePackageType='APPL', CFBundleShortVersionString=identity['version'],
            CFBundleVersion=identity['build'], CFBundleIconFile=identity['iconName'],
            LSMinimumSystemVersion=identity['minimumSystemVersion'], NSHighResolutionCapable=True,
            NSPrincipalClass='NSApplication', NSAppTransportSecurity=dict(NSAllowsArbitraryLoadsInWebContent=True),
            # macOS 15+ blocks LAN connections (e.g. http://192.168.x.x) for WebKit's
            # networking process until the Local Network permission is granted; without
            # this key the system never shows the prompt and pages fail to connect.
            NSLocalNetworkUsageDescription='允许访问局域网中的网站和服务（如内网系统与开发服务器）。',
            NSHumanReadableCopyright=identity['copyright'],
            # The macOS browser picker matches both web schemes and both document types.
            CFBundleDocumentTypes=[
                dict(CFBundleTypeName=f'{name} document', CFBundleTypeRole='Viewer',
                     LSItemContentTypes=[f'public.{name.lower()}'])
                for name in ('HTML', 'XHTML')
            ],
            CFBundleURLTypes=[dict(CFBundleURLName='Web links', CFBundleURLSchemes=['http', 'https'],
                                   CFBundleTypeRole='Viewer')])
        (staging / 'Contents/Info.plist').write_bytes(plistlib.dumps(info))
        signing_options, requirement = [], []
        if signer != '-':
            signing_options = ['--options', 'runtime']
            team = signing_entitlements.get(TEAM_ENTITLEMENT)
            condition = f'= "{team}"' if team else 'exists'
            requirement = [f'-R=anchor apple generic and certificate leaf[subject.OU] {condition}']
        if profile_data is not None:
            (staging / 'Contents/embedded.provisionprofile').write_bytes(profile_data)
            entitlements = Path(temporary) / 'passkeys.entitlements'
            entitlements.write_bytes(plistlib.dumps(signing_entitlements))
        run(['xattr', '-cr', str(staging)])
        # The copied framework keeps Arc's signature, which a deep verify rejects once the
        # surrounding bundle changed. Re-sign it ad hoc first, then the app.
        if (staging / 'Contents/Frameworks/ArcCore.framework').exists():
            run(['codesign', '--force', '--deep', '--sign', '-',
                 str(staging / 'Contents/Frameworks/ArcCore.framework')])
        run(['codesign', '--force', '--sign', signer, *signing_options,
             '--entitlements', str(entitlements), str(staging)])
        run(['codesign', '--verify', '--deep', '--strict', *requirement, str(staging)])
        signed_claims = subprocess.check_output(['codesign', '--display', '--entitlements', '-', '--xml', str(staging)])
        if plistlib.loads(signed_claims) != signing_entitlements:
            raise SystemExit('Signed entitlements do not match the selected build configuration.')
        previous = Path(temporary) / 'previous.app'
        if app.exists():
            app.rename(previous)
        try:
            staging.rename(app)
        except OSError:
            if previous.exists():
                previous.rename(app)
            raise
    print(app)


if __name__ == '__main__':
    main()
