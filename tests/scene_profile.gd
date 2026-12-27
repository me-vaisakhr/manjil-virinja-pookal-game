# Run with a graphical display and an unpacked web PCK. Example from the repo root
# godot --audio-driver Dummy --disable-vsync --resolution 740x338 --main-pack /tmp/mobile.pck --script "$PWD/tests/scene_profile.gd" -- --stream-terrain --phone
# For desktop Auto, remove --phone and use --resolution 960x540.
# Use a fresh HOME so player saves cannot change the scene.
#
# This is an isolated native Compatibility render test. It exercises the actual
# web shaders, camera and visibility budgets without measuring browser overhead,
# touch input, simulation ticks or the cost of streaming the optional fleet.
extends SceneTree

const TIMES = [390., 725., 959., 1439.] # dawn, midday, storm, moonlight
const SAMPLES = 24

func _initialize():
 run.call_deferred()

func run():
 if DisplayServer.get_name()=="headless":
  printerr("Run this check with an active 3D display.")
  quit(1)
  return
 var phone=OS.get_cmdline_user_args().has("--phone")
 Engine.physics_ticks_per_second=30
 Engine.max_physics_steps_per_frame=2
 root.msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 var g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 if not lod.has_method("sample"):
  printerr("Use --main-pack with the web build.")
  quit(1)
  return
 lod.web=true
 lod.phone=phone
 if phone:
  lod.preferences={"mode":"smooth","scale":65,"distance":80,"shadows":false,"adaptive":true,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 lod.web_budget(g,false)
 g.hud.hide()
 g.day=1
 g.cam.position=Vector3(16,4.5,9)
 g.cam.look_at(Vector3(48,6,-5))
 lod.select_meshes(g)
 print("View ",root.size," 3D scale ",root.scaling_3d_scale," range ",g.cam.far," shadows ",g.sun.shadow_enabled)
 for minute in TIMES:
  g.mins=minute
  g.update_sky()
  if g.get("contact_light"):g.contact_light.update(g)
  for warmup in 6:await RenderingServer.frame_post_draw
  var start=Time.get_ticks_usec()
  var times=[]
  for i in SAMPLES:
   await RenderingServer.frame_post_draw
   var stop=Time.get_ticks_usec()
   times.append((stop-start)*.001)
   start=stop
  times.sort()
  var draws=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
  if draws<=0 or not is_finite(g.sun.light_energy) or not is_finite(g.env.ambient_light_energy):
   printerr("Invalid render sample at minute ",minute)
   quit(1)
   return
  print(JSON.stringify({
   "minute":minute,"phone":phone,"n":times.size(),
   "median_ms":(times[SAMPLES/2-1]+times[SAMPLES/2])*.5,
   "p95_ms":times[ceili(SAMPLES*.95)-1],"max_ms":times[-1],
   "draws":draws,"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
   "static_mib":memory_mib(Performance.MEMORY_STATIC),
   "render_mib":memory_mib(Performance.RENDER_VIDEO_MEM_USED)
  }))
 quit()

func memory_mib(metric):
 var bytes=Performance.get_monitor(metric)
 return bytes/1048576. if bytes>0. else null
