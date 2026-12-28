"""Serve only this test site's files to the local network until Ctrl+C."""
from functools import partial
from io import BytesIO
from pathlib import Path
from http.server import ThreadingHTTPServer
from ipaddress import IPv4Address, IPv4Network
from subprocess import check_output, CalledProcessError, DEVNULL
from urllib.parse import urlsplit
import argparse
import re
import sys
from kadavu_server import GameFiles, verify

def mac_wifi():
    for dev in ['en0','en1']:
        try:
            return check_output(['ipconfig','getifaddr',dev],stderr=DEVNULL,text=True).strip()
        except (FileNotFoundError, CalledProcessError):
            pass
    return None

class Site(GameFiles):
    def send_head(self):
        path=urlsplit(self.path).path
        if not re.fullmatch(r'/(?:[A-Za-z0-9][A-Za-z0-9_.-]*)?',path):
            self.send_error(404)
            return None
        if path!='/' and Path(self.translate_path(self.path)).is_symlink():
            self.send_error(404)
            return None
        if path in ('/', '/index.html'):
            index = (Path(self.directory)/'index.html')
            if index.is_symlink():
                self.send_error(404)
                return None
            data = index.read_bytes().replace(b'<html lang="en">', b'<html lang="en" data-local-test="silent">', 1)
            self.send_response(200)
            self.send_header('Content-Type','text/html; charset=utf-8')
            self.send_header('Content-Length',str(len(data)))
            self.end_headers()
            return BytesIO(data)
        return super().send_head()

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--host', help='Local IPv4 address of the computer. Defaults to the Mac Wi-Fi address.')
    parser.add_argument('--port',type=int,default=8820)
    args=parser.parse_args()
    host=args.host or mac_wifi()
    if not host:
        parser.error('Supply --host followed by the local Wi-Fi IPv4 address of this computer.')
    addr=IPv4Address(host)
    if not any(addr in IPv4Network(block) for block in ('192.168.0.0/16','172.16.0.0/12','10.0.0.0/8','127.0.0.0/8')):
        parser.error('Use a private LAN or loopback address.')
    directory=Path(__file__).resolve().parent/'docs'
    print('Verified game pack',verify(directory))
    with ThreadingHTTPServer((str(addr),args.port),partial(Site,directory=str(directory))) as server:
        print('Test site visible to this local network. Press Control+C to stop.')
        print('Open in Chrome on the same Wi-Fi network. This HTTP test uses silent audio.')
        print('http://%s:%d/?stats=1' % server.server_address,flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            print('Test site stopped.')
if __name__=='__main__':
    main()
