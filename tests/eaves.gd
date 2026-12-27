# godot --headless --script tests/eaves.gd
extends SceneTree
const Eaves=preload("res://eaves.gd")
var errors=0
class Street extends Node3D:
 var water_mat=ShaderMaterial.new()
 var actor=Node3D.new()
 var cam=Camera3D.new()
 var monsoon={"roof_flow":0.}
 var VILLAGE_PLAN=[[-9,5,1,2,"CHAYA"],[-11,23,1,3,"HOME"]]
 var house_sites=[Vector3(-9.,0.,5.),Vector3(-11.,0.,23.)]
 var households={"near":[]}
 var frontages=[{"eave_y":6.017}]
 var atmosphere={"sun_axis":Vector3.UP}
 func _init():
  water_mat.shader=Shader.new()
  water_mat.shader.code="shader_type spatial; uniform int water_detail=2;"
  add_child(actor)
  add_child(cam)
  actor.position=Vector3(-6.,0.,23.)
  cam.position=Vector3(-4.1,1.76,18.1)
 func surface_height(x,z):
  return x*.03+z*.002

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  errors+=1
  push_error(label)
func _initialize():run.call_deferred()
func run():
 var g=Street.new()
 root.add_child(g)
 var e=Eaves.new()
 g.cam.look_at(Vector3(-7.12,1.76,21.75))
 e.prime(g)
 e.finish_prime()
 check(e.batch.visible_instance_count==0,"Warm-up leaves dry eaves clear")
 g.monsoon.roof_flow=1.
 for tier in [2,1,0]:
  g.water_mat.set_shader_parameter("water_detail",tier)
  e.tick(g,.016)
  check(e.placed>8 and e.placed<=Eaves.LIMITS[tier],"Eave budget "+str(tier))
  var lip=0
  var ground=true
  for at in e.cache:
   var source=e.cache[at]
   if absf(at.x+6.884)<.001 and absf(at.y-3.114)<.001:lip+=1
   var bottom=at+source[0].basis.z*(.055+.105*source[1].b)-source[0].basis.y
   ground=ground and absf(bottom.y-g.surface_height(bottom.x,bottom.z)-.012)<.001
  check(lip>=9 and ground,"Pan noses line up and splashes follow the grade")
  await process_frame
 g.actor.position=Vector3(70.,0.,23.)
 e.tick(g,.016)
 check(e.placed==0 and e.cache.is_empty(),"No lingering streams away from the houses")
 g.households.near=[{"frame":Transform3D(Basis.IDENTITY,Vector3(98.,.245,4.)),"index":1000}]
 g.actor.position=Vector3(98.,0.,8.)
 e.tick(g,.016)
 var upper=true
 for at in e.cache:upper=upper and absf(at.y-5.986)<.001
 check(upper and e.placed>10,"Two-storey regional homes drain from the high roof")
 g.actor.position=Vector3(-4.,0.,5.)
 e.tick(g,.016)
 check(e.placed>10,"Relocating to the tea shop restores the draw")
 g.monsoon.roof_flow=0.
 e.tick(g,.016)
 check(e.placed==0 and e.batch.visible_instance_count==0,"Dry weather clears the draw")
 g.free()
 quit(1 if errors else 0)
