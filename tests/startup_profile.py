"""Serve an instrumented local build. Repeat with --baseline for 9ff4aa8.

Run python3 tests/startup_profile.py --uploads and open the printed URL.
Press Play now and keep the tab foregrounded for 20 seconds after loading.
"""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from shutil import copytree
from subprocess import run
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
BASELINE = '9ff4aa8'
METER = r"""
<script>
(() => {
  const loading = window.KadavuLoading, hide = loading.hide;
  let started = false;
  loading.hide = function (...args) {
    const value = hide.apply(this, args);
    if (!started && document.body.dataset.scene === 'playing') {
      started = true;
      profile();
    }
    return value;
  };

  function profile() {
    const start = performance.now();
    const bins = [0, 1].map(() => ({frames:[], bufferData:0, bufferSubData:0, linkProgram:0}));
    const gl = window.WebGL2RenderingContext?.prototype;
    const saved = {};
    if (COUNT_UPLOADS && gl) {
      for (const name of ['bufferData', 'bufferSubData', 'linkProgram']) {
        const original = saved[name] = gl[name];
        gl[name] = function () {
          const bin = bins[Math.floor((performance.now() - start) / 10000)];
          if (bin) bin[name]++;
          return original.apply(this, arguments);
        };
      }
    }
    let hidden = document.hidden;
    const noteVisibility = () => {hidden ||= document.hidden};
    document.addEventListener('visibilitychange', noteVisibility);
    let previous, firstFrame;
    const pauses = [];
    function measure() {
      const now = performance.now() - start;
      // Assign the whole interval to the window in which it began. Keep
      // the delay between hide() and the first callback separate from rAF.
      if (previous === undefined) firstFrame = now;
      else {
        bins[Math.floor(previous / 10000)].frames.push(now - previous);
        if (now-previous > 150) pauses.push([Math.round(previous),Math.round(now-previous)]);
      }
      previous = now;
      if (now < 20000) return requestAnimationFrame(measure);
      for (const name in saved) gl[name] = saved[name];
      document.removeEventListener('visibilitychange', noteVisibility);
      const ms = n => n === undefined ? null : +n.toFixed(2);
      const windows = bins.map(({frames, ...calls}, i) => {
        frames.sort((a,b) => a-b);
        return {seconds:[10*i, 10*i+10], frames:frames.length,
          over50ms:frames.filter(n => n>50).length,
          p95ms:ms(frames[Math.ceil(frames.length*.95)-1]), maxMs:ms(frames.at(-1)),
          ...(COUNT_UPLOADS && gl ? calls : {})};
      });
      const report = JSON.stringify({build:'PROFILE_BUILD', hidden, firstFrameMs:ms(firstFrame), windows, pauses});
      console.log('Kadavu startup profile ' + report);
      const output = document.createElement('pre');
      output.id = 'startup-profile';
      output.style.cssText = 'position:fixed;z-index:2147483647;left:0;bottom:0;right:0;margin:0;padding:6px;background:#000c;color:white;font:12px monospace;white-space:pre-wrap;overflow-wrap:anywhere;pointer-events:none';
      output.textContent = report;
      document.body.appendChild(output);
    }
    requestAnimationFrame(measure);
  }
})();
</script>
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port', type=int, default=0)
    parser.add_argument('--baseline', action='store_true', help='Serve the previous release')
    parser.add_argument('--uploads', action='store_true', help='Count WebGL 2 buffer API calls')
    parser.add_argument('--phone', action='store_true', help='Force the touch graphics profile, without emulating iOS hardware')
    args = parser.parse_args()
    with TemporaryDirectory() as folder:
        site = Path(folder) / 'docs'
        if args.baseline:
            archive = Path(folder) / 'baseline.tar'
            run(['git', 'archive', '-o', str(archive), BASELINE, 'docs'], cwd=ROOT, check=True)
            run(['tar', '-xf', str(archive)], cwd=folder, check=True)
        else:
            copytree(ROOT / 'docs', site)
        label = BASELINE if args.baseline else 'local'
        if args.phone:
            label += '-phone'
        meter = METER.replace('PROFILE_BUILD', label).replace('COUNT_UPLOADS', str(args.uploads).lower())
        index = site / 'index.html'
        html = index.read_text()
        if args.phone:
            graphics = site / 'graphics.js'
            script = graphics.read_text()
            condition = "navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches"
            assert condition in script
            graphics.write_text(script.replace(condition, 'true'))
        marker = '<script src="index.js'
        assert html.count(marker) == 1 and 'window.KadavuLoading =' in html.split(marker)[0]
        index.write_text(html.replace(marker, meter + marker))
        handler = partial(SimpleHTTPRequestHandler, directory=site)
        with ThreadingHTTPServer(('127.0.0.1', args.port), handler) as server:
            print(f'{label} http://127.0.0.1:{server.server_port}/', flush=True)
            try:
                server.serve_forever()
            except KeyboardInterrupt:
                pass


if __name__ == '__main__':
    main()
