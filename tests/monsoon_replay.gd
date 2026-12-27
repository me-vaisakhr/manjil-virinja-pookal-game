# Replay the actual weather and tyre contacts with fixed camera paths.
# Run against either export with --fixed-fps 24. See perf/README.md.
extends SceneTree
const DT=1./24.
const FRAMES={"rain":84,"eaves":72,"pass":60,"tyre":60,"dry":96,"step":48}
const PICKS=[0,10,18,22,26,30,34,38,42,47,53,57,65,71,80,90,95]
var g
var car
func _initialize():
 Engine.physics_ticks_per_second=24
 run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
 var folder=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 root.msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.phone=args.has("--phone")
 if lod.phone:lod.preferences={"mode":"smooth","scale":65,"distance":80,"shadows":false,"adaptive":true}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.muted=true
 g.hud.hide()
 g.day=1
 g.hero.root.hide()
 car=g.traffic[0]
 for vehicle in g.traffic:vehicle.body.hide()
 g.bus_art.hide()
 g.road_life.rng.seed=2412
 g.road_life.paint(g,car.art,car.model)
 g.road_life.paint(g,g.jeep_art,"jeep")
 lod.web_budget(g,false)
 print("Taxi ",car.roll[0].position," art ",car.art.position)
 await process_frame
 for key in FRAMES:
  if key not in args:continue
  var moving=key in ["tyre","pass"]
  car.body.visible=moving
  g.rain.use_fixed_seed=true
  g.rain.seed=1519
  g.rain.preprocess=.95
  g.water_clock=12.
  g.game_time=12.
  g.damage.effects.clear()
  g.damage.effects.rng.seed=53
  g.monsoon.rng.seed=29
  g.monsoon.previous.clear()
  g.monsoon.fill=0.
  if g.monsoon.has_method("reset_surface"):g.monsoon.reset_surface()
  if key!="rain":g.monsoon.collect(1.,14.)
  g.mins=985. if key in ["tyre","dry"] else 959.
  g.update_sky()
  g.rain.emitting=g.raining
  g.rain.restart()
  g.rain.amount_ratio=g.weather_amount
  g.actor.position=Vector3(-4.2,.06,21.5) if key=="eaves" or key=="step" else Vector3(.2,.06,6.)
  g.pos=g.actor.position
  g.hero.root.position=g.pos
  var m=g.monsoon
  var old=m.rings
  for j in FRAMES[key]:
   var t=float(j)/float(FRAMES[key]-1)
   # Compress accumulation and drying only. Contact and spray stay real time.
   var speed=3.6 if key=="rain" else (39. if key=="dry" else 1.)
   if speed>1.:m.collect(g.weather_amount,DT*(speed-1.))
   g.game_time+=DT
   if moving:
    var z=(-5.7+j*7.35*DT) if key=="pass" else (-.18+j*4.95*DT)
    var x=g.road(z)-1.81
    car.body.position=Vector3(x,g.tyre_height(x,z)+car.radius-car.roll[0].position.y-car.art.position.y,z)
    car.body.rotation=Vector3(0.,atan2(g.road(z+.5)-g.road(z-.5),1.),0.)
    for wheel in car.roll:wheel.basis=Basis(Vector3.RIGHT,z/car.radius)
   camera(key,t)
   g.rain.position=g.actor.position+Vector3.UP*10.
   g.rain_cover.collect(g)
   g.update_life(DT)
   m.tick(g,DT)
   if g.rain_cover.has_method("tick"):g.rain_cover.tick(g,DT)
   g.damage.effects.tick(g,DT)
   if m.rings!=old or j%24==0:print(key," ",j," water ",m.fill," contacts ",m.rings-old)
   old=m.rings
   var take=args.has("--video") or j in PICKS
   if args.has("--preview"):take=j in [0,26,34,47,57,80]
   if not take:continue
   lod.select_meshes(g)
   g.contact_light.update(g)
   if j==0:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   if root.get_texture().get_image().save_png(folder.path_join("%s-%03d.png"%[key,j]))!=OK:
    quit(1)
    return
  print("Recorded ",key)
 quit()

func camera(key,t):
 var eye=Vector3(1.55,.82,9.2)
 var look=Vector3(-1.93,.49,4.2)
 g.cam.fov=57.
 match key:
  "rain","dry":
   eye=Vector3(1.05,.74,8.95)
   look=Vector3(-2.21,.54,4.25)
  "eaves":
   eye=Vector3(-4.1,1.76,18.1).lerp(Vector3(-4.63,1.59,19.19),t)
   look=Vector3(-7.12,1.74,21.75)
  "step":
   eye=Vector3(-5.7,1.68,24.9)
   look=Vector3(-6.88,1.77,26.6)
  "pass":
   eye=Vector3(2.27,.94,8.36)
   look=Vector3(-1.87,.63,4.16)
  "tyre":
   eye=car.body.position+Vector3(3.37,.31,2.28)
   look=car.body.position+Vector3(.27,.03,.49)
 g.cam.position=eye
 g.cam.look_at(look)
