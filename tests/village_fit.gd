extends SceneTree
# Check the reference frames sent to the wrap shader. Use the companion
# replay to inspect the actual silhouette in a rendered viewport.
const Identity=preload("res://identity.gd")
const Portrait=preload("res://portrait.gd")
const DT=1./48.
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 var hero
 func surface_height(_x,_z):return 0.
var faults={}
var poses=0
func _initialize():run.call_deferred()
func check(ok,why):
 if not ok:faults[why]=true

func turn(m):
 var face=m.head.get_node("Portrait")
 for yaw in [-1.,0.,1.]:
  for pitch in [-.36,0.,.39]:
   m.head.rotation=Vector3(pitch,yaw,.065)
   var nape=m.body.to_local(Portrait.point(m,Vector3(0.,.04,.031)))
   check(nape.y>1.432 and nape.y<1.49,"skull seated on the neck")
   check(Vector2(nape.x,nape.z).length()<.056,"head turn centred over neck")
   var hair=m.head.get_node_or_null("Hair")
   if hair:check(face.transform.is_equal_approx(hair.transform),"hair and head aligned")
 m.head.rotation=Vector3.ZERO

func fit(g,m):
 var bench=preload("res://commons.gd").new()
 var mat=m.wrap.mesh.surface_get_material(0)
 for i in 49:
  var w=absf(sin(i*PI/48.))
  g.pose(m,DT,0.)
  bench._lower(g,m,w,m.root.to_global(Vector3(0.,lerpf(.758,.52,w),0.)))
  m.hips.rotation.y=.33*sin(i*TAU/48.)
  g.finish_clothes(m)
  if i==0:continue
  var belt=mat.get_shader_parameter("waist_basis")
  check((m.hips.basis*belt).is_equal_approx(Basis.IDENTITY),"top edge remains in shirt frame")
  if m.lap_mix>.001:
   var lap=mat.get_shader_parameter("lap_frame")
   for j in 2:
    var knee=mat.get_shader_parameter("kl" if j==0 else "kr")
    var offset=m.root.to_local(m.knees[j].global_position)-m.root.to_local(m.hips.global_position)
    check((lap*knee).distance_to(offset)<.00002,"lap follows knees on descent and ascent")
  poses+=1

func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 for id in [0,1,3,4,11,13,16]:
  var p=Identity.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  g.hero=m
  turn(m)
  if Identity.can_tuck(p):fit(g,m)
 check(poses>=96,"multiple wrap variants exercised")
 for item in faults:printerr("FAIL ",item)
 print("Village fit, 63 turns and ",poses," seating poses, ",faults.size()," failures")
 g.free()
 quit(int(not faults.is_empty()))
