extends SceneTree
# Run with godot --headless --fixed-fps 60 --script tests/animal_a1.gd
class Trial extends "res://living.gd":
 var day=1
 var mins=720.
 func surface_height(_x,_z):return 0.

var bad=0
var passed=0

func check(ok,label):
 if ok:passed+=1
 else:
  printerr("FAIL: ",label)
  bad+=1

func triangles(rig):
 var count=0
 for item in rig.form.parts:
  count+=item[0].mesh.surface_get_array_index_len(0)
 return count/3

func _initialize():go.call_deferred()

func go():
 var g=Trial.new()
 root.add_child(g)
 g.dog_home=Vector3.ZERO
 g.village_dog.make(g)
 var dog=g.village_dog.rig
 var family=preload("res://fauna.gd").new()
 family.family(g)
 var k=family.herd.back()
 var pup=k.dog
 check(k.title=="Kuttu" and k.stage=="puppy","young canine in family")
 var cam=Camera3D.new()
 g.add_child(cam)
 cam.fov=90.
 cam.position=Vector3.BACK*2.
 var hi=triangles(dog)
 var skull=dog.head.mesh
 var eye=dog.eyes[0]
 for distance in [6.2,5.2,4.3]:
  cam.position.z=distance
  dog.pose(g,1./60.,.5,0.,"stand",0.,0.,false)
  if distance==6.2:
   var lo=triangles(dog)
   print("Head, ears, neck and trunk triangles near / far: ",hi," / ",lo)
   check(lo>0 and lo<hi*.6,"simpler meshes in distance")
  if distance>5.:check(not dog.form.near and dog.head.mesh!=skull,"stay on reduced detail")
  else:check(dog.form.near and dog.head.mesh==skull and dog.eyes[0]==eye,"reuse original surfaces and pivots")
 cam.position.z=5.2
 dog.pose(g,1./60.,.7,0.,"stand",0.,0.,false)
 check(dog.form.near,"stay near in dead band after moving closer")
 cam.position=pup.root.position+Vector3.BACK*1.2
 var ear_height=0.
 var head_width=2.
 var toe_width=2.
 for age in [0,7,14]:
  g.day=age+1
  family.grow(g,1)
  check(k.stage==["puppy","adolescent","adult"][age/7],"stage at "+str(age))
  var mesh=pup.ears[0].mesh
  var top=mesh.get_aabb().end.y
  check(top>ear_height and pup.head.scale.x<head_width and pup.legs[0].paw.scale.x<toe_width,"maturing ears, head and paws")
  ear_height=top
  head_width=pup.head.scale.x
  toe_width=pup.legs[0].paw.scale.x
  family.grow(g,1)
  check(mesh==pup.ears[0].mesh,"no rebuild on repeat age")
  for state in ["stand","sit","feed","pet","run","sleep","stand"]:
   for i in 120:
    pup.pose(g,1./60.,i/60.,3.2 if state=="run" else 0.,state,.3,0.,false)
   check(pup.head.global_transform.is_finite() and pup.ears[0].mesh==mesh,"pivots and mesh in "+state)
   if state=="run":continue
   for leg in pup.legs:
    check(absf(leg.paw.global_position.y-.031*k.height)<.001,"paw on floor in "+state)
  family.feeding=true
  check(family.touch(k,Vector3.ZERO).distance_to(pup.jaw.global_position)<.16*k.height,"food stays near jaw")
 check(k.root.scale.is_equal_approx(Vector3.ONE) and pup.head.scale.is_equal_approx(dog.head.scale),"adult proportions")
 g.day=1
 family.grow(g,1)
 check(pup.youth==1. and k.stage=="puppy" and is_equal_approx(k.height,.44),"restore younger save")
 print("Animal A1: ",passed," passed, ",bad," failed")
 quit(1 if bad else 0)
