# Same deterministic contact path, material, camera and impact in Phase 13/14.
extends SceneTree
const Fleet=preload("res://fleet.gd")
const Enamel=preload("res://enamel.gd")
const Stream=preload("res://vehicle_stream.gd")
const DT=1./24.
var g
var car
var grime
var stream=Stream.new()
func _initialize():
 Engine.physics_ticks_per_second=24
 run.call_deferred()
func load_detail(folder):
 var entry=JSON.parse_string(FileAccess.get_file_as_string("res://vehicle_stream.json"))["taxi"]
 if not stream.detail.has("taxi"):
  var bytes=FileAccess.get_file_as_bytes(folder.path_join(entry[0])).decompress(int(entry[1]),FileAccess.COMPRESSION_GZIP)
  var path="user://grime_test.res"
  var f=FileAccess.open(path,FileAccess.WRITE)
  f.store_buffer(bytes)
  f.close()
  assert(stream.install("taxi",path))
 stream.switch_mesh(g,car,"taxi",true)
func position_car(x,z):
 car.position=Vector3(x,g.tyre_height(x,z)+.49,z)
 car.rotation.y=atan2(g.road(z+.5)-g.road(z-.5),1.)
 g.pos=car.position
 g.actor.position=car.position
func step_road(x,z,dt):
 position_car(x,z)
 if grime:grime.tick(g,dt)
func shoulder(wet):
 # 90 m laterite shoulder, using the real terrain queries rather than
 # assigning a dirty material. Sample at 0.12 s intervals.
 g.monsoon.fill=.85 if wet else 0.
 g.monsoon.film=.95 if wet else 0.
 g.weather_amount=.85 if wet else 0.
 for i in 114:
  var z=-47.+i*.8
  step_road(g.road(z)-4.8,z,.12)
 if grime:print("CONTACT ", "wet " if wet else "dry ",car.get_meta("road_grime_state",Vector4.ZERO))
 position_car(-1.15,2.55)
 if grime:grime.tick(g,.12)
 g.weather_amount=0.
 g.monsoon.fill=.12 if wet else 0.
 g.monsoon.film=.18 if wet else 0.
func brake_path():
 # Cruise, then decelerate over the same asphalt distance in both builds.
 g.monsoon.reset_surface()
 g.weather_amount=0.
 var z=-9.
 for i in 20:
  var v=9. if i<10 else maxf(0.,9.-(i-9)*1.05)
  z+=v*.12
  step_road(g.road(z)-1.38,z,.12)
 if grime:print("TRACK SEGMENTS ",grime.marks.size())
func run():
 var args=OS.get_cmdline_user_args()
 var out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
 root.msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 grime=g.get("road_grime")
 g.muted=true
 g.hud.hide()
 g.day=1
 g.hero.root.hide()
 for v in g.traffic:v.body.hide()
 g.bus_art.hide()
 lod.web_budget(g,false)
 await process_frame
 for shot in ["dust","mud","skid","scrape"]:
  if not shot in args:continue
  car=Fleet.mount(g,"taxi")
  load_detail(args[1])
  Enamel.apply(car,"taxi",{"body":Color("151821"),"roof":Color("edac25")})
  g.mins=535. if shot!="scrape" else 985.
  g.water_clock=12.
  g.game_time=12.
  g.monsoon.reset_surface()
  g.update_sky()
  g.rain.emitting=false
  position_car(-1.15,2.55)
  if shot=="dust":shoulder(false)
  if shot=="mud":shoulder(true)
  if shot=="skid":brake_path()
  if shot=="scrape":
   var hit={"point":Vector3(.54,.27,2.08),"normal":Vector3.FORWARD,"slide":5.5,"paint":Color("9f5528")}
   g.damage.hit(g,"taxi","taxi",car,10.,0.,"Wall",hit)
   g.damage.restore(JSON.parse_string(JSON.stringify(g.damage.snapshot())))
   g.damage._mark("taxi","taxi",car)
  for j in 48:
   var t=float(j)/47.
   camera(shot,t)
   g.game_time+=DT
   g.update_life(DT)
   if j%4!=0 and j!=24 and j!=47:continue
   lod.select_meshes(g)
   g.contact_light.update(g)
   if j==0:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_png(out.path_join("%s-%03d.png"%[shot,j]))==OK)
  g.damage.restore({})
  stream.active.erase(car)
  car.free()
  print("Recorded ",shot)
 quit()
func camera(shot,t):
 var target=Vector3(.60,.11,.78)
 var radius=3.05
 var yaw=.72+.71*t
 var lift=.79
 g.cam.fov=42.
 if shot=="mud":
  target=Vector3(.68,-.02,.7)
  radius=2.7
  lift=.66
  yaw=.85+.63*t
 if shot=="scrape":
  target=Vector3(.53,.25,2.02)
  radius=1.85
  g.cam.fov=40.
  lift=.44
  yaw=.18+.78*t
 if shot=="skid":
  target=Vector3(0.,-.25,-2.25)
  radius=6.3
  g.cam.fov=54.
  lift=4.7
  yaw=2.6+.36*t
 var eye=target+Vector3(sin(yaw)*radius,lift,cos(yaw)*radius)
 g.cam.position=car.to_global(eye)
 g.cam.look_at(car.to_global(target))
