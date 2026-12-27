extends SceneTree
# Exercise the actual garment meshes, user-selected outfits and game poses.
const Identity=preload("res://identity.gd")
const Tailor=preload("res://tailor.gd")
const Rig=preload("res://village_rig.gd")
class Trial extends "res://cast.gd":
 var mins=565.
 func surface_height(_x,_z):return 0.
var failures=0
var pinned=0
var panels=0
var sweep=1.
var rate_error=0.

func check(ok,why):
 if not ok:
  failures+=1
  if failures<15:printerr("FAIL ",why)

func _initialize():run.call_deferred()

func inspect_shape(node,cotton):
 var arrays=node.mesh.surface_get_arrays(0)
 var vertices=arrays[Mesh.ARRAY_VERTEX]
 var poses=node.mesh.surface_get_blend_shape_arrays(0)
 check(poses.size()==(2 if cotton else 6),"pose count")
 var contact=0
 var travel=0.
 for j in poses.size():
  var pose=poses[j][Mesh.ARRAY_VERTEX]
  var normals=poses[j][Mesh.ARRAY_NORMAL]
  for i in vertices.size():
   var v=vertices[i]
   var shift=v.distance_to(pose[i])
   check(pose[i].is_finite() and normals[i].is_finite(),"finite vertices and normals")
   if v.y>=1.27 or (cotton and (v.y<.95 or absf(v.x)<.019)):
    check(shift<.0001,"fixed shoulder, placket and waist")
    contact+=1
   if j==0:travel=maxf(travel,shift if cotton else absf(v.x-pose[i].x))
 check(contact>100,"pinned vertices sampled")
 pinned+=contact
 if cotton:
  check(travel>.005 and travel<.02,"bounded side seam tension")
 else:
  panels+=1
  sweep=minf(sweep,travel*.32)
  check(travel*.32>.14 and travel*.32<.3,"lateral excursion of hem")

func gust(m,hz):
 m.breeze=Vector3.ZERO
 Tailor.animate(m,0.,0.)
 m.breeze=Vector3(.85,0.,.48)
 for i in range(1,hz+1):
  m.lap_mix=0.
  Tailor.animate(m,float(i)/hz,0.)
  if i==1:check(m.floating_cloth[0].get_blend_shape_value(0)<.065,"damped gust onset")
  for node in m.floating_cloth:
   var total=0.
   for j in 6:
    var value=node.get_blend_shape_value(j)
    check(value>=0.,"no negative weights")
    total+=value
   check(total<=1.0001,"normalised pose budget")
 return m.drape_motion[0][0]

func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=493
 for id in [2,5,6,10,13,14,11]:
  var p=Identity.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  if id==11:
   check(not m.has("cotton_pull"),"no shirt deform on vest")
   m.root.free()
   continue
  inspect_shape(m.bodice,true)
  m.arms[0].rotation.x=.36
  m.arms[1].rotation.x=-.36
  Tailor.animate(m,0.,.7)
  check(m.bodice.get_blend_shape_value(0)>.65,"cotton follows arm swing")
  m.arms[0].rotation.x=-.36
  m.arms[1].rotation.x=.36
  Tailor.animate(m,0.,.7)
  check(m.bodice.get_blend_shape_value(1)>.65 and m.bodice.get_blend_shape_value(0)==0.,"alternate shoulder pull")
  if p.sari or p.dupatta:
   check(m.floating_cloth.size()==(1 if p.sari else 2),"separate free ends")
   for panel in m.floating_cloth:inspect_shape(panel,false)
   var copy=Rig.clone(g,m)
   var a=gust(m,30)
   check(copy.drape_motion[0][0].x!=a.x,"independent spring state")
   var b=gust(copy,60)
   rate_error=maxf(rate_error,a.distance_to(b))
   check(a.distance_to(b)<.08,"30 and 60 Hz gusts agree")
   check(a.x>.64,"crosswind reaches garment")
   if not p.sari:check(absf(m.drape_motion[1][0].z-a.z)>.01,"staggered scarf response")
   m.breeze=Vector3.LEFT
   Tailor.animate(m,1.+1./60.,0.)
   check(m.drape_motion[0][0].x>.4,"no instant reversal in a gust")
   for i in range(2,31):Tailor.animate(m,1.+i/60.,0.)
   check(m.drape_motion[0][0].x<-.65,"wind changes sides")
   m.breeze=Vector3.ZERO
   for i in range(1,61):Tailor.animate(m,1.5+i/60.,0.)
   check(m.drape_motion[0][0].length()<.005,"settled in still air")
   m.lap_mix=1.
   m.breeze=Vector3.LEFT
   Tailor.animate(m,3.,.65)
   for panel in m.floating_cloth:
    for j in 6:check(is_equal_approx(panel.get_blend_shape_value(j),float(j==3)),"seated pose replaces gust")
   copy.root.free()
  m.root.free()
 print("NPC4 tailor ",panels," free ends, ",pinned," stationary vertex checks, minimum sweep ",snappedf(sweep,.001),"m, 30/60 Hz deviation ",snappedf(rate_error,.0001),", ",failures," failures")
 g.free()
 quit(int(failures>0))
