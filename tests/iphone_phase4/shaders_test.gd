# Headless lifetime and resource checks. WebGL timings come from the phone.
extends SceneTree

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 var camera=g.cam
 var before=camera.get_child_count()
 var view=camera.global_transform
 var plot=g.floodbeds[0]
 var bed=plot.material_override
 var mesh=plot.mesh
 var expected=OS.get_cmdline_user_args().has("--lab-shaders") and g.distance_lod.iphone_start
 var ok=g._lab_field_sample(3.)==null and bed.shader==g.water_mat.shader
 paused=true
 for distance in [3.,5.,8.,12.,18.,32.]:
  var sample=g._lab_field_sample(distance)
  if not expected or distance>8.:
   ok=ok and sample==null
   continue
  if not sample:
   ok=false
   continue
  ok=ok and sample.get_parent()==camera and camera.get_child_count()==before+1
  ok=ok and camera.is_position_in_frustum(sample.global_position)
  ok=ok and sample.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if distance==3.:ok=ok and sample.material_override==bed and sample.mesh==mesh
  if distance==5.:ok=ok and sample.material_override==g.bund_shader
  if distance==8.:
   ok=ok and sample.material_override==g.grass_shader and sample.multimesh.instance_count==1
   ok=ok and sample.multimesh.use_colors and sample.multimesh.mesh==g.paddy.crops[0]
  sample.free()
  ok=ok and camera.get_child_count()==before
 ok=ok and camera.global_transform==view and plot.material_override==bed and plot.mesh==mesh
 paused=false
 print("Field sample checks ",ok," enabled ",expected)
 g.free()
 quit(0 if ok else 1)
