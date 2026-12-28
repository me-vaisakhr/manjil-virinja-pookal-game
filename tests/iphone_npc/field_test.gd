# The headless renderer can check the sample, but only WebGL can check links.
extends SceneTree

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 var camera=g.cam
 var before=camera.get_child_count()
 var expected=g.distance_lod.iphone_start and OS.get_cmdline_user_args().has("--lab-field-sun")
 var ok=g._lab_field_sample()==null
 paused=true
 var sample=g._lab_field_sample()
 ok=ok and (sample!=null)==expected
 if sample:
  var plant=sample.get_child(0)
  var bank=sample.get_child(1)
  ok=ok and sample.get_parent()==camera and camera.get_child_count()==before+1
  for obj in [plant,bank]:
   ok=ok and camera.is_position_in_frustum(obj.global_position)
   ok=ok and obj.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  ok=ok and plant.material_override==g.grass_shader and bank.material_override==g.bund_shader
  ok=ok and plant.multimesh.instance_count==1 and plant.multimesh.use_colors
  ok=ok and plant.multimesh.mesh==g.paddy.crops[0]
  sample.free()
 ok=ok and camera.get_child_count()==before
 paused=false
 print("Field sample enabled=",expected," passed=",ok)
 g.free()
 quit(0 if ok else 1)
