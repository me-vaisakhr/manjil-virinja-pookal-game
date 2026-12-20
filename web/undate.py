import struct,ctypes as c,re
from pathlib import Path
import sys,hashlib,ctypes.util
p=open(sys.argv[1],'rb');p.seek(24);base,toc=struct.unpack('<QQ',p.read(16));p.seek(toc)
z=c.CDLL(ctypes.util.find_library('zstd') or '/opt/homebrew/lib/libzstd.dylib')
entries={}
for i in range(struct.unpack('<I',p.read(4))[0]):
 n=p.read(struct.unpack('<I',p.read(4))[0]).rstrip(b'\0').decode();loc=p.tell();off,size=struct.unpack('<QQ',p.read(16));p.read(20)
 entries[n]=(loc,base+off,size)
def read(n):
 loc,off,size=entries[n];p.seek(off);b=p.read(size)
 if b[:4]==b'GDSC':
  length=int.from_bytes(b[8:12],'little')
  if length:
   buf=c.create_string_buffer(length)
   assert z.ZSTD_decompress(buf,length,b[12:],len(b)-12)==length
   return buf.raw
 return b
# Apply only to display constants in the 4.7.2 export. Preserve the user:// path,
# simulation seeds and string lengths. Append changed scripts before the directory.
replacements={
 'atlas':'KERALA   /   ROAD MAP   /   1984|KERALA   /   ROAD MAP',
 'hud':'15 MODELS     /     KADAVU   1984|15 MODELS     /     KADAVU',
 'livery':'PAINT SHOP     /     1984|PAINT SHOP     /   KADAVU',
 'lobby':'K E R A L A    /    1 9 8 4|K A D A V U  /  K E R A L A',
 'wardrobe':'K A D A V U    /    1 9 8 4|K A D A V U  /  V E S H A M',
 'newspaper':'June 1984|June',
 'shop_interior':'  1984|',
 'vehicle_view':' (1984)|'
}
p.seek(0)
out=bytearray(p.read(toc));directory=bytearray(p.read())
for stem,pair in replacements.items():
 n=stem+'.gdc'
 loc,offset,size=entries[n]
 p.seek(offset);original=p.read(size)
 assert original[:4]==b'GDSC'
 b=read(n)
 pairs=[pair]
 if stem=='hud': pairs+=['K A D A V U     /     K E R A L A     /     1 9 8 4|K A D A V U     /     K E R A L A']
 if stem=='vehicle_view': pairs+=['June 1984|June','Palam, 1984|Palam']
 for pair in pairs:
  old,new=pair.encode().split(b'|')
  assert old in b and len(new)<=len(old),(stem,pair)
  b=b.replace(old,new.ljust(len(old)))
 assert b'1984' not in b and b'1 9 8 4' not in b
 buf=c.create_string_buffer(len(b)*2)
 length=z.ZSTD_compress(buf,len(buf),b,len(b),9)
 assert 0<length<len(buf)
 script=original[:8]+struct.pack('<I',len(b))+buf.raw[:length]
 out[offset:offset+size]=bytes(size)
 struct.pack_into('<QQ16s',directory,loc-toc,len(out)-base,len(script),hashlib.md5(script).digest())
 out+=script
 out+=bytes(-len(out)%16)
struct.pack_into('<Q',out,32,len(out))
Path(sys.argv[2]).write_bytes(out+directory)
