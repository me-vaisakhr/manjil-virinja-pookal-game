"""Build a separate test page from the verified Phase 3 scripts and released assets."""
import argparse
import base64
import gzip
import hashlib
import importlib.util
from pathlib import Path
import re
import struct
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
THIRD = HERE.parent / "iphone_phase3"
DOCS = HERE.parents[1] / "docs"
OUT = DOCS / "iphone-npc"
spec = importlib.util.spec_from_file_location("phase3", THIRD / "build.py")
third = importlib.util.module_from_spec(spec)
spec.loader.exec_module(third)


def make_pack(html):
    original, meta = third.make_pack(html)
    if meta['revision'] != 'e54666adab4ce222':
        raise ValueError('Recheck Phase 3 baseline before building')
    start, pos = struct.unpack_from('<QQ', original, 24)
    entries = {}
    count = struct.unpack_from('<I', original, pos)[0]
    pos += 4
    for _ in range(count):
        n = struct.unpack_from('<I', original, pos)[0]
        pos += 4
        name = original[pos:pos+n].rstrip(b'\0').decode()
        pos += n
        entries[name] = original[pos:pos+36]
        pos += 36
    assert len(original) == pos
    patches = sorted((HERE / 'patches').glob('*.diff'))
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        touched = set()
        for patch in patches:
            names = re.findall(r'^--- a/([\w]+\.gd)$', patch.read_text(), re.M)
            if not names or touched.intersection(names):
                raise ValueError(f'Unexpected or conflicting patch {patch}')
            touched.update(names)
            for name in names:
                offset, size = struct.unpack_from('<QQ', entries[name])
                (folder/name).write_bytes(original[start+offset:start+offset+size])
            subprocess.run(['patch', '-p1', '--fuzz=0', '--batch', '-i', str(patch)], cwd=tmp, check=True)
        files = {name: (folder/name).read_bytes() for name in touched}
    expected = {'game', 'phase_lab', 'district_life', 'cast', 'tailor', 'school_day', 'school_cast', 'households', 'phase_pupils', 'family_cast', 'crumple', 'atlas'}
    if {Path(name).stem for name in touched} != expected:
        raise ValueError(f'Unexpected iPhone NPC patch set: {touched}')
    files['school_distance.gd'] = (HERE/'school_distance.gd').read_bytes()
    files['lane_walkers.gd'] = (HERE/'lane_walkers.gd').read_bytes()
    # Start at the normal pack boundary. Write each replacement once, even
    # when earlier phases edit the same script. No third PCK on the device.
    size = meta['oldSize']
    pack = original[:size]
    for name in sorted(entries.keys() | files.keys()):
        if name not in files:
            offset, length = struct.unpack_from('<QQ', entries[name])
            if start + offset < size:
                continue
            data = original[start+offset:start+offset+length]
        else:
            data = files[name]
        pack += bytes(-len(pack) % 16)
        entries[name] = struct.pack('<QQ16sI', len(pack)-start, len(data), hashlib.md5(data).digest(), 0)
        pack += data
    pack += bytes(-len(pack) % 16)
    toc = len(pack)
    struct.pack_into('<Q', pack, 32, toc)
    pack += struct.pack('<I', len(entries))
    for name, entry in sorted(entries.items()):
        key = name.encode()
        key += bytes(-len(key) % 4)
        pack += struct.pack('<I', len(key)) + key + entry
    tail = bytearray(gzip.compress(pack[size:], compresslevel=6, mtime=0))
    tail[9] = 255
    meta.update(baseline=meta['revision'], revision=third.second.first.digest(pack), directory=toc,
                size=len(pack), tail=base64.b64encode(tail).decode())
    return pack, meta


def page(html, meta):
    result = third.page(html, meta)
    # Count the 7 x 60 RGBA half-float grid independently of the bounded
    # shape table. Reuse the transfer observer, without another GL hook.
    result = third.second.first.replace(result, "'nullTexels','pboBytes','unknown'];",
                                        "'nullTexels','pboBytes','unknown','latticeUploads'];")
    header = 'function textureShape(w,h,d,format,type,source,bytes){'
    result = third.second.first.replace(result, header, header + """
    if(w===7&&h===60&&d===1&&format===0x1908&&(type===0x140b||type===0x8d61)&&source==='client'){
      counters.latticeUploads++;
    }""")
    for name in ('intro.html', 'shaders.js', 'lab.js'):
        result = third.second.first.replace(result, (THIRD/name).read_text(), (HERE/name).read_text())
    return result.replace('kadavu.phase3.', 'kadavu.npc.').replace('Kadavu · iPhone test 03', 'Kadavu · iPhone NPC test')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--pack', type=Path)
    parser.add_argument('--pack-only', action='store_true')
    args = parser.parse_args()
    html = (DOCS/'index.html').read_text()
    pack, meta = make_pack(html)
    if args.pack:
        assert not args.pack.resolve().is_relative_to(DOCS)
        args.pack.write_bytes(pack)
    if not args.pack_only:
        OUT.mkdir(exist_ok=True)
        (OUT/'index.html').write_text(page(html, meta).rstrip() + '\n')
    print('iPhone NPC', meta['revision'], 'baseline', meta['baseline'], 'tail', len(meta['tail']))
