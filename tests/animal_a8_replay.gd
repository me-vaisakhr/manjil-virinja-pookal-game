extends SceneTree
# Deterministic encounters with real actors and terrain. Only the first pose,
# time, camera, needs and starting destinations are staged.
const FRAMES={"rain":96,"nap":72,"flock":72,"graze":84,"family":96}
const DT=1./24.
var g
var out
var args=OS.get_cmdline_user_args()
var f
var herd
var birds
var cast
var dog
var newer
var base
var loglines=[]
func _initialize():run.call_deferred()

func ground(x,z):
 return Vector3(x,g.surface_height(x,z),z)

func place(r,at,yaw):
 r.root.position=at
 r.root.rotation.y=yaw
 r.root.show()
 r.target=at
 r.timer=14.
 r.speed=0.
 r.walk=0.
 r.clock=1.17
 r.turn=0.
 r.alarm=0.
 r.nap=0.
 r.calm=0.
 r.chew=0.
 r.look=0.
 r.stride=0.
 r.update=0.
 r.erase("needs")
 if newer:
  var needs=f.routines.state(g,r)
  needs.hunger=.29
  needs.fatigue=.22
 f.herd.append(r)
 f.pose(g,r,0.)

func setup(shot):
 g.game_time=12.
 g.water_clock=12.
 g.day=1
 g.mins={"rain":1015.,"nap":890.,"flock":916.,"graze":850.,"family":815.}[shot]
 g.update_sky()
 if shot!="rain":g.sun.light_energy*=.65
 f.herd=[]
 birds.flock=[]
 for r in herd:r.root.hide()
 for r in cast:r.body.hide()
 dog.rig.root.hide()
 g.fish=0
 g.fruit=0
 g.canine.position=ground(-14.,26.)
 dog.rig.root.position=g.canine.position
 g.cam.fov=39.
 match shot:
  "rain":
   base=ground(-8.12,-3.63)
   dog.rig.root.show()
   g.canine.position=ground(-5.7,-3.63)
   g.canine.velocity=Vector3.ZERO
   dog.rig.root.position=g.canine.position
   dog.rig.root.rotation.y=PI*.5
   g.nervous=0.
   g.dog_timer=4.1
   dog.routine="stand"
   dog.rng.seed=91
   g.wander_rng.seed=217
   g.cam.fov=43.
  "nap":
   base=ground(5.02,13.65)
   place(herd[0],base,-.28)
   if newer:herd[0].needs.fatigue=.96
  "flock":
   base=ground(4.90,10.7)
   place(herd[0],ground(base.x,base.z+3.58),0.)
   herd[0].target=base
   birds.rng.seed=555
   for j in 4:
    var b=cast[[12,13,4,5][j]]
    b.site=0
    b.sites=[Vector2(base.x,base.z),Vector2(5.+2.*j,base.z-7.)]
    b.erase("perch")
    b.wire=false
    b.flight=0.
    b.wait=12.
    b.body.position=ground(base.x+[-.7,.09,.68,-.24][j],base.z+[.21,.34,-.33,-.55][j])+Vector3.UP*(b.feet-.003)
    b.body.rotation=Vector3(0.,[-.5,-1.7,1.38,.9][j],0.)
    b.body.show()
    birds.flock.append(b)
   g.cam.fov=41.
  "graze":
   base=ground(5.76,16.63)
   place(herd[1],base,.1)
   herd[1].clock=.84
   if newer:herd[1].needs.hunger=.97
  "family":
   base=ground(4.9,10.7)
   place(herd[0],ground(base.x,base.z-1.71),-1.97)
   place(herd[4],ground(base.x,base.z+1.71),.04)
   g.cam.fov=39.
 g.pos=ground(base.x,base.z+10.6)
 g.actor.position=g.pos
 g.rain.use_fixed_seed=true
 g.rain.seed=1519
 g.rain.preprocess=.95
 g.rain.visible=shot=="rain"
 g.rain.emitting=shot=="rain"
 g.rain.amount_ratio=g.weather_amount
 g.rain.position=base+Vector3.UP*10.
 if g.raining:
  g.rain.restart()
  g.rain_cover.collect(g)
  g.monsoon.collect(1.,14.)
 view(shot,0.)

