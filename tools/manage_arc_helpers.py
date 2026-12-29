#!/usr/bin/env python3
"""Install the command-bar helper and manage opt-in user login agents.

Examples:
    python3 tools/manage_arc_helpers.py install-helper --replace
    python3 tools/manage_arc_helpers.py enable
    python3 tools/manage_arc_helpers.py status
    python3 tools/manage_arc_helpers.py disable --only helper

No default URL handlers or TCC records are changed. Clean exits are respected;
crashes are restarted by launchd. Login starts helpers without opening controls.
"""
import argparse
import datetime
import os
from pathlib import Path
import plistlib
import shutil
import signal
import select
import subprocess
import tempfile

from arc_open_url import SCRIPT

APPS = {
    'helper': ('local.arc-replica.command-bar-helper', 'Arc Command Bar Helper', 'ArcCommandBarHelper'),
    'router': ('local.arc-replica.link-router', 'Arc Link Router', 'ArcLinkRouter'),
}
DOMAIN = f'gui/{os.getuid()}'
AGENTS = Path.home() / 'Library/LaunchAgents'


def run(*args, check=True):
    return subprocess.run(args, check=check, capture_output=True, text=True)


def paths(key):
    label, name, binary = APPS[key]
    app = Path('/Applications') / f'{name}.app'
    return label, app, app / 'Contents/MacOS' / binary, AGENTS / f'{label}.plist'


def loaded(label):
    return run('/bin/launchctl', 'print', f'{DOMAIN}/{label}', check=False).returncode == 0


def unload(label):
    if loaded(label):
        run('/bin/launchctl', 'bootout', f'{DOMAIN}/{label}')


def enable(key):
    label, app, executable, agent = paths(key)
    if not executable.is_file():
        raise SystemExit(f'Install application first: {app}')
    run('/usr/bin/codesign', '--verify', '--strict', str(app))
    config = {
        'Label': label,
        'ProgramArguments': [str(executable)] + (['--background'] if key == 'helper' else []),
        'RunAtLoad': True,
        'KeepAlive': {'SuccessfulExit': False},
        'ThrottleInterval': 10,
        'LimitLoadToSessionType': 'Aqua',
        'ProcessType': 'Interactive',
    }
    AGENTS.mkdir(parents=True, exist_ok=True)
    # Only replace a matching managed definition, never an unrelated login job.
    if agent.exists():
        previous = plistlib.loads(agent.read_bytes())
        if previous.get('Label') != label or previous.get('ProgramArguments', [])[:1] != [str(executable)]:
            raise SystemExit(f'Unrecognized agent; refusing to overwrite: {agent}')
    # Adopt no orphan/LaunchServices instance: otherwise a second AX tap could
    # consume the same Return. Match exact process argv, never a broad pkill.
    unload(label)
    stop_instances(executable)
    agent.write_bytes(plistlib.dumps(config))
    agent.chmod(0o600)
    run('/usr/bin/plutil', '-lint', str(agent))
    run('/bin/launchctl', 'enable', f'{DOMAIN}/{label}')
    run('/bin/launchctl', 'bootstrap', DOMAIN, str(agent))
    print(f'Enabled login start and crash recovery: {label}')


def stop_instances(executable):
    listing = run('/bin/ps', '-axo', 'pid=,command=').stdout
    for line in listing.splitlines():
        parts = line.strip().split(None, 1)
        if len(parts) != 2:
            continue
        command = parts[1]
        if command == str(executable) or command == str(executable) + ' --background':
            pid = int(parts[0])
            queue = select.kqueue()
            try:
                queue.control([select.kevent(pid, filter=select.KQ_FILTER_PROC,
                                            flags=select.KQ_EV_ADD | select.KQ_EV_ONESHOT,
                                            fflags=select.KQ_NOTE_EXIT)], 0)
                os.kill(pid, signal.SIGTERM)
                if not queue.control(None, 1, 10):
                    raise SystemExit(f'Process did not stop; refusing to start a duplicate: {pid}')
            except ProcessLookupError:
                pass
            finally:
                queue.close()


