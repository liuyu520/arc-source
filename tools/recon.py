#!/usr/bin/env python3
"""Reproducible, read-only Arc bundle and arm64 Mach-O reconnaissance."""
import argparse
import collections
import json
import plistlib
import re
import struct
import subprocess
import urllib.parse
from pathlib import Path

from arcdev.project import ROOT, digest


class MachO:
    def __init__(self, file):
        raw = file.read_bytes()
        base = 0
        if raw[:4] == b'\xca\xfe\xba\xbe':
            for i in range(struct.unpack_from('>I', raw, 4)[0]):
                cpu, sub, offset, size, align = struct.unpack_from('>IIIII', raw, 8 + 20*i)
                if cpu == 0x100000c:
                    base = offset
                    raw = raw[offset:offset+size]
                    break
            else:
                raise ValueError('No arm64 slice')
        if raw[:4] != b'\xcf\xfa\xed\xfe':
            raise ValueError('Expected little-endian 64-bit Mach-O')
        self.raw, self.base = raw, base
        self.sections, self.dependencies, self.symbols, self.functions = [], [], [], []
        cursor = 32
        symtab = None
        starts = None
        self.uuid = None
        self.image_base = None
        for _ in range(struct.unpack_from('<I', raw, 16)[0]):
            command, size = struct.unpack_from('<II', raw, cursor)
            if command == 0x19:
                seg = raw[cursor+8:cursor+24].split(b'\0')[0].decode()
                vmaddr = struct.unpack_from('<Q', raw, cursor+24)[0]
                if seg == '__TEXT': self.image_base = vmaddr
                nsects = struct.unpack_from('<I', raw, cursor+64)[0]
                for i in range(nsects):
                    pos = cursor + 72 + i*80
                    name = raw[pos:pos+16].split(b'\0')[0].decode()
                    addr, length, offset = struct.unpack_from('<QQI', raw, pos+32)
                    self.sections.append(dict(segment=seg, name=name, address=addr, size=length, offset=offset))
            elif command == 2:
                symtab = struct.unpack_from('<IIII', raw, cursor+8)
            elif command == 0x26:
                starts = struct.unpack_from('<II', raw, cursor+8)
            elif command == 0x1b:
                self.uuid = raw[cursor+8:cursor+24].hex()
            elif command in (0xc, 0x18, 0x80000018, 0x8000001f):
                no = struct.unpack_from('<I', raw, cursor+8)[0]
                self.dependencies.append(raw[cursor+no:cursor+size].split(b'\0')[0].decode())
            cursor += size
        if symtab:
            offset, count, stroff, strsize = symtab
            for i in range(count):
                stridx, kind, section, desc, address = struct.unpack_from('<IBBHQ', raw, offset+i*16)
                if kind & 0xe0 or stridx >= strsize: continue
                end = raw.find(b'\0', stroff+stridx, stroff+strsize)
                name = raw[stroff+stridx:end].decode('utf-8', 'replace')
                self.symbols.append(dict(name=name, address=address, defined=bool(kind & 0xe), section=section))
        if starts:
            offset, size = starts
            current, value, shift = self.image_base, 0, 0
            for byte in raw[offset:offset+size]:
                value |= (byte & 127) << shift
                if byte & 128: shift += 7
                else:
                    if value == 0: break
                    current += value
                    self.functions.append(current)
                    value, shift = 0, 0

    def offset(self, address):
        for s in self.sections:
            if s['address'] <= address < s['address'] + s['size']:
                return s['offset'] + address - s['address']
        return None

    def string(self, address):
        offset = self.offset(address)
        if offset is None: return ''
        end = self.raw.find(b'\0', offset, offset+4096)
        return self.raw[offset:end].decode('utf-8', 'replace') if end != -1 else ''

    def relative(self, address):
        offset = self.offset(address)
        if offset is None: return 0
        delta = struct.unpack_from('<i', self.raw, offset)[0]
        return address + delta if delta else 0

    def context(self, address, depth=0):
        if depth > 8: return '?'
        offset = self.offset(address)
        if offset is None: return ''
        flags = struct.unpack_from('<I', self.raw, offset)[0]
        kind = flags & 31
        if kind not in (0, 16, 17, 18): return ''
        name = self.string(self.relative(address+8))
        parent_ref = address+4
        parent = self.relative(parent_ref)
        if parent & 1:
            indirect = self.offset(parent & ~1)
            parent = struct.unpack_from('<Q', self.raw, indirect)[0] if indirect is not None else 0
        prefix = self.context(parent, depth+1) if parent else ''
        return f'{prefix}.{name}' if prefix else name

    def types(self):
        """Swift ABI nominal and field descriptors, with unsymbolized field types left explicit."""
        output = []
        section = next((s for s in self.sections if s['name'] == '__swift5_types'), None)
        if not section: return output
        for i in range(0, section['size'], 4):
            address = self.relative(section['address']+i)
            offset = self.offset(address)
            if offset is None: continue
            flags = struct.unpack_from('<I', self.raw, offset)[0]
            kind = flags & 31
            if kind not in (16, 17, 18): continue
            name = self.context(address)
            field_address = self.relative(address+16)
            fields = []
            field_offset = self.offset(field_address)
            if field_offset is not None:
                _, record_size, count = struct.unpack_from('<HHI', self.raw, field_offset+8)
                if 12 <= record_size <= 64 and count < 1000:
                    for j in range(count):
                        rec = field_address+16+j*record_size
                        fields.append(dict(name=self.string(self.relative(rec+8)), address=hex(rec)))
            output.append(dict(name=name, kind={16:'class',17:'struct',18:'enum'}[kind], address=hex(address), fields=fields))
        return output


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--app', type=Path, default=Path('/Applications/Arc.app'))
    args = parser.parse_args()
    app = args.app / 'Contents'
    out = ROOT / 'analysis'
    out.mkdir(exist_ok=True, parents=True)
    info = plistlib.loads((app/'Info.plist').read_bytes())
    executable = app/'MacOS'/info['CFBundleExecutable']
    macho = MachO(executable)
    (out/'Arc.arm64').write_bytes(macho.raw)
    modules = collections.Counter()
    defined = [s for s in macho.symbols if s['defined']]
    for sym in defined:
        m = re.match(r'_?\$s(\d+)', sym['name'])
        if m:
            length = int(m[1]); modules[sym['name'][m.end():m.end()+length]] += 1
    terms = re.compile(r'Stored|Storable|Sidebar|Archive|AutoArchive|AirTraffic|SplitView|SplitTab|SpaceModel|Pinned|Peek|LittleArc|BrowserProfile|Boost|CommandBar|WebContent', re.I)
    selected = [s.copy() for s in defined if terms.search(s['name'])]
    demangled = subprocess.run(['xcrun','swift-demangle','--compact'], input='\n'.join(s['name'].lstrip('_') for s in selected), text=True, capture_output=True, check=True).stdout.splitlines()
    for sym, name in zip(selected, demangled): sym['demangled'] = name
    # Keep compact addressable evidence, not the third party executable in delivery archives.
    (out/'symbols.json').write_text(json.dumps(selected, indent=2))
    nominal_types = macho.types()
    (out/'swift-types.json').write_text(json.dumps(nominal_types, indent=2))
    csection = next(s for s in macho.sections if s['name'] == '__cstring')
    strings = [v.decode('utf-8','replace') for v in macho.raw[csection['offset']:csection['offset']+csection['size']].split(b'\0')]
    paths = sorted(set(v for v in strings if 'Frameworks/ARC/Sources/' in v and v.endswith('.swift')))
    (out/'source-paths.json').write_text(json.dumps(paths, indent=2))
    endpoints = set()
    for value in strings:
        if value.startswith(('https://','http://')) and len(value)<600:
            try:
                parsed = urllib.parse.urlsplit(value)
                if parsed.hostname and not parsed.username: endpoints.add((parsed.hostname,parsed.path))
            except ValueError: pass
    (out/'public-endpoint-paths.json').write_text(json.dumps(sorted(endpoints), indent=2))
    resources = []
    for file in sorted((app/'Resources').rglob('*')):
        if file.is_file() and not file.is_symlink():
            resources.append(dict(path=str(file.relative_to(app)), size=file.stat().st_size, sha256=digest(file)))
    core = app/'Frameworks/ArcCore.framework/Versions/A'
    coreinfo = plistlib.loads((core/'Resources/Info.plist').read_bytes())
    record = dict(app=str(args.app), version=info.get('CFBundleShortVersionString'), build=info.get('CFBundleVersion'), identifier=info.get('CFBundleIdentifier'), executable_sha256=digest(executable), arm64_sha256=hashlib.sha256(macho.raw).hexdigest(), arm64_uuid=macho.uuid, core_version=coreinfo.get('CFBundleShortVersionString'), core_sha256=digest(core/'ArcCore'), dependencies=macho.dependencies, modules=modules.most_common(), defined_symbols=len(defined), selected_symbols=len(selected), function_starts=len(macho.functions), sections=macho.sections, resources=resources)
    record['nominal_type_descriptors'] = len(nominal_types)
    record['nominal_modules'] = collections.Counter(x['name'].split('.')[0] for x in nominal_types).most_common()
    record['source_path_count'] = len(paths)
    record['signature'] = subprocess.run(['codesign','-dvv',str(args.app)],capture_output=True,text=True).stderr
    (out/'bundle.json').write_text(json.dumps(record, indent=2))
    # This interface contract is supplied as a readable resource, without account data.
    (out/'Arc.sdef').write_bytes((app/'Resources/Arc.sdef').read_bytes())
    print(json.dumps({k:record[k] for k in ['version','build','core_version','defined_symbols','selected_symbols','function_starts']}, indent=2))
    print('Top modules:', modules.most_common(25))


if __name__ == '__main__': main()
