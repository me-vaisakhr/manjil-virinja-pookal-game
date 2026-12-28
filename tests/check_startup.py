"""Run startup and open-world checks against the shipped web PCK.
Requires Godot on PATH (or GODOT_BIN). Each check gets separate save storage.
"""
from pathlib import Path
import gzip
import os
import re
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root))
from kadavu_server import verify

phone = ['--safe-gpu', '--iphone-start', '--stream-terrain']
other = ['--stream-terrain', '--phone']
cases = {
    'iphone-mesh-budget': phone,
    'iphone-start': phone,
    'iphone-props': phone,
    'fleet_stream_check': phone,
    'market_stream_check': phone + ['--market-stress'],
    'table_recovery': phone + ['--restore-table'],
    'watch_start': phone,
    'courtyard_stream_check': phone,
    'mobile': other,
    'terrain': other,
    'streamed_fleet': [str(root / 'docs')],
}

def run(work, pack, name, script, flags):
    home = work / name
    home.mkdir()
    env = dict(os.environ, HOME=str(home), USERPROFILE=str(home))
    for key in ('APPDATA','LOCALAPPDATA','XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME','XDG_STATE_HOME'):
        env[key] = str(home / key)
    args = [os.environ.get('GODOT_BIN','godot'), '--headless', '--main-pack', str(pack),
            '--script', str(script), '--', *flags]
    result = subprocess.run(args, env=env, cwd=home, timeout=240, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, encoding='utf-8', errors='replace')
    print('---', name, '\n'+result.stdout, flush=True)
    if result.returncode or re.search(r'ERROR:|SCRIPT ERROR|FAIL ', result.stdout):
        raise SystemExit('Failed '+name)

def main():
    version = verify(root / 'docs')
    with TemporaryDirectory(prefix='kadavu-') as tmp:
        work = Path(tmp).resolve()
        pack = work / 'game.pck'
        # Mount exactly the three files served by this build.
        packed = work / 'game.gz'
        with packed.open('wb') as out:
            for index in range(3):
                with (root / 'docs' / f'assets-{version}-{index}.bin').open('rb') as src:
                    shutil.copyfileobj(src, out)
        with gzip.open(packed,'rb') as src, pack.open('wb') as out:
            shutil.copyfileobj(src, out)
        probe = work / 'storage.gd'
        probe.write_text('''extends SceneTree
func _initialize():
 var folder=ProjectSettings.globalize_path("user://").replace("\\\\","/")
 var home=OS.get_environment("HOME").replace("\\\\","/")+"/"
 if not folder.begins_with(home):
  push_error("Save storage is outside the temporary test folder")
  quit(1)
 else:quit(0)
''', encoding='utf8')
        run(work, pack, 'isolation', probe, [])
        for name, flags in cases.items():
            run(work, pack, name, root / 'tests' / (name+'.gd'), flags)
        print('PASS',len(cases),'checks on',version)

if __name__ == '__main__':
    main()
