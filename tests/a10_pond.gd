extends SceneTree
# The brown-backed pond heron has a different skeleton from a little egret.
# Both its neck and skull must follow the strike at either level of detail.
class Field extends Node3D:
 var egret_flock=[]
 var cam=Camera3D.new()
 var wildlife=preload("res://wildlife.gd").new()
 func surface_height(_x,_z):return 0.

var errors=0
var checked=0
var lod=preload("res://animal_bird_lod.gd").new()
var g=Field.new()
func check(ok,label):
 checked+=1
 if not ok:
  printerr("FAIL ",label)
  errors+=1

func count():
 var draws=0
 var triangles=0
 for b in g.egret_flock:
  var s=b.a9_bird
  for p in s.parts+[s.proxy]:
   if p.layers==0 or not p.is_visible_in_tree():continue
   draws+=1
   triangles+=p.mesh.surface_get_array_index_len(0)/3
 return [draws,triangles]

func _initialize():run.call_deferred()

func run():
 root.add_child(g)
 g.add_child(g.cam)
 for i in 11:
  g.wildlife._pond(g,Vector3(i*.4,0.,0.),.4*i,i)
  g.egret_flock[i].torso.layers=3
 var art=g.wildlife.pond
 g.cam.position=Vector3(0.,1.,22.)
 lod.update(g,360.)
 var far=count()
 check(lod.far_count==11 and far[0]==11 and lod.shapes.size()==1,"one shared mesh and one draw per heron")
 for b in g.egret_flock:
  var s=b.a9_bird
  check(s.proxy.layers==3 and s.proxy.get_node(s.proxy.skeleton)==s.rig,"render mask and skeleton")
  for dip in [0.,.5,1.]:
   art.pose(b,dip,0.,.48)
   lod.update(g,360.)
   var endpoint=s.rig.get_bone_pose(4)*Vector3(0.,.18,-.136)
   check(endpoint.distance_to(b.head.position)<.0001,"neck connects to skull during strike")
   check(s.rig.get_bone_pose(5).is_equal_approx(b.head.transform),"bill angle during strike")
  for w in b.wings:w.show()
  art.pose(b,0.,1.,0.)
  art.flap(b,.2,.3)
  lod.update(g,360.)
  check(s.rig.get_bone_pose(2).is_equal_approx(b.wings[0].transform),"wrist tracks flight")
  check((s.rig.get_bone_pose(4)*Vector3(0.,.18,-.136)).distance_to(b.head.position)<.0001,"tuck")
 var airborne=count()
 g.cam.position.z=6.
 lod.update(g,360.)
 check(lod.far_count==11,"hold low detail near threshold")
 g.cam.position.z=5.
 lod.update(g,360.)
 var flight=count()
 check(lod.far_count==0 and flight[0]==66 and airborne[0]==11,"full flight restored")
 for b in g.egret_flock:
  check(b.torso.layers==3 and not b.a9_bird.proxy.visible,"restore original mask")
  for w in b.wings:w.hide()
  art.pose(b,0.,0.,0.)
 g.cam.position.z=6.
 lod.update(g,360.)
 var close=count()
 check(lod.far_count==0 and close[0]==44 and close[1]>far[1]*5,"hold high detail and return to rest")
 g.cam.position.z=22.
 lod.update(g,360.)
 check(count()==far and g.egret_flock[3].a9_bird.rig.get_bone_pose(2).basis.x.length()<.002,"fold after landing")
 for b in g.egret_flock:b.body.hide()
 lod.update(g,360.)
 check(count()==[0,0],"no proxies after nightfall")
 print("Pond herons, draws and triangles at rest ",close," -> ",far," and in flight ",flight," -> ",airborne)
 print("Pond herons ",checked-errors," passed, ",errors," failed")
 quit(int(errors>0))
