"""Build the opt-in page using only this checkout and Python 3.10+ with patch.
Reuse production assets. Inflate the phase 1 tail into the same PCK allocation.
"""
import argparse, base64, gzip, hashlib, json, re, struct, subprocess, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DOCS = ROOT / "docs"
OUT = DOCS / "iphone-test"
SOURCES = {"game.gd": "shared_game.gd", "school_day.gd": "school_day.gd",
           "households.gd": "households.gd", "road_life.gd": "road_life.gd", "enamel.gd": "enamel.gd"}

def digest(data):
    return hashlib.sha256(data).hexdigest()[:16]

def replace(text, before, after):
    if text.count(before) != 1:
        raise ValueError(f"Review release shell near {before!r}")
    return text.replace(before, after)

def make_pack(html):
    tag = re.search(r"const packURL = 'assets-([0-9a-f]+).bin'", html)[1]
    archive = b''.join((DOCS / f'assets-{tag}-{n}.bin').read_bytes() for n in range(3))
    if digest(archive) != tag:
        raise ValueError("Mismatched production pack")
    pack = bytearray(gzip.decompress(archive))
    old_size = len(pack)
    assert pack[:8] == b'GDPC\x04\0\0\0'
    base, toc = struct.unpack_from('<QQ', pack, 24)
    pos = toc + 4
    entries = {}
    for _ in range(struct.unpack_from('<I', pack, toc)[0]):
        length = struct.unpack_from('<I', pack, pos)[0]
        pos += 4
        name = pack[pos:pos+length].rstrip(b'\0').decode()
        pos += length
        entries[name] = pack[pos:pos+36]
        pos += 36
    assert pos == old_size
    # Patch only fresh copies of the exact source in the deployed PCK.
    with tempfile.TemporaryDirectory() as work:
        path = Path(work)
        for src, dest in SOURCES.items():
            offset, size = struct.unpack_from('<QQ', entries[dest])
            source = pack[base+offset:base+offset+size]
            assert (ROOT / src).read_bytes() == source, f"Source/pack mismatch: {src}"
            (path / src).write_bytes(source)
        subprocess.run(['patch','--batch','--fuzz=0','-p1','-i',str(HERE/'village.diff')], cwd=work, check=True)
        changes = {dest: (path/src).read_bytes() for src,dest in SOURCES.items()}
    for src in sorted((HERE/'overlay').glob('*.gd')):
        assert src.name not in entries
        changes[src.name] = src.read_bytes()
    for name, data in changes.items():
        pack += bytes(-len(pack) % 16)
        entries[name] = struct.pack('<QQ16sI',len(pack)-base,len(data),hashlib.md5(data).digest(),0)
        pack += data
    pack += bytes(-len(pack) % 16)
    directory = len(pack)
    struct.pack_into('<Q', pack, 32, directory)
    pack += struct.pack('<I',len(entries))
    for name,entry in sorted(entries.items()):
        key = name.encode()
        key += bytes(-len(key) % 4)
        pack += struct.pack('<I', len(key)) + key + entry
    payload = bytearray(gzip.compress(pack[old_size:], compresslevel=6, mtime=0))
    payload[9] = 255
    return pack, dict(base=tag, revision=digest(pack), size=len(pack), oldSize=old_size,
                      directory=directory, tail=base64.b64encode(payload).decode())

