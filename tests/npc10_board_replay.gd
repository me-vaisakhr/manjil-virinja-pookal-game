extends SceneTree
# The normal transfer, at the same coach clock on H9 and H10. Show the
# doorstep portion only. The seat, aisle and fare sequence are off camera.
const ID=preload("res://identity.gd")
const Fleet=preload("res://fleet.gd")
const Door=preload("res://coach_door.gd")
const Stairs=preload("res://bus_steps.gd")
const DT=1./48.
const SHOTS={"busup":[72,31],"busdown":[72,38]}
class Trial extends "res://cast.gd":
 var hero
 var mins=550.
 func bus_entry(art):return Door.entry(art)
 func surface_height(_x,_z):return 0.
var args=OS.get_cmdline_user_args()
var g
var cam
func _initialize():run.call_deferred()

func detail(art,key):
 var stream=preload("res://vehicle_stream.gd").new()
 var docs=args[args.find("--docs")+1] if "--docs" in args else OS.get_environment("PWD").path_join("docs")
 for filename in DirAccess.get_files_at(docs):
  if filename.begins_with("vehicle-"+key+"-") and filename.ends_with(".bin"):
   var pack=FileAccess.get_file_as_bytes(docs.path_join(filename))
   var path=OS.get_user_data_dir().path_join("coach-%s.res"%Time.get_ticks_usec())
   var tmp=FileAccess.open(path,FileAccess.WRITE)
   if tmp:
    tmp.store_buffer(pack.decompress_dynamic(64*1024*1024,FileAccess.COMPRESSION_GZIP))
    tmp.close()
    if stream.install(key,path):
     stream.switch_mesh(g,art,key,true)
     return true
 return false

func take(id):
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 var out=id=="busdown"
 var key="privatebus" if out else "bus"
 var art=Fleet.mount(g,key)
 if not detail(art,key):
  push_error("Pass --docs with the absolute path to the web assets.")
  quit(1)
  return
 Door.pose(art,1.)
 var door=Door.entry(art)
 var seat=Vector3(.761,1.324,-.309)
 var entry=Vector3(2.22,0.,door)
 var p=ID.preset(7 if not out else 0)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 g.hero=m
 var b=preload("res://craft.gd").new()
 b.box(Vector3(0.,-.06,0.),Vector3(40.,.12,30.),Color("a47958"))
 b.flush(g)
 cam=Camera3D.new()
 g.add_child(cam)
 cam.current=true
 cam.near=.025
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("95c4c4")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e0edff")
 env.ambient_light_energy=.55
 cam.environment=env
 for light in [[Vector3(4.,3.6,-2.14),1.09,Color("fff0d7")],[Vector3(-1.36,2.1,1.5),.26,Color("ffe9c4")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
  if light[1]>.5:
   sun.shadow_enabled=true
   sun.directional_shadow_max_distance=8.
   sun.shadow_opacity=.62
   sun.shadow_bias=.037
   sun.shadow_normal_bias=.35
 await physics_frame
 for j in range(SHOTS[id][0]*2):
  var n=j/2
  var u=(.558-j*DT/5.65) if out else (.026+j*DT/7.9)
  var t=Stairs.progress(art,seat,clampf(u,0.,.61))
  Stairs.place(g,m,art,entry,seat,.896,t,out,DT)
  g.finish_clothes(m)
  if j%2:continue
  if "--check" in args and n!=SHOTS[id][1]:continue
  if "--preview" in args and n not in [0,12,20,25,31,38,44,53,61,71]:continue
  var rise=smoothstep(.2,.48,t)
  var aim=Vector3(1.22-.35*rise+.97*(1.-smoothstep(.01,.205,t)),.932+.675*rise,door)
  cam.position=aim+(Vector3(3.42,.33,-.612) if out else Vector3(3.19,.345,1.04))
  cam.look_at(aim)
  cam.fov=35.6
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_png(args[0].path_join("%s-%03d.png"%[id,n]))!=OK:
   quit(1)
   return
 print("CAPTURE ",id)
 g.free()

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 for id in SHOTS:
  if "--only" in args and id not in args:continue
  await take(id)
 quit()
