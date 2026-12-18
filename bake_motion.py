import json,struct,math
from math import atan2,hypot,pi
def qmul(p,q):
 x,y,z,w=p
 X,Y,Z,W=q
 return (w*X+x*W+y*Z-z*Y,w*Y+y*W+z*X-x*Z,w*Z+z*W+x*Y-y*X,w*W-x*X-y*Y-z*Z)
def world(file):
 b=open('../cc0/GLB/'+file+'.glb','rb').read()
 n=struct.unpack_from('<I',b,12)[0]
 g=json.loads(b[20:20+n])
 def acc(i):
  a=g['accessors'][i]
  v=g['bufferViews'][a['bufferView']]
  size={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]
  start=28+n+v.get('byteOffset',0)+a.get('byteOffset',0)
  return [struct.unpack_from('<'+'f'*size,b,start+j*v.get('byteStride',4*size)) for j in range(a['count'])]
 an=g['animations'][0]
 tracks={}
 for ch in an['channels']:
  target=ch['target']
  sm=an['samplers'][ch['sampler']]
  tracks[target['node'],target['path']]=acc(sm['output'])
 frames=[]
 for i in range(max(map(len,tracks.values()))):
  pts={}
  def step(k,q=(0,0,0,1),p=(0,0,0)):
   node=g['nodes'][k]
   def prop(key,default):
    a=tracks.get((k,key))
    return a[min(i,len(a)-1)] if a else node.get(key,default)
   t=prop('translation',(0,0,0))
   r=qmul(q,qmul([*t,0],(-q[0],-q[1],-q[2],q[3])))
   p=tuple(x+y for x,y in zip(p,r))
   pts[node['name']]=p
   for kid in node.get('children',[]):step(kid,qmul(q,prop('rotation',(0,0,0,1))),p)
  for k in g['scenes'][0]['nodes']:step(k)
  frames.append(pts)
 return frames
files=['Walk_forwards','Run_jog_forwards','Run_sprint','Idle_relaxed','Idle_sitting','Action_sit_down','Action_stand_up_from_sitting','Action_interact']
for file in files:
 frames=world(file)
 p=frames[0]
 print(file,len(frames),[(k,tuple(round(x,2) for x in p[k])) for k in ('thigh_l','calf_l','foot_l','ball_l','neck_01')],tuple(round(x,2) for x in frames[-1]['pelvis']))

out={}
for key,name in zip(['walk','jog','run','idle','seat','down','up','reach'],files):
 poses=[]
 for p in world(name):
  def delta(a,b):
   return [x-y for x,y in zip(p[b],p[a])]
  def ang(a,b):
   x,y,z=delta(a,b)
   return atan2(z,-y)
  x,y,z=delta("pelvis","neck_01")
  t=-atan2(z,y)
  a,b,c=delta('upperarm_r','upperarm_l')
  pose=[t,atan2(c,a),-atan2(b,a),p['pelvis'][1]]
  for side in ['_l','_r']:
   thigh=ang('thigh'+side,'calf'+side)
   shin=ang('calf'+side,'foot'+side)
   upper=ang('upperarm'+side,'lowerarm'+side)
   lower=ang('lowerarm'+side,'hand'+side)
   elbow=math.remainder(lower-upper,2*pi)
   pose.extend([thigh,math.remainder(shin-thigh,2*pi),upper,elbow])
  poses.append([round(x,5) for x in pose])
 out[key]=poses
 print(key,[(min(p[i] for p in poses),max(p[i] for p in poses)) for i in [0,1,2,4,5,6,7]])
open('motion.gd','w').write('extends RefCounted\n# Joint channels sampled at 30 Hz from Quaternius UAL, KinemIQ CC0 pack v1.0.\n# Torso pitch/yaw/roll, pelvis elevation, then hip/knee/shoulder/elbow for each side.\nconst clips='+json.dumps(out).replace('], [','],\n [')+'\n')
