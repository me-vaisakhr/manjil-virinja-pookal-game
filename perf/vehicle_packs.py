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


# The original web export embeds a full-size transparent splash with every mip
# level. The menu only draws a 438x292 image. Reuse the same 780x520 title
# already shipped in docs, wrapped in the original Godot 4 GST2 WebP container.
# Retain the *exact* export outside docs/ for --extract-base and future builds.
def menu_logo(root, data, base, entries, restoring=False):
    key, = [k for k in entries if k.startswith('.godot/imported/manjil-virinja-pookal.png-') and k.endswith('.ctex')]
    offset, size = unpack_from('<QQ', entries[key])
    image = bytes(data[base+offset:base+offset+size])
    full = root / 'perf' / 'original-title.ctex.bin'
    if restoring:
        if image[:4] != b'GST2' or unpack_from('<II', image, 8) != (780, 520):
            return data   # A10 and earlier
        original = full.read_bytes()
        assert original[:4] == b'GST2' and len(original) == 2822014
        return replace_resources(data, base, entries, {key:original})
    assert image[:4] == b'GST2' and unpack_from('<III', image,4)==(1,1536,1024)
    assert unpack_from('<I', image,36)[0]==2 and image[56:60]==b'RIFF'
    title = (root / 'docs/title.webp').read_bytes()
    assert title[8:16]==b'WEBPVP8X' and [1+int.from_bytes(title[i:i+3], 'little') for i in (24,27)]==[780,520]
    if not full.exists():
        full.write_bytes(image)
    assert full.read_bytes()==image
    # No mipmaps for the 2D menu. Reuse the original RGBA8 format field.
    header = image[:8] + pack('<IIIi',780,520,0,-1) + bytes(12)
    small = header + pack('<IHHIII',2,780,520,0,5,len(title)) + title
    return replace_resources(data, base, entries, {key:small})
