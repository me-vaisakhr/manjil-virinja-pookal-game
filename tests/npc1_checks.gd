extends SceneTree
const Portrait=preload("res://portrait.gd")
const Identity=preload("res://identity.gd")
const Hair=preload("res://hair14.gd")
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
 var scale_sum=0.
 var prior=[]
 for i in [0,2,4,13,14,16]:
  var p=Identity.preset(i)
  var m=g.person(Vector3(i,0,0),p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  var face=m.head.get_node("Portrait")
  var hair=m.head.get_node("Hair")
  check(face.scale.is_equal_approx(Portrait.proportions(p)),"portrait scale")
  check(face.position.is_equal_approx(Portrait.mount(p)),"portrait offset")
  check(hair.scale.is_equal_approx(face.scale) and hair.position.is_equal_approx(face.position),"hair follows face")
  check(m.head.position.is_equal_approx(Vector3.UP*1.429) and m.head.scale.is_equal_approx(Vector3.ONE),"neck pivot unchanged")
  var top=Portrait.point(m,Vector3(0,.323,0))
  var chin=Portrait.point(m,Vector3(0,-.024,0))
  var ratio=top.distance_to(chin)/(1.75*m.root.scale.x)
  check(ratio>=.15 and ratio<=.19,"head-to-height ratio")
  if p.child:check(face.scale.y>.80,"larger child cranium")
  else:check(face.scale.y<.8,"smaller adult cranium")
  scale_sum+=ratio
  # Gaze motion is bounded by the corneal track and follows its surface.
  for joy in [Vector2(-1,0),Vector2(1,0),Vector2(0,1),Vector2(0,-1)]:
   Portrait.animate(m,0.,joy,.2,.1,0.)
   for e in m.face_anim.pupils:
    var a=e[0].position
    var q=e[1]
    var expected=Portrait._front(p,a.x,a.y).z-Portrait._front(p,q.x,q.y).z
    check(absf(a.z-q.z-expected)<.00001,"iris stays on sculpted surface")
  g.pose(m,1./60.,0.)
  var feet=m.feet.map(func(f):return f.global_position)
  m.gaze_target=face.to_global(Vector3(.5,.15,-1.))
  m.gaze_ttl=.18
  m.gaze_weight=1.
  g.small_motion(m,1./60.,true,false,true)
  var eye=m.face_anim.pupils[0]
  check(eye[0].position.x>eye[1].x,"pupil follows real world target")
  for k in 20:
   g.pose(m,1./60.,0.)
   g.small_motion(m,1./60.,false,false,true)
  check(not m.has("gaze_target"),"gaze expires")
  for k in 2:check(m.feet[k].global_position.distance_to(feet[k])<.012,"idle contact retained")
  var colours=face.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  check(colours.size()>3000,"skull colour stream retained")
  check(face.mesh.get_aabb().size.is_finite(),"finite mesh")
  prior.append(face)
 var crew=preload("res://beat_cast.gd").new()
 crew.build(g)
 var cap=crew.officer.head.get_node("PeakedCap")
 var face=crew.officer.head.get_node("Portrait")
 check(cap.scale.is_equal_approx(face.scale) and cap.position.is_equal_approx(face.position),"police cap retargeted")
 print("NPC proportions, gaze, attachments: 6 identities; average head/height ",scale_sum/6.,"; failures ",failures)
 quit(int(failures>0))
