extends SceneTree
class Field extends Node3D:
 var day=1
 var mins=700.
 var weather_amount=0.
 var yard_dog=Node3D.new()
 var fauna={"herd":[]}
 var wildlife={"village":preload("res://village_birds.gd").new()}
 var cam=Camera3D.new()
 func surface_height(_x,_z):return 0.

var g=Field.new()
var lod=preload("res://animal_bird_lod.gd").new()
var checked=0
var failures=0

func _initialize():run.call_deferred()
func check(ok,title):
 checked+=1
 if not ok:
  failures+=1
  printerr("FAIL ",title)

func triangles(node):
 return node.mesh.surface_get_array_index_len(0)/3

func count():
 var total=0
 var calls=0
 for r in g.wildlife.village.flock:
  var state=r.a9_bird
  for p in state.parts+[state.proxy]:
   if not p.is_visible_in_tree() or p.layers==0:continue
   calls+=1
   total+=triangles(p)
 return [calls,total]

func run():
 root.add_child(g)
 g.add_child(g.cam)
 g.add_child(g.yard_dog)
 var birds=g.wildlife.village
 birds.setup(g)
 var flock=birds.flock
 g.cam.position=Vector3(0,1,46)
 for i in flock.size():
  var r=flock[i]
  r.body.position=Vector3(i*1.5,r.feet,0.)
  r.torso.layers=3
  r.wait=60.
 lod.update({},360.)
 lod.update(g,360.)
 check(lod.far_count==20 and lod.shapes.size()==5,"far shapes reused")
 var low=count()
 for r in flock:
  var s=r.a9_bird
  check(s.far and s.proxy.is_visible_in_tree(),"one low surface")
  check(s.rig.get_bone_pose(2).basis.x.length()<.002,"perched wings fold")
  check(s.proxy.get_node(s.proxy.skeleton)==s.rig,"low skeleton resolves")
  check(r.body.visible and r.torso.visible and not r.wings[0].visible,"controller owns visibility")
  check(s.proxy.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES].size()==4*s.proxy.mesh.surface_get_array_len(0),"rigid weights")
 g.cam.position=Vector3(0,1,2)
 lod.update(g,360.)
 var full=count()
 print("20 perched birds, calls and triangles ",full," -> ",low)
 check(lod.far_count==0 and full[0]>=2*low[0] and full[1]>5*low[1],"perch savings")
 for r in flock:
  check(r.torso.layers==3 and r.legs.layers==1 and not r.a9_bird.proxy.visible,"near layers restored")
  r.wait=0.
 g.yard_dog.position=Vector3(70,0,70)
 for i in 36:birds.tick(g,1./60.,Vector3(0,0,13),i/60.)
 lod.update(g,10000.)
 full=count()
 g.cam.position=Vector3(0,1,80)
 lod.update(g,360.)
 low=count()
 print("20 flying birds, calls and triangles ",full," -> ",low)
 check(full[0]>=4*low[0] and full[1]>5*low[1],"flight savings")
 for r in flock:
  var s=r.a9_bird
  check(s.rig.get_bone_pose(2).is_equal_approx(r.wings[0].transform),"live wing motion")
  check(s.rig.get_bone_pose(1).is_equal_approx(r.legs.transform),"live legs")
  if r.neck:check(s.rig.get_bone_pose(5).is_equal_approx(r.neck.transform*r.neck.get_child(0).transform),"bill stays level")
  r.body.hide()
 lod.update(g,360.)
 check(lod.far_count==0 and count()==[0,0],"hidden flock has no ghosts")
 var bird=flock[0]
 bird.body.show()
 bird.body.position=Vector3.ZERO
 bird.wings[0].hide()
 bird.wings[1].hide()
 g.cam.position.z=5.
 lod.update(g,360.)
 check(bird.a9_bird.far,"46 px remains in far band")
 check(bird.a9_bird.rig.get_bone_pose(2).basis.x.length()<.002,"wing retracts on landing")
 g.cam.position.z=4.
 lod.update(g,360.)
 check(not bird.a9_bird.far,"57 px near")
 g.cam.position.z=5.
 lod.update(g,360.)
 check(not bird.a9_bird.far,"46 px remains in near band")
 g.cam.position.z=6.
 lod.update(g,360.)
 check(bird.a9_bird.far,"38 px far")
 lod.update(g,720.)
 check(not bird.a9_bird.far,"zoom switches back to full")
 print("Bird LOD ",checked-failures," passed, ",failures," failed")
 quit(1 if failures else 0)
