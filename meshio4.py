"""Portable fallback for building GLB assets without a Metal device."""
import json,struct,math,os,array
class P(tuple):
 def __new__(cls,v):return tuple.__new__(cls,v)
 x=property(lambda self:self[0]);y=property(lambda self:self[1]);z=property(lambda self:self[2])
 def __add__(p,q):return P((p[0]+q[0],p[1]+q[1],p[2]+q[2]))
 def __sub__(p,q):return P((p[0]-q[0],p[1]-q[1],p[2]-q[2]))
 def __mul__(p,a):return P((p[0]*a,p[1]*a,p[2]*a))
 __rmul__=__mul__
 def dot(p,q):return p[0]*q[0]+p[1]*q[1]+p[2]*q[2]
 def cross(p,q):return P((p[1]*q[2]-p[2]*q[1],p[2]*q[0]-p[0]*q[2],p[0]*q[1]-p[1]*q[0]))
 def normalized(p):return p*(1./max(math.sqrt(p.dot(p)),1e-19))
class Matrix:
 def __init__(s,t,n,k):s.a=math.cos(t);s.b=math.sin(t);s.i='XYZ'.index(k)
 def __matmul__(s,p):
  j=(s.i+1)%3;k=(s.i+2)%3;q=list(p);q[j]=p[j]*s.a-p[k]*s.b;q[k]=p[k]*s.a+p[j]*s.b;return P(q)
Matrix.Rotation=Matrix
def normals(v,faces):
 first=0
 values=[]
 for i,poly in enumerate(faces):
  a,b,c=[v[j] for j in poly[:3]]
  normal=(b-a).cross(c-a).normalized()
  if not normal.dot(normal)>.0001:normal=(c-a).cross(v[poly[-1]]-a).normalized()
  values.append(normal)
 return values
# Broad wear is painted in assembled coordinates. The finer grain in
# patina.py is projected in object space by the runtime material.
def pigment(rgb,point,kind,name,label):
 x,y,z=point
 if kind in ['skin','glass','lens']:return rgb
 ground={'jeep':-.471,'bus':0.,'privatebus':0.,'scooter':0.,'bullet':0.,'bike':0.,'canoe':-.223,'paddle':-1.85}.get(name,-.49)
 if kind=='wood':
  grain=.934+.043*math.sin(121*y+37*x+6*z)+.038*math.sin(69*y+2*z)
  if name=='canoe':grain*=.776+.224*min(1,max(0,(y+.053)*7.9))
  return tuple(v*grain for v in rgb)
 if kind=='fabric' or kind=='vinyl':
  return tuple(v*(.973+.018*math.sin(19*x+27*y+17*z)+.023*math.sin(14*x+11*y)) for v in rgb)
 if kind not in ['tyre','paint','alloy','matte'] or name in ['canoe','paddle']:return rgb
 patch=math.sin(17*x-13*y+21*z)*.16+math.cos(23*y+6*x+3*z)*.18+.746
 height=.783 if name in ['privatebus','classic','lorry','goods','bus','matador'] else .559
 exposure=max(0.,min(1.,(height-y+ground)/(height*.684)))
 if kind=='tyre':exposure=.582
 elif label.startswith('Wheel'):exposure=.438
 dust=(.205 if name in ['privatebus','classic','lorry','goods','jeep'] else .146)*exposure*patch
 return tuple((1-dust)*v+dust*u for v,u in zip(rgb,(.504,.37,.264)))
