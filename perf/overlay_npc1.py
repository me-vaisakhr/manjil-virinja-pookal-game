"""Append the human realism phase 1 scripts to the Phase 18 release pack."""
from pathlib import Path
from struct import unpack_from,pack,pack_into
from hashlib import md5,sha256
import sys,gzip,re
root=Path(sys.argv[1]);src=Path(sys.argv[2]).read_bytes()
base,toc=unpack_from('<QQ',src,24);out=bytearray(src[:toc]);entries={};i=toc+4
for _ in range(unpack_from('<I',src,toc)[0]):
 n=unpack_from('<I',src,i)[0];name=src[i+4:i+4+n].rstrip(b'\0').decode();i+=4+n
 entries[name]=src[i:i+36];i+=36
def add(name,b):
 entries[name]=pack('<QQ16sI',len(out)-base,len(b),md5(b).digest(),0)
 out.extend(b);out.extend(bytes(-len(out)%16))
files=['beat_cast','bullock_cart','cab_driver','christmas','christmas_carol','event_actions','family_cast','family_home','family_sleep','family_work','ferry_seats','hair14','kadavu_prayer','nuance','portrait','post_carrier','rain_reaction','river_visits','school_cast','school_conversations','swim_pose','umbrella','watch_glance']
for f in files:
 name=f+'.gd';remap=name+'.remap'
 if remap in entries:entries['original_'+remap]=entries.pop(remap)
 add(name,(root/name).read_bytes())
add('shared_game.gd',(root/'game.gd').read_bytes())
add('game.gd',(root/'perf/game.gd').read_bytes())
pack_into('<Q',out,32,len(out));out.extend(pack('<I',len(entries)))
for name,data in sorted(entries.items()):
 key=name.encode();key+=bytes(-len(key)%4);out.extend(pack('<I',len(key))+key+data)
Path(sys.argv[3]).write_bytes(out)
if '--web' in sys.argv:
 b=gzip.compress(out,compresslevel=6,mtime=0)
 name='assets-'+sha256(b).hexdigest()[:16]
 path=root/'docs/index.html'
 s=re.sub(r'assets-[0-9a-f]{16}\.bin',name+'.bin',path.read_text())
 s=re.sub(r'"index.pck":\d+',f'"index.pck":{len(out)}',s)
 s=re.sub(r"const compressedSize = Number\('\d+'\)",f"const compressedSize = Number('{len(b)}')",s)
 chunk=(len(b)+2)//3
 for j in range(3):(root/'docs'/f'{name}-{j}.bin').write_bytes(b[j*chunk:(j+1)*chunk])
 path.write_text(s)
 for old in (root/'docs').glob('assets-*.bin'):
  if not old.name.startswith(name):old.unlink()
 print('compressed bytes',len(b))
print('NPC phase 1 pack:',len(out))
