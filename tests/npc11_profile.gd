extends SceneTree
# Run unpaced on a graphical display with the H10, H11 or H12 pack and
# --disable-vsync --resolution 740x338 --audio-driver Dummy. Use a fresh
# HOME for every run. Keep render distance, sun, crowd and route matched.
# The game clock is held, with one 1/30 s school / crowd step per drawn
# frame. Wall time includes that work and rendering, not the rest of physics.
const DT=1./30.
const WARM=12
const COUNT=60
var g
var pouring=0
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()

func step(scene,k):
 var t=float(k)/COUNT
 if scene=="pull":
  var stall=g.cafe.stall
  g.cam.position=stall.point+Vector3(-.4+.42*t,1.58,-1.04)
  g.cam.look_at(stall.keeper.root.global_position+Vector3.UP*1.19)
  stall.tick(g,DT)
  if "pull" in stall and stall.pull and stall.pull.stream.visible:pouring+=1
 elif scene=="tea":
  g.cam.position=Vector3(-.4,2.12,9.+2.*t)
  g.cam.look_at(Vector3(-8.,1.37,8.5))
  g.walk_people(DT)
  g.finish_people(DT)
 else:
  g.cam.position=Vector3(-21.9-4.*t,3.5,-26.7)
  g.cam.look_at(Vector3(-24.,1.39,-37.85))
  g.school.tick(g,DT)
  g.finish_people(DT)
 g.distance_lod.select_meshes(g)

func capture(scene):
 var school=scene=="assembly"
 var origin=Vector3(-24.,.44,-31.) if school else Vector3(-4.17,0.,8.63)
 if scene=="pull":
  var stall=g.cafe.stall
  if not is_instance_valid(stall.shell):
   printerr("FAIL missing West Bazaar stall")
   quit(1)
   return
  origin=stall.point+Vector3(0.,0.,-2.7)
 origin.y=g.surface_height(origin.x,origin.z)
 g.leave_vehicle(origin)
 g.actor.position=origin
 g.pos=origin
 g.hero.root.hide()
 g.cam.fov=52.
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.mins=561.
 g.update_sky()
 if school:g.school.tick(g,DT)
 for k in range(-WARM,0):
  step(scene,k)
  await RenderingServer.frame_post_draw
 var count=0
 if school:
  for m in g.school.people.people:
   if m.root.is_visible_in_tree():count+=1
  if count<40 or g.school.stage!="Assembly":
   printerr("FAIL assembly roster ",count," ",g.school.stage)
   quit(1)
   return
 if "--still" in args and scene!="pull":
  root.get_texture().get_image().save_png(args[0].path_join(scene+".png"))
 var times=[]
 var draws=0.
 var prim=0.
 var n=4 if "--quick" in args else COUNT
 var start=Time.get_ticks_usec()
 var last=start
 for k in n:
  step(scene,k)
  await RenderingServer.frame_post_draw
  var stop=Time.get_ticks_usec()
  times.append((stop-last)*.001)
  last=stop
  draws+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
  prim+=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
 if draws<=0. or last<=start:
  printerr("FAIL renderer sample")
  quit(2)
  return
 if scene=="pull":
  print("Visible stream frames ",pouring)
  if not g.cafe.stall.keeper.root.is_visible_in_tree() or ("pull" in g.cafe.stall and pouring==0):
   printerr("FAIL stall animation")
   quit(1)
   return
  if "--still" in args:root.get_texture().get_image().save_png(args[0].path_join(scene+".png"))
 times.sort()
 print("BENCH ",JSON.stringify({"scene":scene,"school_roster":count,"n":n,"elapsed_us":last-start,
 "fps":n*1000000./(last-start),"mean_ms":(last-start)*.001/n,"p95_ms":times[ceili(.95*n)-1],
 "draws":draws/n,"primitives":prim/n,"static_mib":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.}))

func run():
 if DisplayServer.get_name()=="headless":
  printerr("Graphical display required")
  quit(1)
  return
 seed(4866)
 Engine.max_fps=0
 Engine.physics_ticks_per_second=30
 Engine.max_physics_steps_per_frame=1
 root.msaa_3d=Viewport.MSAA_DISABLED
 g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.phone=true
 lod.preferences={"mode":"smooth","scale":65,"distance":80,"shadows":false,"adaptive":false,"fps":false}
 root.disable_3d=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 Engine.max_fps=0
 root.disable_3d=false
 lod.web_budget(g,false)
 g.hud.hide()
 g.muted=true
 g.day=1
 g.game_time=12.
 g.water_clock=12.
 g.raining=false
 print("Display ",root.size," scale ",root.scaling_3d_scale," range ",g.cam.far," shadows ",g.sun.shadow_enabled)
 var scenes=["tea","assembly"]
 if "--with-pour" in args:scenes.append("pull")
 for scene in scenes:await capture(scene)
 quit()
