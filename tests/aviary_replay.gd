extends SceneTree
# Same starting poses, lenses, time and animal clocks in the two packs.
# In the director shots the recorded subject depth drives the optional lens.
const SHOTS=["profile","wader","pigeon","myna","crow","koel","egret","flight","cat"]
const KINDS={"profile":3,"wader":2,"pigeon":3,"crow":0,"myna":1,"koel":4,"egret":2,"flight":3}
const DT=1./24.
var args=OS.get_cmdline_user_args()
var g
var actors
var flock
var dog
var out
var center

var revised
var compact
var bench
var focus

func _initialize():run.call_deferred()

func ground(x,z):
 return Vector3(x,g.surface_height(x,z),z)

func pose(r,at,angle):
 r.root.position=at
 r.root.rotation.y=angle
 r.root.show()
 r.target=at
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

func settle(b,at,angle):
 b.wire=false
 b.flight=0.
 b.wait=15.
 b.body.position=at+Vector3.UP*(b.feet-.003)
 b.body.rotation=Vector3(0.,angle,0.)
 b.body.show()
 for wing in b.wings:wing.hide()
 b.torso.rotation=Vector3.ZERO
 g.wildlife.village.flock.append(b)

func setup(s):
 g.game_time=12.
 g.water_clock=12.
 g.day=1
 g.mins=875. if s=="cat" else 850.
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
 if s=="cat":
  pose(actors[0],center,.32)
 else:
  center=ground(4.34,10.62)
  var r=flock[KINDS[s]*4]
  settle(r,center,.32 if s=="pigeon" else .18)
  if s=="profile":
   r.body.rotation.y=-.085
  if s=="wader":
   r.launch=0.
   r.start=r.body.position
   r.finish=r.start+Vector3.FORWARD*10.
   r.bend=Vector3.ZERO
   r.body.rotation.y=0.
   r.span=3.38
   r.arc=1.82
   r.flight=r.span
   r.beat=1.2
  if s=="flight":
   r.start=center+Vector3.UP*1.36
   r.finish=r.start+Vector3.FORWARD*8.
   r.bend=Vector3.ZERO
   r.body.position=r.start
   r.body.rotation.y=0.
   r.span=1.92
   r.arc=1.33
   r.flight=r.span
   r.beat=1.2
   for wing in r.wings:wing.show()
 view(s,0.)

func view(s,t):
 var eye=Vector3.ZERO
 var aim=Vector3.ZERO
 var u=smoothstep(0.,1.,t)
 var origin=center
 match s:
  "profile":
   eye=Vector3(-.685,.196,-.023-.136*u)
   aim=Vector3(0.,.169,.015)
  "wader":
   var b=flock[8]
   origin=b.body.position
   eye=Vector3(-2.85+.26*u,.36,-.79-.52*u)*b.body.scale.y
   aim=Vector3(0.,.045,-.096)*b.body.scale.y
  "egret":
   var scale=flock[8].body.scale.x
   eye=Vector3(-2.3+.15*u,.75,-.6-.48*u)*scale
   aim=Vector3(0.,.61,-.067)*scale
  "flight":
   origin=flock[12].body.position
   eye=Vector3(-1.25+.31*u,.38+.16*u,-.69-.36*u)
   aim=Vector3.ZERO
  "crow":
   eye=Vector3(-.81+.045*u,.265+.055*u,-.25-.25*u)
   aim=Vector3(0.,.17,.0)
  "myna":
   eye=Vector3(-.56+.05*u,.195+.034*u,-.18-.16*u)
   aim=Vector3(0.,.126,.0)
  "koel":
   eye=Vector3(-.85+.04*u,.252+.05*u,-.19-.28*u)
   aim=Vector3(0.,.151,.064)
  "pigeon":
   eye=Vector3(-.66+.04*u,.232+.038*u,-.27-.034*u)
   aim=Vector3(0.,.161,.0)
  "cat":
   eye=Vector3(-.92+.13*u,.265+.07*u,-.48-.13*u)
   aim=Vector3(0.,.218,-.045)
 g.cam.position=origin+eye
 g.cam.look_at(origin+aim)
 g.distance_lod.select_meshes(g)
 g.contact_light.update(g)
 if focus:
  g.cinema.focus.show_at(g,eye.distance_to(aim))

func step(s,i):
 var t=float(i)/71.
 var frame=DT*.42 if s=="flight" else DT
 g.game_time=12.+i*frame
 g.water_clock=g.game_time
 for r in g.fauna.herd:
  g.fauna.update(g,r,DT)
  g.fauna.pose(g,r,DT)
 if g.wildlife.village.flock.size():g.wildlife.village.tick(g,frame,g.pos,g.game_time)
 view(s,t)

func benchmark(s):
 root.disable_3d=false
 for i in 12:
  step(s,i)
  await RenderingServer.frame_post_draw
 var times=[]
 for window in 2:
  var start=Time.get_ticks_usec()
  var draws=0.
  var tris=0.
  for j in 24:
   step(s,12+24*window+j)
   await RenderingServer.frame_post_draw
   draws+=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
   tris+=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
  var sec=(Time.get_ticks_usec()-start)*.000001
  times.append({"seconds":sec,"fps":24./sec,"draws":draws/24.,"primitives":tris/24.})
 print("BENCH ",JSON.stringify({"scene":s,"revised":revised,"times":times,"scale":root.scaling_3d_scale,"size":str(root.size)}))

func run():
 seed(19860421)
 out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
 bench="--bench" in args
 compact=bench or "--compact" in args
 focus=not compact and "--focus" in args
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
 g.leave_vehicle(Vector3(2.,0.,12.))
 g.hero.root.hide()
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
 revised="plumes" in g.wildlife.village
 await physics_frame
 await physics_frame
 print("Revised ",revised," bench ",bench," mixed lighting ","--mix" in args)
 for s in SHOTS:
  if not s in args:continue
  if "--mix" in args and not bench:
   compact=s=="cat"
   focus=not compact
   lod.phone=compact
   g.atmosphere.set_compact(compact)
   g.sun.shadow_enabled=not compact
   if not focus:g.cinema.focus.clear()
  setup(s)
  if bench:
   await benchmark(s)
   continue
  for i in 72:
   var capture="--film" in args or i%24==0 or i==71
   root.disable_3d=not capture
   step(s,i)
   if not capture:continue
   if i==0:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   var name=out.path_join("%s-%03d"%[s,i])
   if "--film" in args:im.save_jpg(name+".jpg",.97)
   if i%12==0 or i==71:im.save_png(name+".png")
  print("Captured ",s)
 if focus:g.cinema.focus.clear()
 quit()
