#!/usr/bin/env python3
"""Retain a Ghidra project and decompile only addressable evidence functions."""
import argparse
import json
import os
from pathlib import Path
import subprocess

from arcdev.project import ROOT
parser = argparse.ArgumentParser()
parser.add_argument('--ghidra', type=Path)
parser.add_argument('--jdk', type=Path)
args = parser.parse_args()
ghidra = args.ghidra or Path(os.environ.get('GHIDRA_HOME', str(ROOT/'.tools/ghidra_12.2_PUBLIC')))
jdk = args.jdk or (Path((ROOT/'.tools/jdk-home.txt').read_text().strip()) if (ROOT/'.tools/jdk-home.txt').exists() else Path(os.environ['JAVA_HOME']))
project = ROOT/'analysis/ghidra'; project.mkdir(exist_ok=True)
environment = dict(os.environ, JAVA_HOME=str(jdk))
command = [str(ghidra/'support/analyzeHeadless'),str(project),'ArcAnalysis','-import',str(ROOT/'analysis/Arc.arm64'),'-overwrite','-noanalysis','-scriptPath',str(ROOT/'tools'),'-postScript','ArcEvidence.java',str(ROOT/'analysis/function-targets.json'),str(ROOT/'analysis/decompiled'),'-max-cpu','2','-log',str(ROOT/'analysis/ghidra-headless.log')]
subprocess.run(command, env=environment, check=True)
result = json.loads((ROOT/'analysis/decompiled/manifest.json').read_text())
if result['failed'] or result['succeeded'] != result['targets']: raise SystemExit(f'Incomplete decompilation: {result}')
print(result)
