from pathlib import Path
from struct import unpack_from,pack,pack_into
from hashlib import md5
import sys
root=Path(sys.argv[1]);src=Path(sys.argv[2]).read_bytes()
base,toc=unpack_from('<QQ',src,24);out=bytearray(src[:toc]);entries={};i=toc+4
for _ in range(unpack_from('<I',src,toc)[0]):
 n=unpack_from('<I',src,i)[0];name=src[i+4:i+4+n].rstrip(b'\0').decode();i+=4+n
 entries[name]=src[i:i+36];i+=36
def add(name,b):
 entries[name]=pack('<QQ16sI',len(out)-base,len(b),md5(b).digest(),0)
 out.extend(b);out.extend(bytes(-len(out)%16))
for f in ['road_grime.gd','vehicle_finish.gd','crumple.gd','wheel_damage.gd','vehicle_stream.gd','grime_mask.gdshaderinc','tyre_tracks.gdshader','vehicle_light.gdshaderinc','vehicle_coat.gdshaderinc','tyre_finish.gdshaderinc','vehicle_glass.gdshader','damage_marks.gdshader']:
 add(f,(root/f).read_bytes())
add('shared_game.gd',(root/'game.gd').read_bytes())
pack_into('<Q',out,32,len(out));out.extend(pack('<I',len(entries)))
for name,data in sorted(entries.items()):
 key=name.encode();key+=bytes(-len(key)%4);out.extend(pack('<I',len(key))+key+data)
Path(sys.argv[3]).write_bytes(out)
print('Phase 14 pack:',len(out))
