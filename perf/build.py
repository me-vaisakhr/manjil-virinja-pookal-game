"""Overlay GDScript subclasses on the existing Godot 4.7.2 web export."""
from pathlib import Path
from struct import unpack_from,pack,pack_into
from hashlib import md5,sha256
import gzip,sys
# A clone can recover the exact pre-overlay export from the three Pages
# chunks. This avoids tracking another copy of the 45 MB download.
extract=sys.argv[1]=='--extract-base'
if extract:
 parts=sorted(Path('docs').glob('assets-*.bin'))
 assert len(parts)==3
 src=gzip.decompress(b''.join(p.read_bytes() for p in parts))
else:
 src=Path(sys.argv[1]).read_bytes()
base,toc=unpack_from('<QQ',src,24)
assert src[:4]==b'GDPC' and unpack_from('<I',src,4)==(4,)
out=bytearray(src[:toc])
entries={}
i=toc+4
for _ in range(unpack_from('<I',src,toc)[0]):
 n=unpack_from('<I',src,i)[0]
 name=src[i+4:i+4+n].rstrip(b'\0').decode()
 i+=4+n
 entries[name]=src[i:i+36]
 i+=36
def add(name,b):
 entries[name]=pack('<QQ16sI',len(out)-base,len(b),md5(b).digest(),0)
 out.extend(b)
 out.extend(bytes(-len(out)%16))
if extract:
 # The original pack data is untouched. Only the directory was moved
 # and each overridden script gained a new entry and a renamed remap.
 offsets=[]
 for key in list(entries):
  if key.startswith('original_') and key.endswith('.gd.remap'):
   remap=key[len('original_'):]
   entries[remap]=entries.pop(key)
   offsets.append(unpack_from('<Q',entries.pop(remap[:-6]))[0])
 assert offsets
 del out[base+min(offsets):]
else:
 for path in sorted(Path('perf').glob('*.gd')):
  name=path.name
  entries['original_'+name+'.remap']=entries.pop(name+'.remap')
  add(name,path.read_bytes())
pack_into('<Q',out,32,len(out))
out.extend(pack('<I',len(entries)))
for name,data in sorted(entries.items()):
 key=name.encode()
 key+=bytes(-len(key)%4)
 out.extend(pack('<I',len(key))+key+data)
if extract:
 assert '--web' not in sys.argv
 assert sha256(out).hexdigest()=='676b7dcb68e39beb11e922f110318e190945f4bebfc664a049caad24c89d5088'
Path(sys.argv[2]).write_bytes(out)
if '--web' in sys.argv:
 import re
 b=gzip.compress(out,compresslevel=6,mtime=0)
 name='assets-'+sha256(b).hexdigest()[:16]
 assert len(b)<48000000
 path=Path('docs/index.html')
 s=re.sub(r'assets-[0-9a-f]{16}\.bin',name+'.bin',path.read_text())
 s=re.sub(r'"index.pck":\d+',f'"index.pck":{len(out)}',s)
 s=re.sub(r"const compressedSize = Number\('\d+'\)",f"const compressedSize = Number('{len(b)}')",s)
 for j in range(3):Path('docs/'+name+f'-{j}.bin').write_bytes(b[j*16000000:(j+1)*16000000])
 path.write_text(s)
 for old in path.parent.glob('assets-*.bin'):
  if not old.name.startswith(name):old.unlink()