def store(name,data,pivots,togame,clr,linear):
 glb={'asset':{'version':'2.0','generator':'Kadavu coachwork'},'scenes':[{'nodes':[]}],'scene':0,'nodes':[],'meshes':[],'materials':[],'accessors':[],'bufferViews':[]}
 blob=bytearray()
 def chunk(a,d=3,indices=False):
  glb['bufferViews'].append({'buffer':0,'byteLength':len(a)*4,'byteOffset':len(blob)})
  blob.extend(a.tobytes())
  acc={'bufferView':len(glb['bufferViews'])-1,'type':'SCALAR' if indices else 'VEC%d'%d,'componentType':5125 if indices else 5126,'count':len(a)//d}
  if d==3:acc.update(min=[min(a[i::3]) for i in range(3)],max=[max(a[i::3]) for i in range(3)])
  glb['accessors'].append(acc)
  return len(glb['accessors'])-1
 kinds=[];parts=[];tints=[]
 with open('fleet/'+name+'.kv','wb') as out:
  def I(i):out.write(struct.pack('<I',i))
  I(len(data))
  for (label,kind),(verts,polys,col,smooths) in data.items():
   if label not in parts:
    glb['scenes'][0]['nodes'].append(len(parts))
    glb['nodes'].append({'name':label,'translation':pivots[label],'mesh':len(parts)})
    glb['meshes'].append({'name':label,'primitives':[]});parts.append(label)
   if kind not in kinds:
    kinds.append(kind)
    glb['materials'].append({'name':kind,'doubleSided':True,'alphaMode':'BLEND' if kind=='glass' else 'OPAQUE','pbrMetallicRoughness':{'baseColorFactor':[1,1,1,.229 if kind=='glass' else 1],'metallicFactor':.82 if kind=='alloy' else .013,'roughnessFactor':{'matte':.77,'alloy':.23,'fabric':.89,'vinyl':.54,'tyre':.86,'skin':.72,'lens':.156,'glass':.14,'wood':.61}.get(kind,.305)}})
   for s in (label,kind):I(len(s));out.write(s.encode())
   out.write(struct.pack('<3f',*pivots[label]))
   vs=[P(togame(p)) for p in verts]
   ns=normals(vs,polys)
   at=[[] for _ in vs]
   for i,face in enumerate(polys):
    if smooths[i]:
     for j in face:at[j].append(ns[i])
   pos=array.array('f');nor=array.array('f');colors=array.array('f');buf=array.array('f')
   ix=array.array('I');idx=array.array('I');lookup={}
   for i,face in enumerate(polys):
    arr=[];n=ns[i];h=col[i]
    for j in face:
     nn=sum((k for k in at[j] if n.dot(k)>.67),P((0,0,0))).normalized() if smooths[i] else n
     if nn.dot(nn)<.01:nn=P((0,1,0))
     key=(j,nn,h)
     if key not in lookup:
      lookup[key]=len(lookup)
      pos.extend(vs[j]);nor.extend(nn)
      color=pigment(clr(h),vs[j]+pivots[label],kind,name,label)
      colors.extend(x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4 for x in color)
      buf.extend((*vs[j],*nn,*color,1.))
     arr.append(lookup[key])
    for j in range(1,len(arr)-1):
     ix.extend((arr[0],arr[j],arr[j+1]));idx.extend((arr[0],arr[j+1],arr[j]))
   I(len(lookup));I(len(idx));tints.append((out.tell(),len(lookup),len(blob)+len(pos)*8));buf.tofile(out);idx.tofile(out)
   glb['meshes'][parts.index(label)]['primitives'].append({'material':kinds.index(kind),'attributes':{'POSITION':chunk(pos),'NORMAL':chunk(nor),'COLOR_0':chunk(colors)},'indices':chunk(ix,1,True)})
 # Optional portable baker. Each surface is exported in the same order.
 if os.path.isfile('./occlusion') and not os.getenv('SKIP_BAKE'):
  import subprocess
  path='fleet/'+name+'.kv'
  factors=array.array('f',subprocess.check_output(['./occlusion',path]))
  assert len(factors)==sum(n for _,n,_ in tints)
  with open(path,'r+b') as out:
   i=0
   for offset,n,where in tints:
    out.seek(offset)
    rows=array.array('f')
    rows.fromfile(out,n*10)
    colors=array.array('f')
    for j in range(n):
     f=factors[i];i+=1
     for k in range(3):
      a=10*j+6+k;rows[a]*=f
      x=rows[a];colors.append(x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4)
    out.seek(offset);rows.tofile(out)
    blob[where:where+n*12]=colors.tobytes()
 glb['buffers']=[{'byteLength':len(blob)}]
 # The game reparents the pedals and phases the cranks in cast.gd.
 # Standalone GLBs have no runtime, so show the same opposed pedal pose
 # using node transforms only. Keep vertex arrays and KV pivots unchanged.
 if name=='bike':
  for node in glb['nodes']:
   if node['name']=='CrankL':
    node['rotation']=[1.,0.,0.,0.]
   elif node['name']=='PedalL':
    x,y,z=node['translation']
    node['translation']=[x,2*pivots['CrankL'].y-y,z]
 a=json.dumps(glb,separators=(',',':')).encode()
 a+=b' '*((-len(a))%4)
 os.makedirs('Workshop13',exist_ok=True)
 with open('Workshop13/'+name+'.glb','wb') as f:
  f.write(struct.pack('<4sIII4s',b'glTF',2,len(a)+len(blob)+28,len(a),b'JSON')+a+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
 print('Built',name,len(parts),'parts',flush=True)
