# Drive the actual fleet, paint, damage and glass code against either pack.
extends SceneTree
const Fleet=preload("res://fleet.gd")
const Enamel=preload("res://enamel.gd")
const Stream=preload("res://vehicle_stream.gd")
const DT=1./24.
const SHOTS={"taxi":[72,"taxi"],"grille":[60,"taxi"],"paint":[60,"saloon"],"lorry":[72,"lorry"],"wheel":[60,"lorry"],"glass":[72,"taxi"],"repair":[60,"taxi"],"bullet":[48,"bullet"],"bus":[48,"bus"]}
var g
var car
var stream=Stream.new()

func _initialize():
 Engine.physics_ticks_per_second=24
 run.call_deferred()

func load_detail(key,folder):
 if not car.has_meta("stream_key"):return
 var entry=JSON.parse_string(FileAccess.get_file_as_string("res://vehicle_stream.json"))[key]
 if not stream.detail.has(key):
  var bytes=FileAccess.get_file_as_bytes(folder.path_join(entry[0])).decompress(int(entry[1]),FileAccess.COMPRESSION_GZIP)
  var temp="user://finish_test.res"
  var f=FileAccess.open(temp,FileAccess.WRITE)
  f.store_buffer(bytes)
  f.close()
  if not stream.install(key,temp):
   push_error("Missing detail for "+key)
   quit(1)
   return
 stream.switch_mesh(g,car,key,true)

func run():
 var args=OS.get_cmdline_user_args()
 var out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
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
 for vehicle in g.traffic:vehicle.body.hide()
 g.bus_art.hide()
 lod.web_budget(g,false)
 await process_frame
 for shot in SHOTS:
  if shot not in args:continue
  var key=SHOTS[shot][1]
  var n=SHOTS[shot][0]
  car=Fleet.mount(g,key)
  if not lod.phone:load_detail(key,args[1])
  if key=="saloon":Enamel.apply(car,key,{"body":Color("8d2633")})
  if key=="taxi":Enamel.apply(car,key,{"body":Color("151821"),"roof":Color("edac25")})
  var rain=shot=="glass"
  g.rain.use_fixed_seed=true
  g.rain.seed=1519
  g.rain.preprocess=.94
  g.water_clock=12.
  g.game_time=12.
  g.monsoon.reset_surface()
  if rain:g.monsoon.collect(1.,12.)
  g.mins=959. if rain else (985. if shot in ["lorry","paint"] else 512.)
  g.update_sky()
  g.rain.emitting=rain
  g.rain.restart()
  g.rain.amount_ratio=g.weather_amount
  var base=Vector3(-1.15,0.,2.55)
  base.y=g.tyre_height(base.x,base.z)+(.0 if key in ["bus","bullet"] else .49)
  car.position=base
  g.pos=base
  g.actor.position=base
  g.hero.root.position=base
  g.rain.position=base+Vector3.UP*10.
  if shot=="repair":
   var hit={"point":Vector3(.54,.27,2.08),"normal":Vector3.FORWARD,"slide":4.6,"paint":Color("c15925")}
   g.damage.hit(g,key,key,car,10.,0.,"Wall",hit)
   g.damage.restore(JSON.parse_string(JSON.stringify(g.damage.snapshot())))
   g.damage._mark(key,key,car)
  if rain:
   g.glass_rain.water=1.
   g.mode="ride"
   g.ride={"art":car}
  for j in n:
   var t=float(j)/(n-1)
   if shot=="wheel":
    car.position.z=base.z+2.85*(t-.5)
    for hub in car.get_meta("contact_hubs"):hub[0].rotation.x=(car.position.z-base.z)/hub[1]
   camera(shot,t)
   g.game_time+=DT
   g.rain_cover.collect(g)
   g.update_life(DT)
   g.monsoon.tick(g,DT)
   g.rain_cover.tick(g,DT)
   g.glass_rain.tick(g,DT)
   var take=args.has("--video") or j in [0,12,24,32,42,47,55,59,65,71]
   if args.has("--preview"):take=j in [0,32,47]
   if not take:continue
   lod.select_meshes(g)
   g.contact_light.update(g)
   if j==0:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   if root.get_texture().get_image().save_png(out.path_join("%s-%03d.png"%[shot,j]))!=OK:
    quit(1)
    return
  g.mode="foot"
  g.ride=null
  g.glass_rain.release()
  g.glass_rain.travel=0.
  g.glass_rain.water=0.
  g.damage.restore({})
  stream.active.erase(car)
  car.free()
  print("Recorded ",shot)
 quit()

func camera(shot,t):
 var look=Vector3(0,.32,.05)
 var yaw=.34+t*.94
 var radius=5.7
 var lift=1.01
 g.cam.fov=32.
 match shot:
  "grille":
   look=Vector3(.2,.25,2.)
   yaw=-.18+.93*t
   radius=2.14
   lift=.26-.27*t
   g.cam.fov=27.
  "paint":
   look=Vector3(.2,.35,.18)
   yaw=.57+1.02*t
   radius=4.08
   lift=.65
  "lorry":
   look=Vector3(0.,1.01,.45)
   yaw=1.16-.8*t
   radius=8.8
   lift=1.3-.82*t
  "wheel":
   look=Vector3(.92,.0,2.46)
   yaw=.96+.66*t
   radius=1.97
   lift=.12
   g.cam.fov=36.
  "glass":
   look=Vector3(.16,.82,.77)
   yaw=.14+.96*t
   radius=2.17
   lift=.19
  "repair":
   look=Vector3(.34,.38,1.63)
   yaw=.94-.83*t
   radius=3.49
   lift=.48
  "bullet":
   look=Vector3(0.,.6,0.)
   yaw=.62+1.05*t
   radius=3.08
   lift=.23
  "bus":
   look=Vector3(0.,1.46,-.72)
   yaw=.3+.96*t
   radius=11.35
   lift=.15
 var eye=look+Vector3(sin(yaw)*radius,lift,cos(yaw)*radius)
 g.cam.position=car.to_global(eye)
 g.cam.look_at(car.to_global(look))
