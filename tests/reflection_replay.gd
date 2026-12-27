# Drive the actual fleet, paint, damage and glass code against either pack.
extends SceneTree
const Fleet=preload("res://fleet.gd")
const Enamel=preload("res://enamel.gd")
const Stream=preload("res://vehicle_stream.gd")
const DT=1./24.
const SHOTS={"bonnet":[60,"taxi"],"glass":[60,"taxi"],"chrome":[60,"taxi"],"motion":[72,"taxi"],"red":[60,"saloon"],"puddle":[60,"taxi"],"river":[60,"taxi"]}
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
  var rain=false
  g.rain.use_fixed_seed=true
  g.rain.seed=1519
  g.rain.preprocess=.94
  g.water_clock=12.
  g.game_time=12.
  g.monsoon.reset_surface()
  if shot=="puddle":g.monsoon.collect(1.,14.)
  g.mins=725. if shot=="river" else (985. if shot in ["red","puddle"] else 512.)
  g.update_sky()
  g.rain.emitting=rain
  g.rain.restart()
  g.rain.amount_ratio=g.weather_amount
  var base=Vector3(-1.15,0.,2.55)
  if shot=="red":base=Vector3(-1.25,0.,5.25)
  if shot=="puddle":base=Vector3(-1.78,0.,.75)
  if shot=="river":base=Vector3(28.,0.,12.)
  base.y=g.tyre_height(base.x,base.z)+.49
  car.visible=shot!="river"
  car.position=base
  g.pos=base
  g.actor.position=base
  g.hero.root.position=base
  g.rain.position=base+Vector3.UP*10.
  for j in n:
   var t=float(j)/(n-1)
   if shot=="motion":
    var z=-2.+t*13.3
    var x=g.road(z)-1.75
    car.position=Vector3(x,g.tyre_height(x,z)+.49,z)
    car.rotation.y=atan2(g.road(z+.5)-g.road(z-.5),1.)
    g.actor.position=car.position
    g.pos=car.position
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
   if args.has("--sample-video"):take=(j%4==0 or j in [32,47]) and (shot!="river" or j<40)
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
 g.cam.fov=36.
 var target=Vector3(.02,.54,1.22)
 var radius=2.92
 var lift=.71
 var yaw=-.96+1.55*t
 match shot:
  "glass":
   target=Vector3(.64,.78,.15)
   radius=2.32
   lift=.295
   yaw=.68+.84*t
  "chrome":
   target=Vector3(.12,.19,2.04)
   radius=2.01
   lift=.2-.33*t
   yaw=-.47+1.08*t
   g.cam.fov=30.
  "motion":
   target=Vector3(0.,.39,.12)
   yaw=.49+.52*t
   radius=5.05
   lift=.99
  "red":
   target=Vector3(.1,.38,.53)
   yaw=-1.33+1.03*t
   radius=3.95
   lift=.82-.38*t
  "puddle":
   g.cam.fov=59.
   g.cam.position=Vector3(.4,.48,8.55).lerp(Vector3(1.76,.35,7.1),t)
   g.cam.look_at(Vector3(-2.75,.51,3.1))
   return
  "river":
   g.cam.fov=66.
   g.cam.position=Vector3(27.,.84,9.).lerp(Vector3(29.,.63,14.),t)
   g.cam.look_at(Vector3(19.8,.32,2.5))
   g.water_mat.set_shader_parameter("clock_s",g.water_clock)
   g.river_life.update(g)
   return
 var eye=target+Vector3(sin(yaw)*radius,lift,cos(yaw)*radius)
 g.cam.position=car.to_global(eye)
 g.cam.look_at(car.to_global(target))
