extends SceneTree
# Staged close-ups of the game controls. Use this same external script on
# the H2 and H3 packs. Everything is driven by the normal game solvers.
const Fleet=preload("res://fleet.gd")
const Identity=preload("res://identity.gd")
const Rider=preload("res://rider.gd")
const DT=1./48.
class Trial extends "res://cast.gd":
 var hero
 var mins=565.
 func surface_height(_x,_z):return 0.
var g
var camera:Camera3D
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 root.msaa_3d=Viewport.MSAA_4X
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("284044")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e6eeff")
 env.ambient_light_energy=.62
 camera=Camera3D.new()
 g.add_child(camera)
 camera.environment=env
 camera.current=true
 camera.fov=29.
 camera.near=.012
 camera.keep_aspect=Camera3D.KEEP_HEIGHT
 for light in [[Vector3(-1.7,2.6,2.2),1.23,Color("fff3e4")],[Vector3(1.3,1.7,-2.7),.94,Color("fff9ec")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
 var p=Identity.preset(19)
 g.hero=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 g.hero.root.hide()
 if "--only" not in args or "steer" in args:await steering()
 if "--only" not in args or "bars" in args:await handlebar()
 g.free()
 quit()

func sample(i):
 return i>=0 and i%3==0 and ("--preview" not in args or i/3 in [0,8,16,24,32,40,47])

func capture(label,i,aim,offset,up):
 camera.position=aim+offset
 camera.look_at(aim,up)
 await process_frame
 await RenderingServer.frame_post_draw
 var file=args[0].path_join("%s-%03d.png"%[label,i/3])
 if root.get_texture().get_image().save_png(file)!=OK:quit(1)

func steering():
 var cab=preload("res://cab_driver.gd").new()
 var art=Fleet.mount(g,"taxi")
 # Load the normal full-detail steering rim from the streamed web asset.
 var stream=preload("res://vehicle_stream.gd").new()
 var docs=args[args.find("--docs")+1] if "--docs" in args else ProjectSettings.globalize_path("res://docs")
 var loaded=false
 for filename in DirAccess.get_files_at(docs):
  if filename.begins_with("vehicle-taxi-") and filename.ends_with(".bin"):
   var pack=FileAccess.get_file_as_bytes(docs.path_join(filename))
   var path=OS.get_user_data_dir().path_join("steer-%s.res"%Time.get_ticks_usec())
   var tmp=FileAccess.open(path,FileAccess.WRITE)
   if tmp:
    tmp.store_buffer(pack.decompress_dynamic(32*1024*1024,FileAccess.COMPRESSION_GZIP))
    tmp.close()
    loaded=stream.install("taxi",path)
   break
 if not loaded:
  push_error("Pass --docs with the absolute path to the web assets for the steering close-up.")
  quit(1)
  return
 stream.switch_mesh(g,art,"taxi",true)
 cab.setup(g,"taxi",art)
 # Isolate the actual steering assembly and seated rig from the cabin.
 for child in art.get_children():
  if child is Node3D and child!=cab.wheel and child!=cab.m.root:child.hide()
 for i in range(-20,144):
  var t=maxf(0.,i/144.)
  var turn=.10*sin(t*TAU)
  cab.tick(DT,{"speed":5.,"steer":turn,"braking":false,"roll":0.},false)
  if not sample(i):continue
  var hand=cab.grip_mesh[0]
  var aim=hand.to_global(Vector3(0.,.01,-.006))
  var offset=Vector3(-.29+.62*cos(t*TAU),.12+.06*cos(t*TAU),1.).normalized()*.326
  await capture("steer",i,aim,offset,Vector3.UP)
 print("CAPTURE steer")
 cab.clear()
 art.free()

func handlebar():
 var art=Fleet.mount(g,"bullet")
 var fork=art.get_node("Fork")
 var bike={"kind":"bullet","art":art,"fork":fork,"gear":1,"state":"ride",
  "running":true,"shift":0.,"plant":0.,"clutch":1.,"side":1.,"speed":6.,"t":1.}
 var controls=preload("res://moto_controls.gd").new()
 controls.attach(bike)
 var m=g.hero
 m.root.show()
 for child in art.get_children():
  if child is Node3D and child!=fork and child.name!="Body":child.hide()
 for i in range(-20,144):
  var t=maxf(0.,i/144.)
  var turn=.09*sin(t*TAU)
  bike.throttle=.92*smoothstep(.02,.28,t)*(1.-smoothstep(.33,.55,t))
  bike.brake=t>=.59 and t<.86
  controls.tick(bike,DT)
  fork.basis=Basis(Vector3(0.,1.,-.492).normalized(),turn)
  Rider.place(g,m,art,"bullet",1.,6.,turn,0.,DT,1.,0.,0.,controls)
  if not sample(i):continue
  var aim=m.gripping[1].global_position+Vector3(0.,-.003,.003)
  var offset=Vector3(-.99+.28*sin(t*TAU),.24,1.).normalized()*.397
  await capture("bars",i,aim,offset,Vector3.UP)
 print("CAPTURE bars")
 art.free()
