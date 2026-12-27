extends SceneTree
# Use the same external script on H9 and H10. In both takes the vehicle is
# moved in world space, with a camera fixed relative to the passenger.
const ID=preload("res://identity.gd")
const Fleet=preload("res://fleet.gd")
const Steps=preload("res://bus_steps.gd")
const Jeep=preload("res://stepin.gd")
const DT=1./48.
const SCENES={"brake":[84,34],"jolt":[96,31]}
class Village extends "res://cast.gd":
 var inertia=preload("res://inertia.gd").new()
 var mode="ride"
 var hero
 var board={}
 var mins=650.
 var game_time=0.
 func surface_height(_x,_z):return 0.
 func bus_entry(art):return preload("res://coach_door.gd").entry(art)

var args=OS.get_cmdline_user_args()
var g
var cam
func _initialize():run.call_deferred()

func stage():
 g=Village.new()
 root.add_child(g)
 g.rng.seed=4866
 cam=Camera3D.new()
 g.add_child(cam)
 cam.current=true
 cam.near=.012
 cam.far=15.
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("9bc2c2")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("edf3ff")
 env.ambient_light_energy=.64
 cam.environment=env
 for light in [[Vector3(-1.7,2.6,2.2),1.11,Color("fff3e4")],[Vector3(1.3,1.7,-2.7),.62,Color("fff9ec")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]

func vehicle(key):
 var art=Fleet.mount(g,key)
 var stream=preload("res://vehicle_stream.gd").new()
 var docs=args[args.find("--docs")+1] if "--docs" in args else get_script().resource_path.get_base_dir().path_join("../docs").simplify_path()
 for filename in DirAccess.get_files_at(docs):
  if filename.begins_with("vehicle-"+key+"-") and filename.ends_with(".bin"):
   var pack=FileAccess.get_file_as_bytes(docs.path_join(filename))
   var path=OS.get_user_data_dir().path_join("cabin-%s.res"%Time.get_ticks_usec())
   var tmp=FileAccess.open(path,FileAccess.WRITE)
   tmp.store_buffer(pack.decompress_dynamic(32*1024*1024,FileAccess.COMPRESSION_GZIP))
   tmp.close()
   if stream.install(key,path):stream.switch_mesh(g,art,key,true)
   DirAccess.remove_absolute(path)
   break
 return art

func scene(id):
 stage()
 var bus=id=="brake"
 var art=vehicle("bus" if bus else "jeep")
 var p=ID.preset(7 if bus else 0)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 g.hero=m
 var seat=Vector3(.761,1.324,-.309) if bus else Vector3(.331,.282,.052)
 var n=SCENES[id][0]
 for i in range(-20,n*2):
  var t=i*DT
  # Service coach local cruise and full braking from traffic_brain.gd.
  var elapsed=clampf(t-.54,0.,5.88/3.6)
  art.position.z=5.88*minf(t,.54)+5.88*elapsed-1.8*elapsed*elapsed if bus else 0.
  g.inertia.begin_frame()
  if not bus and i==28:g.inertia.jolt(art,Vector3.FORWARD,6.6)
  g.inertia.update_vehicle(art,DT)
  if bus:
   Steps.place(g,m,art,Vector3(2.22,0.,1.),seat,.896,1.,false,DT)
  else:
   g.pose(m,DT,0.,2)
   m.root.global_transform=art.global_transform*Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*.836),seat)
   m.body.position=Vector3.UP*.101-m.body.basis*(Vector3.UP*.79)
   Jeep.seated(g,m,art,seat,.836,"jeep",1.)
   g.inertia.apply_live(art,m,.89)
   g.rest_lap(m)
  g.finish_clothes(m)
  if i<0 or i%2:continue
  var frame=i/2
  if "--check" in args and frame!=SCENES[id][1]:continue
  if "--preview" in args and frame%10!=0 and frame!=SCENES[id][1]:continue
  var aim=seat+(Vector3(0.,.51,.115) if bus else Vector3(0.,.50,.12))
  var offset=Vector3(-.812,-.092,.12) if bus else Vector3(-.628,.12,.283)
  cam.position=art.to_global(aim+offset)
  cam.look_at(art.to_global(aim))
  cam.fov=64. if bus else 68.
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_png(args[0].path_join("%s-%03d.png"%[id,frame]))!=OK:quit(1)
 print("CAPTURE ",id)
 g.free()

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_4X
 for id in SCENES:
  if "--only" not in args or id in args:await scene(id)
 quit()
