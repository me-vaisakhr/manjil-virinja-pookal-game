"""Split the web export at real Godot resource boundaries, retaining a reversible base."""
from pathlib import Path
from struct import pack, unpack_from
from hashlib import md5, sha256
import gzip
import subprocess
import tempfile


def replace_resources(data, base, entries, replacements):
    # Preserve every other byte (including original export gaps and padding).
    # The base can be reconstructed from the shipped files without a second PCK.
    out = bytearray()
    cursor = 0
    for key in sorted(entries, key=lambda name: unpack_from('<Q', entries[name])[0]):
        entry = entries[key]
        offset, size = unpack_from('<QQ', entry)
        at = base + offset
        if key not in replacements:
            entries[key] = pack('<Q', offset + len(out) - cursor) + entry[8:]
            continue
        assert at >= cursor and not offset % 16 and not any(entry[32:])
        out.extend(data[cursor:at])
        value = replacements[key]
        entries[key] = pack('<QQ16sI', len(out)-base, len(value), md5(value).digest(), 0)
        out.extend(value)
        out.extend(bytes(-len(out) % 16))
        cursor = at + size + (-size % 16)
    out.extend(data[cursor:])
    return out


def split(root, source, data, base, entries):
    docs = root / 'docs'
    manifest = {}
    replacements = {}
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['godot', '--headless', '--log-file', tmp+'/bake.log',
                        '--main-pack', str(Path(source).resolve()), '--script',
                        str(root/'web/bake_proxies.gd'), '--', tmp], cwd=root, check=True)
        for proxy in sorted(Path(tmp).glob('*.res')):
            key = 'fleet/'+proxy.name
            offset, size = unpack_from('<QQ', entries[key])
            full = data[base+offset:base+offset+size]
            assert full[:4] == full[-4:] == b'RSRC'
            payload = gzip.compress(full, compresslevel=6, mtime=0)
            # Use the platform-neutral gzip header on every Python version.
            # A different OS byte alone would invalidate all 13 model URLs.
            if payload[9] != 255:
                payload = payload[:9] + b'\xff' + payload[10:]
            url = 'vehicle-'+proxy.stem+'-'+sha256(payload).hexdigest()[:16]+'.bin'
            (docs/url).write_bytes(payload)
            manifest[proxy.stem] = [url, size]
            replacements[key] = proxy.read_bytes()
    assert len(manifest) == 13, 'Missing vehicle proxies'
    return replace_resources(data, base, entries, replacements), manifest


def restore(docs, data, base, entries, manifest):
    replacements = {}
    for name, (url, size) in manifest.items():
        compressed = (docs/url).read_bytes()
        assert sha256(compressed).hexdigest()[:16] in url, url
        full = gzip.decompress(compressed)
        assert len(full) == size
        replacements['fleet/'+name+'.res'] = full
    return replace_resources(data, base, entries, replacements)
