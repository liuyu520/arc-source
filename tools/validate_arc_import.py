#!/usr/bin/env python3
"""Verify real Arc configuration in a temporary replica session, without loading its URLs."""
import json
from pathlib import Path

from arcdev.project import ANALYSIS, digest
from arcdev.validation import run_app_check
SOURCE = Path.home()/'Library/Application Support/Arc'


def fingerprints():
    return {p.name:digest(p) for p in SOURCE.glob('Storable*.json') if p.name.count('.') == 1 and 'Auth' not in p.name and 'Encryption' not in p.name}


before = fingerprints()
report = run_app_check('--arc-import-test', 'arc-import-ui-checks', disable_network=True)
report['original_configuration_unchanged'] = before == fingerprints()
(ANALYSIS/'arc-import-ui-checks.json').write_text(json.dumps(report,indent=2,sort_keys=True))
print(json.dumps(report,indent=2))
if report['failed'] or not report['original_configuration_unchanged']: raise SystemExit(1)
