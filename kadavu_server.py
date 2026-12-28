"""Check an extracted Kadavu build and serve it on this computer only."""
import argparse
import errno
from functools import partial
from hashlib import sha256
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import re
import sys
import webbrowser

HOST = '127.0.0.1'


class GameFiles(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()

    def list_directory(self, path):
        self.send_error(404)
        return None

    def log_request(self, code='-', size='-'):
        if int(code) >= 400:
            super().log_request(code, size)


def required(path):
    if not path.is_file() or not path.stat().st_size:
        raise ValueError('Missing or empty file ' + str(path))
    return path


def field(text, pattern, name):
    match = re.search(pattern, text)
    if not match:
        raise ValueError('Cannot read ' + name + ' from the game files.')
    return match.group(1)


def check_files(parts, checksum, size=None):
    # The loader names a gzip stream by its SHA-256 prefix, then splits
    # the stream. Read pieces in loader order with bounded memory.
    digest = sha256()
    total = 0
    for part in parts:
        with required(part).open('rb') as stream:
            for block in iter(lambda: stream.read(1024 * 1024), b''):
                digest.update(block)
                total += len(block)
    if (size is not None and total != size) or not digest.hexdigest().startswith(checksum):
        raise ValueError('Incomplete, damaged or mismatched files including ' + parts[0].name)


def verify(game):
    page = required(game / 'index.html').read_text(encoding='utf-8')
    source = required(game / 'index.js').read_text(encoding='utf-8')
    required(game / 'chayakada.webp')
    for name in re.findall(r'(?:src|href)=["\']([\w.-]+\.(?:js|css))', page):
        required(game / name)
    engine = field(source, r'engine-([0-9a-f]{16})\.bin', 'engine version')
    engine_size = field(page, r"fileSizes\[['\"]index\.wasm['\"]\]\s*=\s*Number\(['\"](\d+)", 'engine size')
    check_files([game / ('engine-' + engine + '.bin')], engine, int(engine_size))
    pack = field(page, r'packURL\s*=\s*["\']assets-([0-9a-f]{16})\.bin', 'game version')
    size = field(page, r'compressedSize\s*=\s*Number\(["\'](\d+)', 'game size')
    pieces = [game / ('assets-%s-%d.bin' % (pack, i)) for i in range(3)]
    check_files(pieces, pack, int(size))
    for name, checksum in re.findall(r'(vehicle-[\w-]+-([0-9a-f]{16})\.bin)', page):
        check_files([game / name], checksum)
    return pack


def bind_server(game, port):
    serve = partial(GameFiles, directory=str(game))
    # Prefer a predictable fallback so a second launch can find its saves.
    for candidate in range(port, min(port + 10, 65536)):
        try:
            return ThreadingHTTPServer((HOST, candidate), serve)
        except OSError as exc:
            if exc.errno != errno.EADDRINUSE:
                raise
    return ThreadingHTTPServer((HOST, 0), serve)


def main():
    here = Path(__file__).resolve().parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--directory', type=Path, default=here, help='Game folder or its docs subfolder')
    parser.add_argument('--check', action='store_true', help='Verify files and exit')
    parser.add_argument('--port', type=int, default=8820)
    parser.add_argument('--normal-graphics', action='store_true', help='Start without the compatibility preset')
    parser.add_argument('--no-browser', action='store_true')
    args = parser.parse_args()
    if not 1 <= args.port <= 65535:
        parser.error('Choose a port from 1 to 65535.')
    game = args.directory.resolve()
    if (game / 'docs' / 'index.html').is_file():
        game = game / 'docs'
    print('Checking Kadavu game files in', game, flush=True)
    try:
        version = verify(game)
    except (OSError, ValueError) as exc:
        print('File check failed.', exc, file=sys.stderr)
        print('Extract the entire ZIP into a new folder, then open Kadavu.command there. '
              'Keep the launcher with its game files. Download a fresh copy if this happens again.', file=sys.stderr)
        return 1
    print('Game files verified.', version)
    if args.check:
        return 0
    try:
        server = bind_server(game, args.port)
    except OSError as exc:
        print('Cannot start a local server.', exc, file=sys.stderr)
        print('Try python3 kadavu_server.py --port 8080 from the game folder.', file=sys.stderr)
        return 1
    with server:
        actual = server.server_address[1]
        if actual != args.port:
            print('Port %d is busy. Using %d. Browser saves are separate for each port.' % (args.port, actual))
        url = 'http://%s:%d/' % server.server_address
        if not args.normal_graphics:
            url += '?graphics=safe'
        print('Open this address on this computer\n' + url, flush=True)
        print('Keep Terminal open while playing. Press Control+C to stop the game server.', flush=True)
        if not args.no_browser:
            try:
                opened = webbrowser.open(url)
            except (webbrowser.Error, OSError):
                opened = False
            if not opened:
                print('Copy the address above into a browser on this computer.', flush=True)
        server.serve_forever()
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        print('\nKadavu closed.')
