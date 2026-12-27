extends SceneTree
const Identity=preload("res://identity.gd")
const Anatomy=preload("res://anatomy.gd")
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.
var failures=0
func _initialize():run.call_deferred()
func check(ok,why):
 if not ok:
  printerr("FAIL ",why)
  failures+=1
func run():
 var g=Trial.new()
 root.add_child(g)
 var vertices=0
 for i in [0,2,3,4,13,14,16]:
  var p=Identity.preset(i)
  var m=g.person(Vector3(i,0,0),p.shirt,p.cloth,p.hair,p.female,0.,p)
  var rig=m.anatomy.rig
  var mesh=m.anatomy.surface.mesh
  var data=mesh.surface_get_arrays(0)
  var v=data[Mesh.ARRAY_VERTEX]
  var w=data[Mesh.ARRAY_WEIGHTS]
  var b=data[Mesh.ARRAY_BONES]
  var n=data[Mesh.ARRAY_NORMAL]
  check(v.size()>0 and w.size()==v.size()*4 and b.size()==w.size(),"skin streams")
  vertices+=v.size()
  for j in v.size():
   check(v[j].is_finite() and n[j].is_finite() and absf(n[j].length()-1.)<.002,"finite unit normal")
   check(absf(w[j*4]+w[j*4+1]+w[j*4+2]+w[j*4+3]-1.)<.0001,"normalised weights")
   for k in 4:check(b[j*4+k]>=0 and b[j*4+k]<rig.get_bone_count(),"bone index")
  for angle in [0.,.7,1.57,2.25]:
   for c in m.anatomy.chains:
    c.lower.rotation.x=angle
   var feet=m.feet.map(func(f):return f.global_position)
   var hands=m.hands.map(func(f):return f.global_position)
   Anatomy.sync(m,true)
   for c in m.anatomy.chains:
    var u=c.upper.transform
    var l=u*c.lower.transform
    check(rig.get_bone_pose(c.base).is_equal_approx(u),"upper frame")
    check(rig.get_bone_pose(c.base+2).is_equal_approx(l),"lower frame")
    var mid=rig.get_bone_pose(c.base+1)
    check(mid.origin.is_equal_approx(l.origin) and absf(mid.basis.determinant()-1.)<.001,"rigid bend frame")
   for j in 2:
    check(feet[j].is_equal_approx(m.feet[j].global_position),"unchanged foot")
    check(hands[j].is_equal_approx(m.hands[j].global_position),"unchanged hand")
  for j in m.anatomy.chains.size():
   var base=m.anatomy.chains[j].base
   var ring=[]
   for k in v.size():
    if b[k*4]==base and w[k*4+1]>.999:ring.append(v[k])
   if ring.is_empty():continue
   check(ring.size()==24,"joint centre ring")
   var skin=m.anatomy.surface.skin
   var x=rig.get_bone_pose(base+1)*skin.get_bind_pose(base+1)
   check(absf((x*ring[0]).distance_to(x*ring[12])-ring[0].distance_to(ring[12]))<.0001,"bend diameter preserved")
 print("H2: 7 identities, ",vertices," weighted vertices, four bend angles; failures ",failures)
 quit(int(failures>0))
