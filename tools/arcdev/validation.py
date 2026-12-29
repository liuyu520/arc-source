"""Launch app checks with temporary state and bind their reports to the tested executable."""
import json
import os
from pathlib import Path
import plistlib
import shutil
import signal
import subprocess
import tempfile
import time

from .project import ANALYSIS, app_identity, digest, executable_path


UI_REPORTS = Path(os.environ.get('ARC_REPLICA_UI_REPORT_DIR', ANALYSIS))


def begin_report(name, directory=UI_REPORTS):
    directory.mkdir(parents=True, exist_ok=True)
    output = directory / (name + '.json')
    output.unlink(missing_ok=True)
    output.with_name(output.stem + '.probe.json').unlink(missing_ok=True)
    if 'ARC_REPLICA_UI_REPORT_DIR' in os.environ:
        (directory / (name + '.started')).touch()
    return output


def bundle_executable(app):
    app = Path(app).resolve()
    identity = app_identity()
    try:
        info = plistlib.loads((app / 'Contents' / 'Info.plist').read_bytes())
    except (OSError, ValueError, plistlib.InvalidFileException) as error:
        raise ValueError(f'Unable to read application identity at {app}') from error
    if (app.suffix != '.app' or not isinstance(info, dict)
            or info.get('CFBundleIdentifier') != identity['bundleIdentifier']
            or info.get('CFBundleExecutable') != identity['executableName']):
        raise ValueError(f'Expected an Arc Replica app bundle at {app}')
    return app / 'Contents' / 'MacOS' / identity['executableName']


def stop_foreground_check(executable, flag, report):
    # open -W waits for the app but is not its parent. The unique report argument identifies our instance.
    prefix = f'{executable} {flag} {report}'
    processes = subprocess.check_output(['/bin/ps', '-ww', '-axo', 'uid=,pid=,command='], text=True)
    for line in processes.splitlines():
        parts = line.split(maxsplit=2)
        if len(parts) != 3:
            continue
        uid, pid, command = parts
        if int(uid) == os.getuid() and (command == prefix or command.startswith(prefix + ' ')):
            try:
                os.kill(int(pid), signal.SIGTERM)
            except ProcessLookupError:
                pass


def run_app_check(flag, report_name, *, arguments=(), disable_network=False, timeout=60, executable=None,
                  extra_environment=None, foreground=False, state_file=None, report_directory=UI_REPORTS,
                  finalize_report=None):
    executable = (Path(executable) if executable is not None else executable_path()).resolve()
    if not executable.is_file():
        raise SystemExit('Build first: python3 source/scripts/build_app.py')
    app = executable.parents[2] if foreground else None
    if app is not None and bundle_executable(app) != executable:
        raise ValueError(f'Expected the executable to belong to {app}')
    output = begin_report(report_name, report_directory)
    log_file = report_directory / (report_name + '.log')
    fingerprint = digest(executable)
    with tempfile.TemporaryDirectory(prefix='arc-replica-check-') as temporary:
        run_output = Path(temporary) / 'report.json'
        overrides = dict(extra_environment or {})
        overrides['ARC_REPLICA_STATE'] = str(state_file if state_file is not None else Path(temporary) / 'session.json')
        if disable_network:
            overrides['ARC_REPLICA_DISABLE_NETWORK'] = '1'
        app_arguments = [flag, str(run_output), *map(str, arguments)]
        with log_file.open('w') as log:
            if '--workspace-stage' in arguments and 'latency' in arguments:
                overrides['ARC_REPLICA_LAUNCH_TIME'] = str(time.time())
            command = [str(executable), *app_arguments]
            if app is not None:
                command = ['/usr/bin/open', '-n', '-W', '--stderr', str(log_file)]
                for key, value in overrides.items():
                    command.extend(('--env', f'{key}={value}'))
                command.extend((str(app), '--args', *app_arguments))
            timed_out = None
            try:
                subprocess.run(command, env=dict(os.environ, **overrides), stdout=log, stderr=subprocess.STDOUT,
                    timeout=timeout, check=True)
            except subprocess.CalledProcessError as error:
                raise SystemExit(f'App check failed: {error}; see {log_file}') from error
            except subprocess.TimeoutExpired as error:
                if app is not None:
                    stop_foreground_check(executable, flag, run_output)
                if not run_output.is_file():
                    raise SystemExit(f'App check failed: {error}; see {log_file}') from error
                timed_out = error
        if not run_output.is_file():
            raise SystemExit(f'App check produced no report; see {log_file}')
        report = json.loads(run_output.read_text())
        for check in report.get('checks', []):
            for index, filename in enumerate(check.get('artifacts', [])):
                if not filename or Path(filename).name != filename:
                    raise ValueError(f'Invalid check artifact name: {filename!r}')
                destination = report_directory / f'{report_name}.{filename}'
                shutil.copyfile(run_output.parent / filename, destination)
                check['artifacts'][index] = destination.name
        if timed_out is not None:
            checks = list(report.get('checks') or [])
            checks.append({
                'name': 'The app check finished before the process was stopped',
                'passed': False,
            })
            report['checks'] = checks
            report['passed'] = sum(1 for item in checks if item.get('passed') is True)
            report['failed'] = len(checks) - report['passed']
    if digest(executable) != fingerprint:
        raise SystemExit('Executable changed during validation; rerun against the final app')
    if report.get('executable_path') and Path(report['executable_path']).resolve() != executable:
        raise SystemExit('The running app reported a different executable path')
    report['executable_path'] = str(executable)
    report['executable_sha256'] = fingerprint
    if finalize_report is not None:
        finalize_report(report)
    output.write_text(json.dumps(report, indent=2, sort_keys=True, ensure_ascii=False))
    probe_output = output.with_name(output.stem + '.probe.json')
    if report.get('probe') is None:
        probe_output.unlink(missing_ok=True)
    else:
        probe_output.write_text(json.dumps(report['probe'], indent=2, sort_keys=True) + '\n')
    return report
