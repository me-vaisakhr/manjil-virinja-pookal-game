# Exercise real startup materials, a collision and the phone trace. Headless
# Godot cannot measure shader link timing or reproduce an iOS GPU reset.
extends SceneTree
class Sink:
 var row
 func sample(payload):row=JSON.parse_string(payload)

func _initialize():run.call_deferred()

func run():
 root.size=Vector2i(725,331)
 var args=OS.get_cmdline_user_args()
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 var ready=g.distance_lod.iphone_start and args.has("--lab-shader")
 var guard=g.distance_lod.iphone_start and args.has("--lab-guard")
 var ok=g._lab_ride_materials().is_empty()
 paused=true
 var camera=g.cam
 var before=camera.get_child_count()
 var view=camera.global_transform
 var mats=g._lab_ride_materials()
 ok=ok and mats.size()==((2 if guard else 4) if ready else 0)
 if ready:
  ok=ok and mats[0].shader==preload("res://cycling_mundu.gdshader")
  ok=ok and mats[1].cull_mode==BaseMaterial3D.CULL_DISABLED
  ok=ok and g.river_life.reeds.shader and g.river_life.lilies.shader
  if not guard:
   ok=ok and mats[2].shader==preload("res://crumple.gd").SKIN
   ok=ok and mats[3].shader==preload("res://crumple.gd").SCUFF
 # The dummy renderer never signals post-draw. Drive the warm-up one
 # draw at a time and check the actual sample and light before each step.
 if ready:advance_draws.call_deferred(camera,before,mats)
 await g._lab_prime_rides()
 ok=ok and frames_ok and camera.get_child_count()==before and view.is_equal_approx(camera.global_transform)
 var sink=Sink.new()
 g.lab_trace.output=sink
 g.lab_trace.frames=5
 g.lab_trace.elapsed=270000
 g.lab_trace._send("window")
 ok=ok and sink.row.mode=="foot" and not sink.row.bikeDamage
 ok=ok and sink.row.bikeMapDirect==0 and sink.row.bikeMapDraws==0 and sink.row.bikeMapReuse==0
 ok=ok and absf(sink.row.viewDistance-g.view_dist)<.006
 var bike=g.bicycle.get_node("Bike")
 ok=g.damage.hit(g,"bike","bike",bike,5.,0.,"Obstacle") and ok
 g.damage.tick(g,.05,false)
 g.lab_trace._send("window")
 ok=ok and sink.row.lastHit=="bike" and sink.row.bikeDamage and sink.row.damagePanels==1
 ok=ok and sink.row.dentGrids==(0 if guard else 1)
 g.damage.repair(g,"bike")
 g.lab_trace._send("window")
 ok=ok and not sink.row.bikeDamage and sink.row.damagePanels==0 and sink.row.dentGrids==0
 print("Ride warmup=",ready," guard=",guard," passed=",ok)
 paused=false
 g.free()
 quit(0 if ok else 1)

var frames_ok=true
func advance_draws(camera,before,mats):
 for i in (mats.size()*2+2):
  var sample=camera.get_child(before)
  frames_ok=frames_ok and camera.is_position_in_frustum(sample.global_position)
  if i<mats.size()*2:
   var lamp=camera.get_child(before+1)
   frames_ok=frames_ok and lamp.visible==(i>=mats.size()) and not lamp.shadow_enabled
   var mat=sample.material_override
   var expected=mats[i%mats.size()]
   if expected is ShaderMaterial:frames_ok=frames_ok and mat.shader==expected.shader
   else:frames_ok=frames_ok and mat is StandardMaterial3D
  else:frames_ok=frames_ok and camera.get_child_count()==before+1
  RenderingServer.frame_post_draw.emit()
