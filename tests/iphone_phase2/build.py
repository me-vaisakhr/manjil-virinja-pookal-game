"""Build a separate test page from the verified Phase 1 scripts and released assets."""
import argparse
import base64
import gzip
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import struct
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
FIRST = HERE.parent / "iphone_phase1"
DOCS = HERE.parents[1] / "docs"
OUT = DOCS / "iphone-phase2"
spec = importlib.util.spec_from_file_location("phase1", FIRST / "build.py")
first = importlib.util.module_from_spec(spec)
spec.loader.exec_module(first)


def make_pack(html):
    original, meta = first.make_pack(html)
    if meta['revision'] != 'b0dca7e0b91dd031':
        raise ValueError('Recheck Phase 1 baseline before building')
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
    for src in (HERE / 'overlay').glob('*.gd'):
        assert src.name not in entries
        files[src.name] = src.read_bytes()
    # Start at the normal pack boundary. Write each replacement once, even
    # when both phases edit the same script. No second PCK on the device.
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
    meta.update(baseline=meta['revision'], revision=first.digest(pack), directory=toc,
                size=len(pack), tail=base64.b64encode(tail).decode())
    return pack, meta


def page(html, meta):
    result = first.build_page(html, meta)
    for name in ('intro.html', 'lab.css', 'lab.js'):
        replacement = (HERE/name).read_text()
        if name == 'lab.js':
            replacement = (HERE/'metrics.js').read_text()+'\n'+replacement
        result = first.replace(result, (FIRST/name).read_text(), replacement)
    result = result.replace("new URL('index.js',location.href)", "new URL('index.js',document.baseURI)")
    return result.replace('kadavu.lab.', 'kadavu.phase2.').replace('Kadavu · iPhone field test','Kadavu · iPhone test 02')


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
        assert (HERE/'patches/scenery.diff').exists()
        OUT.mkdir(exist_ok=True)
        (OUT/'index.html').write_text(page(html, meta))
    print('Phase 2', meta['revision'], 'baseline', meta['baseline'], 'tail', len(meta['tail']))
