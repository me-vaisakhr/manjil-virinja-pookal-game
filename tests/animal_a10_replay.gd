extends SceneTree
# Run this same external script against both web packs. The walk uses the
# regular game and input loop. Close shots isolate one real actor at a time.
const FRAMES={"walk":84,"dog":72,"cat":120,"egret":96}
const DT=1./24.
var args=OS.get_cmdline_user_args()
var g
var actors
var flock
var dog
var out
var center
var bench
var compact
var start_pos
var walk_end

func _initialize():run.call_deferred()

func ground(x,z):
 return Vector3(x,g.surface_height(x,z),z)

func forward(pressed):
 var event=InputEventKey.new()
 event.keycode=KEY_W
 event.physical_keycode=KEY_W
 event.pressed=pressed
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func prepare_walk():
 g.intro_pending=false
 g.check_old_position=false
 if g.arrival.active:g.arrival.cancel(g)
 g.day=1
 g.mins=840.
 g.leave_vehicle(ground(3.1,10.55))
 g.yaw=-1.59
 g.pitch=.19
 start_pos=g.actor.position
 g.update_sky()
 g.update_camera(1.)
 g.set_physics_process(true)
 g.set_process(true)
 forward(true)

func setup(s):
 if s=="walk":
  prepare_walk()
  return
 g.hero.root.hide()
 g.game_time=12.
 g.water_clock=12.
 g.day=1
 g.mins={"dog":928.,"egret":850.,"cat":875.}[s]
 g.update_sky()
 g.rain.emitting=false
 g.rain.hide()
 g.fauna.herd=[]
 g.wildlife.village.flock=[]
 for r in actors:r.root.hide()
 for b in flock:b.body.hide()
 dog.root.hide()
 g.fish=0
 g.fruit=0
 g.canine.position=ground(-17.,20.)
 dog.root.position=g.canine.position
 center=ground(4.75,10.66)
 g.cam.fov=37.
 g.pos=ground(1.,-4.)
 g.actor.position=g.pos
 match s:
  "dog":
   dog.root.show()
   g.canine.position=center
   dog.root.position=center
   dog.root.rotation.y=.52
   g.raining=true
   g.weather_amount=.95
   for i in 60:dog.pose(g,DT,9.5+i*DT,0.,"stand",.1,0.,false)
   g.raining=false
   g.weather_amount=0.
  "cat":
   var r=actors[0]
   r.root.position=center
   r.root.rotation.y=.43
   r.root.show()
   r.target=center
   r.timer=20.
   for key in ["speed","walk","turn","nap","alarm","calm","chew","look","stride","update","graze"]:
    r[key]=0.
   r.clock=.84
   r.erase("needs")
   var n=g.fauna.routines.state(g,r)
   n.fatigue=.12
   n.hunger=.26
   g.fauna.herd.append(r)
   g.fauna.pose(g,r,0.)
  "egret":
   center=ground(8.8,9.85)
   var b=flock[8]
   b.wire=false
   b.flight=0.
   b.wait=20.
   b.phase=0.
   b.erase("hunger")
   b.erase("hunt")
   b.alarm_in=-1.
   b.sheltered=false
   b.body.position=center+Vector3.UP*(b.feet-.003)
   b.body.rotation=Vector3.ZERO
   b.body.show()
   for wing in b.wings:wing.hide()
   b.torso.rotation=Vector3.ZERO
   g.wildlife.village.flock.append(b)

func step(s,i):
 if s=="walk":
  if i==FRAMES.walk-12:
   forward(false)
   walk_end=g.actor.position
  return
 var u=smoothstep(0.,1.,float(i)/(FRAMES[s]-1))
 g.game_time=12.+i*DT
 g.water_clock=g.game_time
 var eye=Vector3.ZERO
 var aim=Vector3.ZERO
 match s:
  "dog":
   dog.pose(g,DT,g.game_time,0.,"stand",.1,0.,false)
   eye=Vector3(-1.81+.18*u,.69+.03*u,-1.06-.19*u)
   aim=Vector3(-.035,.511,-.08)
  "cat":
   g.fauna.update(g,actors[0],DT)
   g.fauna.pose(g,actors[0],DT)
   eye=Vector3(-.88+.17*u,.29+.04*u,-.55-.15*u)
   aim=Vector3(0.,.23,-.045)
  "egret":
   g.wildlife.village.tick(g,DT,g.pos,g.game_time)
   eye=Vector3(-1.46+.07*u,.51+.027*u,-.32-.14*u)
   aim=Vector3(0.,.416,-.13)
 g.cam.position=center+eye
 g.cam.look_at(center+aim)
 g.distance_lod.select_meshes(g)
 g.contact_light.update(g)
 if not compact:g.cinema.focus.show_at(g,eye.distance_to(aim))

func sample(s):
 var times=[]
 var draws=0.
 var tris=0.
 var frames=FRAMES[s]
 root.disable_3d=false
 var stamp=0
 for i in frames:
  step(s,i)
  await RenderingServer.frame_post_draw
  var now=Time.get_ticks_usec()
  if i>=12:
   times.append((now-stamp)*.001)
   draws+=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
   tris+=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
  stamp=now
 print("BENCH ",JSON.stringify({"scene":s,"ms":times,"fps":1000.*times.size()/times.reduce(func(a,b):return a+b),"draws":draws/times.size(),"primitives":tris/times.size(),"scale":root.scaling_3d_scale,"size":str(root.size)}))

func run():
 seed(19860421)
 out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
 bench="--bench" in args
 compact=bench or "--compact" in args
 root.disable_3d=true
 root.msaa_3d=Viewport.MSAA_DISABLED
 root.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.phone=compact
 lod.preferences={"mode":"smooth" if compact else "high","scale":100,"distance":70,"shadows":not compact,"adaptive":false,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 Engine.physics_ticks_per_second=24
 Engine.max_physics_steps_per_frame=1
 Engine.max_fps=0
 g.muted=true
 g.hud.hide()
 g.leave_vehicle(ground(2.,12.))
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 lod.web_budget(g,false)
 g.atmosphere.set_compact(compact)
 g.sun.shadow_enabled=not compact
 g.sun.directional_shadow_max_distance=14.
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 g.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 root.scaling_3d_scale=.65 if bench else 1.
 actors=g.fauna.herd.duplicate()
 flock=g.wildlife.village.flock.duplicate()
 dog=g.village_dog.rig
 await physics_frame
 await physics_frame
 for s in FRAMES:
  if not s in args:continue
  setup(s)
  if bench:
   await sample(s)
  else:
   var film="--film" in args
   for i in FRAMES[s]:
    var capture=film or i%12==0 or i==FRAMES[s]-1
    root.disable_3d=not capture
    step(s,i)
    if not capture and s!="walk":continue
    if i==0 and s!="walk":await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    if not capture:continue
    var im=root.get_texture().get_image()
    var name=out.path_join("%s-%03d"%[s,i])
    if film:im.save_jpg(name+".jpg",.975)
    if i%6==0 or i==FRAMES[s]-1:im.save_png(name+".png")
   print("Captured ",s)
  if s=="walk":
   g.set_physics_process(false)
   g.set_process(false)
   print("Walk ",start_pos," to ",walk_end," stopped at ",g.actor.position)
   if start_pos.distance_to(walk_end)<1. or walk_end.distance_to(g.actor.position)>.35:
    printerr("FAIL walk input or key release")
    quit(1)
    return
 if not compact:g.cinema.focus.clear()
 quit()