def build_page(html, spec):
    html = replace(html, '<head>', '<head>\n<base href="../">\n<meta name="robots" content="noindex">')
    html = replace(html, '<title>Manjil Virinja Pookal</title>',
                   '<title>Kadavu · iPhone field test</title>')
    html = replace(html, '<link rel="manifest" href="game.webmanifest">','')
    html = replace(html, '</head>', '<style>\n'+(HERE/'lab.css').read_text()+'</style>\n</head>')
    html=replace(html,'<button id="graphics-copy"','<button id="lab-close" hidden>Resume</button><button id="lab-raw" hidden>Full log</button>\n  <button id="graphics-copy"')
    start = html.index('<section id="entry">')
    end = html.index('<div id="gallery">',start)
    html = html[:start]+(HERE/'intro.html').read_text()+html[end:]
    # Lab-only storage. Use a volatile MEMFS with the usual save path.
    html = replace(html, 'const packSize =', 'config.persistentPaths=[];\nconst packSize =')
    html = replace(html, 'const key = \'kadavu.pendingStart\';', "const key = 'kadavu.lab.pendingStart';")
    html = replace(html,"interrupted = sessionStorage.getItem(key) || '';",
                   "sessionStorage.removeItem(key); // Manual fresh lab run, never auto-downgrade.")
    for name in ('graphics','settings'):
        script=(DOCS/f'{name}.js').read_text().replace("'kadavu.graphics","'kadavu.lab.graphics")
        if name=='graphics':
            script=replace(script,"const requested = new URL(location.href).searchParams.get('graphics');",
                           "const requested = 'safe';")
            script=replace(script,"if (safe && sessionStorage.getItem(restoreKey) === '1') args.push('--restore-table');",
                           "sessionStorage.removeItem(restoreKey);")
            script=replace(script,"    interrupt();","    interrupt('WebGL context lost');")
            script=replace(script,'    retry.focus();',"""    window.KadavuLab.interrupt(reason);
    retry.focus();""")
        else:
            script=replace(script,'const data = JSON.parse(localStorage.getItem(key));',
                           'const data = null; // Start every lab variant with identical graphics.')
        tag=re.search(fr'<script src="{name}\.js\?v=[0-9a-f]+"></script>',html)[0]
        html=replace(html,tag,f'<script id="lab-{name}">\n{script}</script>')
    html=replace(html,"    byId('entry-progress').textContent='Choose Play or Lobby to start the download.';","    // The lab selector owns the prompt.")
    html=replace(html,'<script id="gallery-code">',
                 '<script id="lab-build" type="application/json">'+json.dumps(spec,separators=(',',':'))+'</script>\n'
                 '<script id="lab-code">\n'+(HERE/'lab.js').read_text()+'</script>\n<script id="gallery-code">')
    html=replace(html,'    launch=mode;',"""    if (!window.KadavuLab.start()) return;
    launch=mode;""")
    html=replace(html,"          mark('Controls enabled');","          mark('Controls enabled');\n          window.KadavuLab.ready();")
    html=replace(html,"  function mark(label) {","  function mark(label) {\n    window.KadavuLab.stage(label);")
    html=replace(html,'  const reader = stream.getReader(), pack = new Uint8Array(packSize);',
                 '  const reader = stream.getReader(), pack = new Uint8Array(KadavuLab.size);')
    html=replace(html,"  await engine.preloadFile(pack.buffer, 'index.pck');","""  await KadavuLab.append(pack);
  config.fileSizes['index.pck'] = pack.length;
  await engine.preloadFile(new Uint8Array([0]).buffer, '/userfs/.keep');
  await engine.preloadFile(pack.buffer, 'index.pck');""")
    html=replace(html,"    await engine.init(config.executable);","""    KadavuLab.stage('Engine init');
    await engine.init(config.executable);
    KadavuLab.stage('Engine ready');""")
    html=replace(html,"  window.KadavuSettings.prepare();","""  window.KadavuSettings.prepare();
  KadavuLab.observe(config.canvas);""")
    html=replace(html,"    window.KadavuLoading.error(err.message || 'Could not load the game.', window.KadavuGraphics?.needsBrowser);".lstrip(),
                 "window.KadavuLab.failed();\n  window.KadavuLoading.error(err.message || 'Could not load the game.', window.KadavuGraphics?.needsBrowser);")
    html=replace(html,'if (!window.KadavuLoading.interrupted && !window.KadavuGraphics?.iphone) startEngine();',
                 '// A tap on an iPhone is required, including on a fresh visit.')
    return html

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--pack',type=Path,help='Write a standalone test PCK outside docs for native checks')
    p.add_argument('--pack-only',action='store_true')
    a=p.parse_args()
    html=(DOCS/'index.html').read_text()
    pack,spec=make_pack(html)
    if a.pack:
        assert not a.pack.resolve().is_relative_to(DOCS)
        a.pack.write_bytes(pack)
    if not a.pack_only:
        page=build_page(html,spec)
        OUT.mkdir(exist_ok=True)
        (OUT/'index.html').write_text(page)
    print('Lab',spec['revision'],'on',spec['base'],'with',len(spec['tail']),'embedded base64 bytes')
