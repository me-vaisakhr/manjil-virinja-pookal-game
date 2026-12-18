extends RefCounted
# Movable parts in the authored Bullet and Chetak. The KV exporter batches
# metal of the same finish. Split only the ridden fleet instances and retain
# the original paint/material, ball ends, and rubber toe cover.
const Rider=preload("res://rider.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
var bars=[]
var sleeves=[null,null]
var toes=[null,null]
var roll=Vector2.ZERO
var pull=Vector2.ZERO
var pitch=Vector2.ZERO
var big=false
var brake=0.
var selector=0.
var gear=1
var old=1.
var count=0

func hinge(parent,label,p):
 var node=Node3D.new()
 parent.add_child(node)
 node.name=label
 node.position=p-parent.position
 return node

func surface(data,mat,idx):
 data[Mesh.ARRAY_INDEX]=idx
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.surface_set_material(0,mat)
 return mesh

# Inclusive vertex spans of the disconnected tube/cap islands. Validate
# source versions before using offsets, leaving future revised art intact.
func split(part,n,sections):
 var data=part.mesh.surface_get_arrays(0)
 if data[Mesh.ARRAY_VERTEX].size()!=n:
  push_warning("Recheck control islands for "+str(part.get_path()))
  return
 var mat=part.mesh.surface_get_material(0)
 var idx=data[Mesh.ARRAY_INDEX]
 for section in sections:
  var first=section[0]
  var last=section[1]
  var parent=section[2]
  # Keep exported index offsets for instruments.gd (needle on Fork/paint).
  # Collapse transferred triangles in place, leaving the other spans intact.
  var kept=idx.duplicate()
  var moved=PackedInt32Array()
  for j in range(0,idx.size(),3):
   if idx[j]>=first and idx[j]<=last:
    for k in 3:
     moved.append(idx[j+k]-first)
     kept[j+k]=0
  var sub=[]
  sub.resize(Mesh.ARRAY_MAX)
  for attr in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_COLOR,Mesh.ARRAY_NORMAL]:
   sub[attr]=data[attr].slice(first,last+1)
  var obj=MeshInstance3D.new()
  obj.mesh=surface(sub,mat,moved)
  parent.add_child(obj)
  obj.position=-parent.position
  count+=1
  idx=kept
 part.mesh=surface(data,mat,idx)

func attach(m):
 big=m.kind=="bullet"
 for i in 2:
  var s=1.-2.*i
  var p=Vector3(s*.226,1.056,.315) if big else Vector3(s*.179,.995,.419)
  bars.append(hinge(m.fork,"Clutch" if i==0 else "FrontBrake",p))
  if i==1 or not big:
   sleeves[i]=hinge(m.fork,"Throttle" if i==1 else "GearGrip",Rider.GRIP[m.kind]*Vector3(s,1,1))
 var body=m.art.get_node("Body")
 if big:
  toes[0]=hinge(body,"RearBrake",Vector3(.10,.288,-.156))
  toes[1]=hinge(body,"GearChange",Vector3(-.155,.320,-.146))
  split(m.fork.get_node("tyre"),298,[[170,233,sleeves[1]]])
  split(m.fork.get_node("paint"),10733,[[6623,7974,sleeves[1]]])
  split(m.fork.get_node("alloy"),10597,[[7845,8130,bars[1]],[9009,9294,bars[0]]])
  split(body.get_node("alloy"),36989,[[18393,18579,toes[1]],[22446,22797,toes[0]]])
  split(body.get_node("matte"),2239,[[216,263,toes[1]]])
 else:
  toes[1]=hinge(body,"RearBrake",Vector3(-.043,.21,.257))
  split(m.fork.get_node("tyre"),144,[[0,71,sleeves[1]],[72,143,sleeves[0]]])
  split(m.fork.get_node("matte"),5322,[[1770,3113,sleeves[1]],[3578,4921,sleeves[0]]])
  split(m.fork.get_node("alloy"),9555,[[6692,6911,bars[1]],[8418,8637,bars[0]]])
  split(body.get_node("alloy"),17229,[[14985,15216,toes[1]]])

func reset():
 brake=0.
 selector=0.
 gear=1
 old=1.
 roll=Vector2.ZERO
 pull=Vector2.ZERO
 pitch=Vector2.ZERO
 for node in bars+toes+sleeves:
  if node:node.basis=Basis.IDENTITY

func tick(m,dt):
 var riding=m.state=="ride"
 var braking=riding and m.brake
 brake=move_toward(brake,1. if braking else 0.,dt*8.5)
 if gear!=m.gear:
  old=selector
  gear=m.gear
 var f=clampf(1.-m.shift/.218,0.,1.)
 var press=smoothstep(.12,.45,f)*(1.-smoothstep(.54,1.,f))
 var shift=press*signf(gear-1.-old)
 selector=lerpf(old,gear-1.,smoothstep(.23,.70,f))
 # Left fingers take up the cable before the gear changes. Close the
 # throttle as the clutch separates, feed it back as the plate bites.
 pull.x=move_toward(pull.x,1.-m.clutch if riding and m.running else 0.,dt*16.)
 pull.y=brake
 roll.y=-.56*m.throttle*(1.-maxf(brake,press)) if riding else 0.
 roll.x=(.16*selector+.135*shift)*smoothstep(.72,.96,m.t) if not big else 0.
 for i in 2:
  var s=1.-2.*i
  bars[i].basis=Basis(Y,s*pull[i]*(.243 if big else .266))
  if sleeves[i]:sleeves[i].basis=Basis(Rider.grip_axis(m.kind,s),roll[i])
  # Don't work a pedal with a planted foot, or when walking backwards.
  var contact=(1.-m.plant if m.side==s else 1.) if riding and m.speed>=0. else 0.
  if big:
   var input=(brake if i==0 else shift)*contact
   toes[i].basis=Basis(X,input*(.108 if i==0 else .121))
   pitch[i]=(.083 if i==0 else .115)+input*.25
  elif i==1:
   toes[i].basis=Basis(Vector3.BACK,.306*brake*contact)
   pitch[i]=-.163*(1.-brake*contact)
