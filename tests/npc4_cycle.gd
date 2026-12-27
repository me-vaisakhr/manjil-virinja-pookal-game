extends SceneTree
# Check the actual bicycle, pedal solver and actor at both steering locks.
const Identity=preload("res://identity.gd")
class Trial extends "res://game.gd":
 func _ready():
  set_process(false)
  set_physics_process(false)

var faults={}
var samples=0
func check(ok,why):
 if not ok:faults[why]=true

func _initialize():run.call_deferred()
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 g.vehicles()
 g.mode="bike"
 g.bicycle.rotation.y=.76
 # Plain folded, bordered long, checked, printed, sari, trousers.
 for index in [11,0,1,3,2,7]:
  var p=Identity.preset(index)
  g.hero=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  var m=g.hero
  var original=m.profile.duplicate(true)
  var underlay=[m.legs[0].material_override,m.legs[1].material_override]
  var mesh
  var lo=1.
  var hi=-1.
  for steer in [-.42,.42]:
   g.fork.rotation.y=steer
   for k in 49:
    g.crank=k*TAU/48.
    g.pose(m,1./48.,3.,1)
    g.pedal_pose()
    g.finish_clothes(m)
    samples+=1
    for i in 2:
     var foot=m.feet[i].to_global(g.SOLE_ON_PEDAL)
     check(foot.distance_to(g.platforms[i].global_position)<.003,"pedal contact")
    if index==7:
     check(not m.has_wrap and not m.has("cycle_drape"),"trousers")
     continue
    var drape=m.cycle_drape
    if not mesh:mesh=drape.mesh
    check(drape.mesh==mesh and drape.visible and not m.wrap.visible,"reuse and visibility")
    check(drape.global_position.distance_to(m.hips.global_position)<.001,"seat anchor")
    var mat=drape.material_override
    check(mat.get_shader_parameter(&"border")==p.border,"preserved border")
    check(mat.get_shader_parameter(&"checks")== (p.bottom==2),"weave")
    check(mat.get_shader_parameter(&"tucked")==Identity.can_tuck(p),"tuck selection")
    var a=drape.to_local(m.knees[0].global_position)
    var b=drape.to_local(m.knees[1].global_position)
    check(a.distance_to(mat.get_shader_parameter(&"knee_l"))<.001,"first knee")
    check(b.distance_to(mat.get_shader_parameter(&"knee_r"))<.001,"second knee")
    var lift=mat.get_shader_parameter(&"lift")
    check(absf(lift)<=1. and absf(lift-clampf((b.y-a.y)/.125,-1.,1.))<.001,"fold response")
    lo=minf(lo,lift)
    hi=maxf(hi,lift)
   g.pose(m,1./48.,0.,0)
   g.finish_clothes(m)
   if index!=7:check(m.wrap.visible and not m.cycle_drape.visible,"dismount")
   for i in 2:check(m.legs[i].material_override==underlay[i],"restored leg material")
  if index!=7:check(lo<-.67 and hi>.67,"fold follows each raised knee")
  check(original==m.profile,"outfit changes during cycling")
  m.root.free()
 g.sight.shield.free()
 g.damage.effects.light.free()
 g.damage.effects.cloud.free()
 g.free()
 for why in faults:push_error(why)
 print("H4 cycle: ",samples," poses, ",faults.size()," failures")
 quit(0 if faults.is_empty() else 1)
