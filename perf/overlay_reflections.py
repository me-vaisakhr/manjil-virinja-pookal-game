from pathlib import Path
import sys
root=Path(__file__).resolve().parents[1]
from struct import unpack_from,pack,pack_into
from hashlib import md5
src=Path(sys.argv[1]).read_bytes()
base,toc=unpack_from('<QQ',src,24)
out=bytearray(src[:toc]); entries={}; i=toc+4
for _ in range(unpack_from('<I',src,toc)[0]):
 n=unpack_from('<I',src,i)[0];name=src[i+4:i+4+n].rstrip(b'\0').decode();i+=4+n
 entries[name]=src[i:i+36];i+=36
def add(name,b):
 entries[name]=pack('<QQ16sI',len(out)-base,len(b),md5(b).digest(),0)
 out.extend(b);out.extend(bytes(-len(out)%16))
files=['reflection_field.gd','reflection_points.gd','reflection_trace.gdshaderinc','reflection_field.gdshaderinc','vehicle_light.gdshaderinc','vehicle_coat.gdshaderinc','vehicle_glass.gdshader','river_optics.gdshaderinc','river_surface.gdshader','puddle_film.gdshader','art/road_probes.kv']
for f in files:add(f,(root/f).read_bytes())
add('shared_game.gd',(root/'game.gd').read_bytes())
pack_into('<Q',out,32,len(out));out.extend(pack('<I',len(entries)))
for name,data in sorted(entries.items()):
 key=name.encode();key+=bytes(-len(key)%4);out.extend(pack('<I',len(key))+key+data)
Path(sys.argv[2]).write_bytes(out)
print('Pack',len(out))
