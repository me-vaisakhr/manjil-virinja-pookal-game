"""Run from project folder. Check runtime meshes against GLB files and both against the catalogue."""
from pathlib import Path as P
import json,struct,sys,re,array,math,hashlib
models=re.findall(r'^ \["([a-z]+)",',P("vehicle_view.gd").read_text(),re.M)
assert len(models)==15 and len(set(models))==15
directory=P(sys.argv[1]) if len(sys.argv)>1 else P('Workshop13')
assert set(p.stem for p in directory.glob("*.glb"))==set(models+['paddle'])
assert set(p.stem for p in P("fleet").glob("*.kv") if '_grain' not in p.stem and p.stem not in ('lightbox','enamel','tooling','soundscape'))==set(models+['paddle'])
report={}
for name in models+['paddle']:
 b=(directory/(name+'.glb')).read_bytes()
 magic,v,length,size,jc=struct.unpack('<4s4I',b[:20])
 assert (magic,v,length,jc)==(b'glTF',2,len(b),0x4e4f534a)
 j=json.loads(b[20:20+size])
 start=20+size+8
 assert start+j['buffers'][0]['byteLength']==len(b)
 def raw(n):
  a=j['accessors'][n];bv=j['bufferViews'][a['bufferView']]
  offset=start+bv['byteOffset']+a.get('byteOffset',0)
  return b[offset:offset+bv['byteLength']]
 prim={(m['name'],j['materials'][k['material']]['name']):k for m in j['meshes'] for k in m['primitives']}
 mesh=P('fleet/'+name+'.kv')
 f=mesh.open('rb')
 def i():return struct.unpack('<I',f.read(4))[0]
 def string():return f.read(i()).decode()
 stats={'vertices':0,'triangles':0,'parts':len(j['nodes']),'sha256':hashlib.sha256(mesh.read_bytes()).hexdigest()}
 lo=[100]*3;hi=[-100]*3
 for _ in range(i()):
  label=string();mat=string();p=struct.unpack('<3f',f.read(12));n=i();m=i()
  a=array.array('f');a.fromfile(f,n*10)
  indices=array.array('I');indices.fromfile(f,m)
  assert m%3==0 and max(indices)<n and all(map(math.isfinite,a))
  k=prim.pop((label,mat))
  assert raw(k['attributes']['POSITION'])==array.array('f',(a[10*idx+d] for idx in range(n) for d in range(3))).tobytes()
  assert j['accessors'][k['indices']]['count']==m
  for d in range(3):
   lo[d]=min(lo[d],p[d]+min(a[d::10]));hi[d]=max(hi[d],p[d]+max(a[d::10]))
  stats['vertices']+=n;stats['triangles']+=m//3
 assert not prim and not f.read()
 stats['bounds']=[round(hi[d]-lo[d],3) for d in (2,0,1)]
 stats['lowest']=round(lo[1],4)
 print(name,stats['triangles'],stats['parts'],stats['bounds'],stats['lowest'],flush=True)
 report[name]=stats
P('Fleet-checks.json').write_text(json.dumps(report,indent=2)+'\n')

