extends SceneTree
# Inspect the actual morphs as well as the frame-to-frame response.
const Identity=preload("res://identity.gd")
const Hair=preload("res://hair14.gd")
const Rig=preload("res://village_rig.gd")
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.
var failures=0
var count=0
var min_travel=INF
func check(ok,label):
 count+=1
 if ok:return
 failures+=1
 if failures<=10:printerr("FAIL ",label)

func inspect(node):
 var base=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var keys=node.mesh.surface_get_blend_shape_arrays(0)
 check(keys.size()==4 and node.mesh.get_surface_count()==1,"four targets on one surface")
 var low=0
 var fixed=0
 var valid=true
 for i in base.size():
  if base[i].y<base[low].y:low=i
  if base[i].y>-.032:fixed+=1
  for key in keys:
   var p=key[Mesh.ARRAY_VERTEX][i]
   var normal=key[Mesh.ARRAY_NORMAL][i]
   if not node.custom_aabb.has_point(p) or not normal.is_normalized():valid=false
   if base[i].y>-.032 and not p.is_equal_approx(base[i]):valid=false
 check(valid and fixed>12,"pinned crown, finite normals and bounds")
 var shift=Vector3.ZERO
 for i in keys.size():
  shift+=(keys[i][Mesh.ARRAY_VERTEX][low]-base[low])*node.get_blend_shape_value(i)
 var tip=node.global_basis*shift
 min_travel=minf(min_travel,tip.x)
 check(tip.x>.063 and tip.y>.003,"visible tip swing and rise")

func exercise(g,m):
 var other=Rig.clone(g,m)
 var hair=m.hair_motion
 var mesh=hair.mesh
 var cap=hair.get_parent()
 var rest=cap.transform
 m.breeze=Vector3.RIGHT
 Hair.animate(m,0.,0.)
 for k in range(1,61):
  Hair.animate(m,k/60.,0.)
  if k==6:
   var x=hair.get_blend_shape_value(1)
   var tip=hair.get_blend_shape_value(2)
   check(x>.16 and tip>0. and tip<x*.65,"free length follows upper bend")
 inspect(hair)
 if m.second_plait:inspect(m.second_plait)
 check(other.hair_motion.mesh==mesh and other.hair_motion.get_blend_shape_value(1)==0.,"independent clone weights")
 other.breeze=Vector3.RIGHT
 for k in range(11):Hair.animate(other,k*.1,0.)
 for i in 4:
  var delta=absf(other.hair_motion.get_blend_shape_value(i)-hair.get_blend_shape_value(i))
  check(delta<.03,"10 Hz response agrees with 60 Hz")
 m.breeze=Vector3.ZERO
 Hair.animate(m,1.+1./60.,0.)
 check(hair.get_blend_shape_value(2)>.6,"wind release keeps inertia")
 for k in range(62,151):Hair.animate(m,k/60.,0.)
 for i in 4:check(absf(hair.get_blend_shape_value(i))<.001,"settles without wind")
 var turn=0.
 for k in range(1,19):
  m.head.rotation.y=.38*sin(k*PI/18.)
  Hair.animate(m,2.5+k/60.,0.)
  turn=maxf(turn,absf(hair.get_blend_shape_value(1)))
 check(turn>.28,"head turn drives hair without wind")
 Hair.animate(m,0.,0.)
 check(hair.get_blend_shape_value(1)==0.,"time seek resets motion")
 var swing=0.
 for k in range(1,61):
  m.phase=k/35.
  Hair.animate(m,k/60.,1.)
  swing=maxf(swing,absf(hair.get_blend_shape_value(1)))
 check(swing>.18,"stride drives swing")
 m.root.rotation.y=PI-.001
 Hair.animate(m,0.,0.)
 m.root.rotation.y=-PI+.001
 Hair.animate(m,.05,0.)
 check(absf(hair.get_blend_shape_value(1))<.01,"yaw wrap does not whip hair")
 check(hair.mesh==mesh and cap.transform==rest,"no mesh rebuild or cap displacement")
 other.root.free()

func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 for id in [5,10,14,2,11,0]:
  var p=Identity.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  if id in [5,10,14]:
   exercise(g,m)
  else:
   m.breeze=Vector3.RIGHT
   Hair.animate(m,1.,1.)
   check(m.hair_motion==null and not m.has("hair_spring"),"no solver on cropped, bald or tied-up styles")
  m.root.free()
 print("H4 hair ",count," checks, minimum lateral tip travel ",min_travel," m, failures ",failures)
 g.free()
 quit(int(failures>0))
