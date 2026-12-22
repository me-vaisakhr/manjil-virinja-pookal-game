"""Build a disposable, loopback-only mobile WebGL benchmark."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from shutil import copytree, copyfile
from subprocess import run
from tempfile import TemporaryDirectory
import sys

root = Path(__file__).resolve().parents[2]
tests = root / 'tests/transitions'
base = Path(sys.argv[1]).resolve()
safe = '--safe' in sys.argv[2:]
with TemporaryDirectory() as folder:
    tmp = Path(folder)
    site = tmp / 'web'
    dist = tmp / 'docs'
    copytree(root / 'perf', tmp / 'perf')
    copytree(root / 'fonts', tmp / 'fonts')
    for font in (root / '.godot/imported').glob('NotoSansMalayalam*'):
        (tmp / '.godot/imported').mkdir(parents=True, exist_ok=True)
        copyfile(font, tmp / '.godot/imported' / font.name)
    (tmp / 'web').mkdir()
    for script in ('bake_proxies.gd', 'bake_routes.gd'):
        copyfile(root / 'web' / script, tmp / 'web' / script)
    (tmp / 'fleet').mkdir()
    for source in (root / 'fleet').glob('noel_*.kv'):
        copyfile(source, tmp / 'fleet' / source.name)
    for pattern in ('*.gd', '*.gdshader', '*.gdshaderinc', 'project.godot'):
        for source in root.glob(pattern):copyfile(source, tmp / source.name)
    copytree(root / 'docs', dist)
    if '--notch' in sys.argv[2:]:
        css = dist / 'touch.css'
        css.write_text(css.read_text().replace('env(safe-area-inset-left)', '59px'))
    soak = '--soak' in sys.argv[2:]
    with (tmp / 'perf/game.gd').open('a') as game:
        game.write((tests / ('soak.gd.inc' if soak else 'route.gd.inc')).read_text())
    copyfile(tests / ('soak.js' if soak else 'meter.js'), dist / 'meter.js')
    graphics = dist / 'graphics.js'
    graphics.write_text('\n'.join('  const phone = true;' if 'const phone = navigator.' in line else line
                                  for line in graphics.read_text().splitlines()))
    index = dist / 'index.html'
    tag = '<script src="index.js'
    assert tag in index.read_text()
    index.write_text(index.read_text().replace(tag, '<script src="meter.js"></script>\n' + tag))
    run([sys.executable, 'perf/build.py', base, tmp / 'qa.pck', '--web'], cwd=tmp, check=True)
    query = 'touch=1&graphics=safe' if safe else 'touch=1'
    dist.rename(site / 'game')
    (site / 'index.html').write_text(
        '<!doctype html><body style="margin:0;color:white;background:#163232">'
        f'<iframe style="width:740px;height:338px;border:none" src="game/?{query}"></iframe>'
        '<pre id="results"></pre>')
    with ThreadingHTTPServer(('127.0.0.1', 0), partial(SimpleHTTPRequestHandler, directory=site)) as server:
        print(f'Open http://127.0.0.1:{server.server_port}/ and press Play now', flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
