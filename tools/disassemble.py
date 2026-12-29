#!/usr/bin/env python3
"""Locate arm64 ADRP+ADD string references and export bounded real disassembly."""
import bisect
import json
import re
import struct
import subprocess
from pathlib import Path
from recon import MachO, ROOT


def main():
    binary = ROOT/'analysis/Arc.arm64'
    macho = MachO(binary)
    section = next(s for s in macho.sections if s['name'] == '__cstring')
    text = next(s for s in macho.sections if s['name'] == '__text')
    terms = re.compile(r'Auto archive threshold;|Auto archived %d|StorableSidebar\.json$|^savedURL$|^itemWidthFactors$|^setAutoArchiveTabsTimeThresholdForProfile|^timeLastActiveAt$|^autoArchiveTimeThresholdsPerProfile$')
    strings = {}
    cursor = section['address']
    for value in macho.raw[section['offset']:section['offset']+section['size']].split(b'\0'):
        decoded = value.decode('utf-8', 'replace')
        if terms.search(decoded): strings[cursor] = decoded
        cursor += len(value)+1
    references = []
    raw = macho.raw
    for offset in range(text['offset'], text['offset']+text['size']-28, 4):
        instruction = struct.unpack_from('<I', raw, offset)[0]
        if instruction & 0x9f000000 != 0x90000000: continue
        pc = text['address']+offset-text['offset']
        reg = instruction & 31
        immediate = ((instruction >> 29) & 3) | (((instruction >> 5) & 0x7ffff) << 2)
        if immediate & (1 << 20): immediate -= 1 << 21
        page = (pc & ~4095) + (immediate << 12)
        if not any(page <= target < page+4096 for target in strings): continue
        for distance in range(1, 7):
            add = struct.unpack_from('<I', raw, offset+distance*4)[0]
            if add & 0xff000000 == 0x91000000 and (add >> 5) & 31 == reg:
                address = page + (((add >> 10) & 4095) << (12 if add & (1 << 22) else 0))
                if address in strings:
                    index = bisect.bisect_right(macho.functions, pc)-1
                    if index < 0 or index+1 >= len(macho.functions): continue
                    start, end = macho.functions[index:index+2]
                    references.append(dict(string=strings[address], string_address=hex(address), adrp=hex(pc), add=hex(pc+distance*4), function_start=hex(start), function_end=hex(end), bytes=end-start))
                break
    out = ROOT/'analysis/disassembly'; out.mkdir(parents=True, exist_ok=True)
    by_function = {}
    for ref in references:
        if ref['bytes'] < 24000: by_function.setdefault(ref['function_start'], []).append(ref)
    # Include behavior, serialization and configuration, without trying to analyze the whole Chromium engine.
    selected = list(by_function.items())
    for address, refs in selected:
        disassembly = subprocess.run(['xcrun','llvm-objdump','--disassemble','--no-show-raw-insn',f'--start-address={address}',f'--stop-address={refs[0]["function_end"]}',str(binary)],text=True,capture_output=True,check=True).stdout
        (out/f'{address}.asm').write_text('// Exact string-reference candidates: '+json.dumps(refs,ensure_ascii=False)+'\n'+disassembly)
    (ROOT/'analysis/string-references.json').write_text(json.dumps(references,ensure_ascii=False,indent=2))
    (ROOT/'analysis/function-targets.json').write_text(json.dumps([dict(address=address,end=refs[0]['function_end'],evidence=refs) for address,refs in selected],indent=2))
    # Establish direct-call function boundaries too, so an unanalyzed adjacent function is
    # not mistaken for a position-independent code fragment by the decompiler.
    context = {}
    for address, refs in selected:
        for pc in range(int(address,16),int(refs[0]['function_end'],16),4):
            offset = macho.offset(pc)
            instruction = struct.unpack_from('<I',raw,offset)[0]
            if instruction & 0x7c000000 != 0x14000000: continue
            immediate = instruction & 0x3ffffff
            if immediate & (1<<25): immediate -= 1<<26
            target = pc+immediate*4
            index = bisect.bisect_left(macho.functions,target)
            if index+1 < len(macho.functions) and macho.functions[index] == target:
                context[hex(target)] = hex(macho.functions[index+1])
    (ROOT/'analysis/function-context.json').write_text(json.dumps([dict(address=address,end=end) for address,end in sorted(context.items())],indent=2))
    print(json.dumps(dict(target_strings=len(strings),references=len(references),exported_functions=len(selected)),indent=2))


if __name__ == '__main__': main()
