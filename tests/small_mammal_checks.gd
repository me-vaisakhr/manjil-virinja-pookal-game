extends SceneTree
# Verify the actual GPU skin at the contact patch, not just the IK targets.
class Field extends "res://living.gd":
 var day=1
 var slope=.0
 func surface_height(_x,z):return slope*z

var checks=0
var failed=0

func check(ok,note):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL ",note)

func _initialize():run.call_deferred()

func run():
 var g=Field.new()
 root.add_child(g)
 g.canine=g.critter(.56,.192,Vector3.ZERO)
 var f=preload("res://fauna.gd").new()
 f.setup(g)
 f.family(g)
 var animals=0
 for r in f.herd:
  if not r.cat and not r.squirrel:continue
  animals+=1
  _inspect(g,f,r)
  if r.has("young"):
   check(r.legs[0].foot.scale.x>1.15,"kitten paw size")
   g.day=14
   f.grow(g,1)
   check(is_equal_approx(r.legs[0].foot.scale.x,1.),"adult paw size")
 check(animals==3,"Manju, Malli, squirrel")
 print("Small mammal checks ",checks-failed," passed, ",failed," failed")
 quit(int(failed>0))

func _inspect(g,f,r):
 var node=r.paw_mesh
 var skin=node.skin
 var rig=r.limb_rig
 var data=node.mesh.surface_get_arrays(0)
 var v=data[Mesh.ARRAY_VERTEX]
 var n=data[Mesh.ARRAY_NORMAL]
 var idx=data[Mesh.ARRAY_BONES]
 var w=data[Mesh.ARRAY_WEIGHTS]
 var ok=true
 var feet={}
 for leg in r.legs:feet[r.pivots.find(leg.foot)]=[]
 for i in v.size():
  var j=4*i
  var sum=w[j]+w[j+1]+w[j+2]+w[j+3]
  ok=ok and n[i].is_normalized() and absf(sum-1.)<.0001
  for k in 2:
   var b=idx[j+k]
   if w[j+k]>.999 and feet.has(b):
    var local=skin.get_bind_pose(b)*v[i]
    if local.y<-.095:feet[b].append(local)
 check(node.mesh.get_surface_count()==1 and skin.get_bind_count()==15,r.title+" single skinned mesh")
 check(ok,r.title+" weights and normals")
 check(r.tail_rig.get_node("GuardHairs").skin==r.tail_mesh.skin,r.title+" tail and fur share a skin")
 var patch=true
 var lowest=INF
 var highest=-INF
 var lifted=false
 r.root.rotation.y=0.
 for slope in [0.,.18,-.18]:
  g.slope=slope
  r.root.position=Vector3(2.*slope,0.,0.)
  for step in 18:
   r.stride=step/18.
   r.clock=.0
   r.walk=0. if step==0 else 1.
   f.pose(g,r,0.)
   for bone in feet:
    var transform=rig.global_transform*rig.get_bone_global_pose(bone)
    var gap=INF
    for p in feet[bone]:
     var point=transform*p
     gap=minf(gap,point.y-g.surface_height(point.x,point.z))
    patch=patch and feet[bone].size()>=6
    lowest=minf(lowest,gap)
    if step==0:highest=maxf(highest,gap)
    elif gap>r.height*.082:lifted=true
 check(patch,r.title+" four sole contact patches")
 check(lowest>-.008,r.title+" minimum toe clearance "+str(lowest))
 check(highest<.003,r.title+" planted clearance "+str(highest))
 check(lifted,r.title+" lifts paws in motion")
 g.slope=.0