func view(shot,t):
 var eye=Vector3.ZERO
 var aim=Vector3.ZERO
 var u=smoothstep(.02,.96,t)
 match shot:
  "rain":
   eye=Vector3(3.97-.10*u,1.09-.28*u,1.51-.19*u)
   aim=Vector3(1.16-.04*u,.54-.07*u,.0)
  "nap":
   eye=Vector3(-1.08+.14*u,.45-.11*u,-.59-.12*u)
   aim=Vector3(.0,.20-.052*u,-.05)
  "flock":
   eye=Vector3(-4.61+.50*u,1.37+.35*u,1.45)
   aim=Vector3(.0,.29+.39*sin(PI*u),1.43-.83*u)
  "graze":
   eye=Vector3(-3.24+.36*u,1.20-.42*u,-1.44)
   aim=Vector3(0.,.79,-.23)
  "family":
   eye=Vector3(-4.68+.39*u,1.13-.36*u,.12)
   aim=Vector3(.0,.25,0.)
 g.cam.position=base+eye
 g.cam.look_at(base+aim)
 g.distance_lod.select_meshes(g)
 g.contact_light.update(g)

func step(shot,i):
 var t=float(i)/(FRAMES[shot]-1)
 g.game_time=12.+i*DT
 g.water_clock=g.game_time
 if shot=="rain":
  dog.tick(g,DT,g.pos,true,false,false)
  g.rain_cover.tick(g,DT)
 else:
  for r in f.herd:
   f.update(g,r,DT)
   f.pose(g,r,DT)
  if shot=="flock":birds.tick(g,DT,g.pos,g.game_time)
 view(shot,t)
 if i%12==0 or i==FRAMES[shot]-1:
  var notes=[shot,i]
  if shot=="rain":notes.append([dog.state,dog.rig.root.position,g.raining])
  for r in f.herd:notes.append([r.title,r.root.position,r.nap,r.graze,r.get("needs",{}).get("activity","")])
  if shot=="flock":
   for b in birds.flock:notes.append(b.flight)
  loglines.append(str(notes))

# Compare the same actor work and camera path, with no screenshots in timed frames.
func benchmark(chapter):
 root.disable_3d=false
 for i in 12:
  step(chapter,i)
  await RenderingServer.frame_post_draw
 var samples=[]
 for sample in 2:
  var start=Time.get_ticks_usec()
  var draws=0
  var triangles=0
  for j in 24:
   step(chapter,12+24*sample+j)
   await RenderingServer.frame_post_draw
   draws+=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
   triangles+=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
  var sec=(Time.get_ticks_usec()-start)/1000000.
  samples.append({"seconds":sec,"fps":24./sec,"draws":draws/24.,"primitives":triangles/24.})
 print("BENCH ",JSON.stringify({"scene":chapter,"a8":newer,"times":samples,"scale":root.scaling_3d_scale,"size":str(root.size)}))
 loglines.clear()

func run():
 seed(19860421)
 out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
 root.disable_3d=true
 root.msaa_3d=Viewport.MSAA_DISABLED
 root.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.phone=true
 lod.preferences={"mode":"smooth","scale":100,"distance":70,"shadows":true,"adaptive":false,"fps":false}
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
 g.sun.shadow_enabled=not "--bench" in args
 g.sun.directional_shadow_max_distance=14.
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 g.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 root.scaling_3d_scale=.65 if "--bench" in args else 1.
 f=g.fauna
 herd=f.herd.duplicate()
 birds=g.wildlife.village
 cast=birds.flock.duplicate()
 dog=g.village_dog
 newer="routines" in f
 await physics_frame
 await physics_frame
 print("A8 routines enabled ",newer)
 for chapter in FRAMES:
  if not chapter in args:continue
  setup(chapter)
  if "--bench" in args:
   await benchmark(chapter)
   continue
  for i in FRAMES[chapter]:
   var capture="--film" in args or i%24==0 or i==FRAMES[chapter]-1
   root.disable_3d=not capture
   step(chapter,i)
   if not capture:continue
   if i==0:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   var name=out.path_join("%s-%03d"%[chapter,i])
   if "--film" in args:im.save_jpg(name+".jpg",.97)
   if i%12==0 or i==FRAMES[chapter]-1:im.save_png(name+".png")
  for line in loglines:print(line)
  loglines.clear()
 quit()
