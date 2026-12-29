#!/usr/bin/env python3
"""Install the pinned analysis toolchain entirely inside this project."""
import json
from pathlib import Path
import shutil
import subprocess
import tarfile
import zipfile

from arcdev.project import ROOT, digest


def download(item, destination):
    if destination.exists() and digest(destination) == item['sha256']: return
    pending = destination.with_suffix(destination.suffix+'.partial')
    subprocess.run(['curl','--fail','--location','--connect-timeout','15','--max-time','900',item['url'],'--output',str(pending)],check=True)
    if digest(pending) != item['sha256']: raise SystemExit(f'SHA-256 mismatch: {pending}')
    pending.replace(destination)


def main():
    lock = json.loads((ROOT/'TOOLCHAIN.lock.json').read_text())
    cache = ROOT/'.tools/downloads'; cache.mkdir(parents=True,exist_ok=True)
    ghidra_zip = cache/'ghidra.zip'; java_tar = cache/'jdk.tar.gz'
    ghidra = ROOT/'.tools/ghidra_12.2_PUBLIC'
    download(lock['ghidra'],ghidra_zip); download(lock['jdk'],java_tar)
    if not (ghidra/'support/analyzeHeadless').exists():
        with zipfile.ZipFile(ghidra_zip) as archive:
            for entry in archive.infolist():
                if '..' in Path(entry.filename).parts or Path(entry.filename).is_absolute(): raise SystemExit('Unsafe ZIP path')
            archive.extractall(ROOT/'.tools')
            for entry in archive.infolist():
                permissions = entry.external_attr >> 16
                if permissions & 0o111: (ROOT/'.tools'/entry.filename).chmod(permissions)
    jdk_candidates = list((ROOT/'.tools').glob('jdk-*/Contents/Home/bin/java'))
    if not jdk_candidates:
        with tarfile.open(java_tar) as archive: archive.extractall(ROOT/'.tools',filter='data')
        jdk_candidates = list((ROOT/'.tools').glob('jdk-*/Contents/Home/bin/java'))
    if len(jdk_candidates) != 1: raise SystemExit('Specify one local JDK with tools/run_ghidra.py --jdk')
    (ROOT/'.tools/jdk-home.txt').write_text(str(jdk_candidates[0].parent.parent))
    decompiler = ghidra/'Ghidra/Features/Decompiler'
    native = decompiler/'os/mac_arm_64/decompile'
    if not native.exists():
        cpp = decompiler/'src/decompile/cpp'
        subprocess.run(lock['decompiler_native']['build_command'],cwd=cpp,check=True)
        native.parent.mkdir(parents=True,exist_ok=True); shutil.copyfile(cpp/'ghidra_opt',native); native.chmod(0o755)
    print('Ready:',ghidra)


if __name__ == '__main__': main()