def disable(key):
    label, _, executable, agent = paths(key)
    if agent.exists():
        config = plistlib.loads(agent.read_bytes())
        if config.get('Label') != label or config.get('ProgramArguments', [])[:1] != [str(executable)]:
            raise SystemExit(f'Unrecognized agent; refusing to remove: {agent}')
    unload(label)
    if agent.exists():
        agent.unlink()
    print(f'Disabled login start and stopped managed process: {label}')


def install_helper(replace):
    label, destination, executable, _ = paths('helper')
    if destination.exists() and not replace:
        raise SystemExit('Helper exists; use --replace to back it up and update explicitly.')
    was_loaded = loaded(label)
    with tempfile.TemporaryDirectory(prefix='arc-command-bar-helper-') as temporary:
        root = Path(temporary)
        bundle = root / destination.name
        contents = bundle / 'Contents'
        (contents / 'MacOS').mkdir(parents=True)
        resources = contents / 'Resources'
        resources.mkdir()
        (resources / 'open-url.applescript').write_text(SCRIPT)
        info = {
            'CFBundleIdentifier': label,
            'CFBundleName': 'Arc Command Bar Helper',
            'CFBundleDisplayName': 'Arc Command Bar Helper',
            'CFBundleExecutable': executable.name,
            'CFBundlePackageType': 'APPL',
            'CFBundleVersion': '2',
            'CFBundleShortVersionString': '1.1',
            'LSMinimumSystemVersion': '12.0',
            'LSUIElement': True,
            'NSAppleEventsUsageDescription': '仅在 Arc 搜索框完整网址回车时复用已有标签，未命中保留原生行为。',
        }
        (contents / 'Info.plist').write_bytes(plistlib.dumps(info))
        entitlements = root / 'entitlements.plist'
        entitlements.write_bytes(plistlib.dumps({'com.apple.security.automation.apple-events': True}))
        run('/usr/bin/xcrun', 'swiftc', '-O', str(Path(__file__).with_name('arc_command_bar_helper.swift')),
            '-o', str(contents / 'MacOS' / executable.name))
        run('/usr/bin/codesign', '--sign', '-', '--options', 'runtime', '--entitlements', str(entitlements),
            str(bundle))
        run('/usr/bin/codesign', '--verify', '--strict', str(bundle))
        backup = None
        if destination.exists():
            backups = Path.home() / 'Library/Application Support/Arc Command Bar Helper/Backups'
            backups.mkdir(parents=True, exist_ok=True, mode=0o700)
            backup = backups / (datetime.datetime.now().strftime('%Y%m%d-%H%M%S-%f') + '.app')
            shutil.copytree(destination, backup)
        unload(label)
        stop_instances(executable)
        try:
            if destination.exists():
                shutil.rmtree(destination)
            shutil.copytree(bundle, destination)
            run('/usr/bin/codesign', '--verify', '--strict', str(destination))
        except Exception:
            if backup:
                if destination.exists():
                    shutil.rmtree(destination)
                shutil.copytree(backup, destination)
            raise
    run('/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister',
        '-f', str(destination))
    print(f'Installed: {destination}; backup: {backup}')
    print('Final helper identity may need Accessibility/Automation approval again; no TCC data was edited.')
    if was_loaded:
        enable('helper')


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('action', choices=['install-helper', 'enable', 'disable', 'status'])
    parser.add_argument('--only', choices=['all', 'helper', 'router'], default='all')
    parser.add_argument('--replace', action='store_true')
    args = parser.parse_args()
    if args.action == 'install-helper':
        install_helper(args.replace)
        return
    keys = APPS if args.only == 'all' else [args.only]
    for key in keys:
        if args.action == 'enable':
            enable(key)
        elif args.action == 'disable':
            disable(key)
        else:
            label, app, _, agent = paths(key)
            print(f'{label}: installed={app.is_dir()} login={agent.is_file()} loaded={loaded(label)}')
            report = run('/bin/launchctl', 'print', f'{DOMAIN}/{label}', check=False)
            for line in report.stdout.splitlines():
                if any(token in line for token in ('state =', 'pid =', 'runs =', 'last exit code =')):
                    print(line.strip())


if __name__ == '__main__':
    try:
        main()
    except subprocess.CalledProcessError as error:
        raise SystemExit(error.stderr or str(error)) from error
