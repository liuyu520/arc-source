"""Regression coverage for collecting UI stages across independent process failures."""
from contextlib import redirect_stdout
from io import StringIO
import json
from pathlib import Path
import plistlib
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import validate_core_ui as core


class CoreUISummaryTests(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        self.analysis = root / 'analysis'
        self.analysis.mkdir()
        self.executable = root / 'Contents/MacOS/Fixture'
        self.executable.parent.mkdir(parents=True)
        self.executable.write_bytes(b'same binary for both runs')
        (root / 'Contents/Info.plist').write_bytes(plistlib.dumps({
            'CFBundleShortVersionString': '1', 'CFBundleVersion': '1'}))

    def run_with(self, command):
        with patch.object(core, 'ANALYSIS', self.analysis), patch.object(core, 'executable_path',
                return_value=self.executable), patch.object(core.subprocess, 'run', side_effect=command), \
                redirect_stdout(StringIO()):
            self.assertFalse(core.run())
        return json.loads((self.analysis / 'core-ui-checks.json').read_text())

    def test_first_failure_skipped_reopen_and_independent_groups(self):
        def report(directory, name, passed):
            check = dict(name='UI action', passed=passed)
            if not passed:
                image = name + '.selection.png'
                check.update(error='lost selection', expected='bold', observed='regular', artifacts=[image])
                (directory / image).write_bytes(b'fixture image')
            path = directory / (name + '.json')
            path.write_text(json.dumps(dict(checks=[check], passed=int(passed), failed=int(not passed),
                                            executable_sha256=core.digest(self.executable))))

        report(self.analysis, 'workspace-reopen-checks', True)

        def command(argv, *, env, **kwargs):
            directory = Path(env['ARC_REPLICA_UI_REPORT_DIR'])
            target = argv[-1]
            if target == 'workspace-ui-checks':
                report(directory, 'workspace-browse-checks', False)
                code = 1
            elif target == 'window-ui-checks':
                (directory / 'runtime-ui-checks.started').touch()
                code = 1
            else:
                for name in core.GROUPS.get(target, ()):
                    report(directory, name, True)
                code = 0
            return subprocess.CompletedProcess(argv, code)

        result = self.run_with(command)
        suites = {s['name']: s for s in result['suites']}
        first = result['first_failure']
        self.assertEqual((first['stage'], first['reason']), ('workspace-browse-checks', 'UI action: lost selection'))
        evidence = first['evidence']
        self.assertEqual((evidence['expected'], evidence['observed']), ('bold', 'regular'))
        self.assertEqual((self.analysis / evidence['artifacts'][0]).read_bytes(), b'fixture image')
        self.assertEqual(suites['workspace-reopen-checks']['status'], 'not_run')
        self.assertNotIn('report', suites['workspace-reopen-checks'])
        self.assertEqual(suites['runtime-ui-checks']['status'], 'failed')
        self.assertEqual(suites['cookie-lifetime-ui-checks']['status'], 'passed')
        self.assertEqual(suites['download-reopen-checks']['status'], 'passed')
        self.assertEqual(result['stage_counts'], dict(passed=5, failed=2, not_run=1))
        current = json.loads((self.analysis / 'cookie-lifetime-ui-checks.json').read_text())
        self.assertEqual(current['run_id'], result['run_id'])

    def test_failed_build_never_counts_old_stages(self):
        result = self.run_with(lambda argv, **kwargs: subprocess.CompletedProcess(argv, 2))
        self.assertEqual(result['first_failure']['stage'], 'build')
        self.assertTrue(all(s['status'] == 'not_run' for s in result['suites']))
        self.assertEqual([c['target'] for c in result['commands']], ['build'])
