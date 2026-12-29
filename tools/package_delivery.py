#!/usr/bin/env python3
"""Package only independently written source/app and bounded analysis outputs."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile

from arcdev.project import ROOT, ARTIFACTS, app_identity, app_path, digest

APP = app_path()


def sha(file):
    return digest(file)


def main():
    ARTIFACTS.mkdir(exist_ok=True)
    core = json.loads((ROOT/'analysis/core-checks.json').read_text())
    design = json.loads((ROOT/'analysis/design-checks.json').read_text())
    integration = json.loads((ROOT/'analysis/integration-checks.json').read_text())
    ghidra = json.loads((ROOT/'analysis/decompiled/manifest.json').read_text())
    arc_import = json.loads((ROOT/'analysis/arc-import-validation.json').read_text())
    arc_ui = json.loads((ROOT/'analysis/arc-import-ui-checks.json').read_text())
    follow_ui = json.loads((ROOT/'analysis/arc-follow-ui-checks.json').read_text())
    profile_checks = json.loads((ROOT/'analysis/profile-clone-unit-checks.json').read_text())
    independent_mode = json.loads((ROOT/'analysis/independent-mode-migration-checks.json').read_text())
    assert not core['failed'] and not design['failed'] and not integration['failed'] and not ghidra['failed']
    assert not arc_import['verification']['failed'] and not arc_ui['failed'] and arc_ui['original_configuration_unchanged']
    assert not follow_ui['failed']
    assert not profile_checks['failed']
    assert independent_mode['configuration_mode'] == 'independent' and not independent_mode['automatic_follow_enabled']
    executable_hash = sha(APP/'Contents/MacOS'/app_identity()['executableName'])
    assert integration.get('executable_sha256') == executable_hash, 'Validate the final application before packaging'
    assert arc_ui.get('executable_sha256') == executable_hash, 'Validate native Arc configuration against the final application'
    assert follow_ui.get('executable_sha256') == executable_hash, 'Validate automatic following against the final application'
    subprocess.run(['codesign','--verify','--deep','--strict',str(APP)],check=True)
    appzip = ARTIFACTS/'ArcReplica-macos-arm64.zip'
    if appzip.exists(): appzip.unlink()
    subprocess.run(['ditto','-c','-k','--norsrc','--keepParent',str(APP),str(appzip)],check=True,env=dict(os.environ,COPYFILE_DISABLE='1'))
    with tempfile.TemporaryDirectory(prefix='arc-replica-delivery-') as work:
        subprocess.run(['ditto','-x','-k',str(appzip),work],check=True)
        extracted = Path(work)/APP.name
        subprocess.run(['codesign','--verify','--deep','--strict',str(extracted)],check=True)
        assert sha(extracted/'Contents/MacOS'/app_identity()['executableName']) == executable_hash
    validation = dict(core_passed=core['passed'],core_failed=core['failed'],integration_passed=integration['passed'],integration_failed=integration['failed'],ghidra=ghidra,app_executable_sha256=executable_hash,signature_verified=True,extracted_signature_verified=True,engine='WebKit',replica_architecture='arm64',minimum_macos=app_identity()['minimumSystemVersion'],tested_os=integration['os'],integration_timestamp=integration['timestamp'])
    validation['arc_import'] = arc_import
    validation['arc_import_ui_passed'] = arc_ui['passed']
    validation['arc_source_unchanged'] = arc_ui['original_configuration_unchanged']
    validation['arc_follow_ui_passed'] = follow_ui['passed']
    validation['configuration_mode']='independent'
    validation['design_checks_passed']=design['passed']
    validation['independent_mode_migration']=independent_mode
    validation['profile_clone_checks_passed']=profile_checks['passed']
    for name in ['independent-profile-copy-checks','native-isolated-status','native-independent-status']:
        report=ROOT/('analysis/'+name+'.json')
        if report.exists():validation[name.replace('-','_')]=json.loads(report.read_text())
    migration = ROOT/'analysis/arc-migration-checks.json'
    if migration.exists(): validation['arc_migration'] = json.loads(migration.read_text())
    (ROOT/'analysis/validation.json').write_text(json.dumps(validation,indent=2,sort_keys=True))
    files = []
    for file in ROOT.rglob('*'):
        if not file.is_file() or file.is_symlink(): continue
        relative = file.relative_to(ROOT)
        if any(p in {'.tools','.build','__pycache__','.git','artifacts','ghidra'} for p in relative.parts): continue
        if file.name.startswith('._') or file.name in {'.DS_Store','SHA256SUMS','Arc.arm64','preview.pid','preview.log','final-integration-output.json'}: continue
        if 'session.json' in file.name or file.suffix.lower() in {'.log','.provisionprofile','.mobileprovision','.p12','.pfx'}: continue
        files.append(file)
    sourcezip = ARTIFACTS/'ArcReplica-source-and-analysis.zip'
    with zipfile.ZipFile(sourcezip,'w',zipfile.ZIP_DEFLATED) as archive:
        for file in sorted(files): archive.write(file,Path('arc-replica')/file.relative_to(ROOT))
    checksum_files = sorted(files+[appzip,sourcezip,APP/'Contents/MacOS'/app_identity()['executableName']])
    (ROOT/'SHA256SUMS').write_text(''.join(f'{sha(file)}  {file.relative_to(ROOT)}\n' for file in checksum_files))
    print(json.dumps(validation,indent=2))
    print(appzip);print(sourcezip)


if __name__ == '__main__': main()
