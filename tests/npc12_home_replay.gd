extends SceneTree
# Render the same portion of a family supper on both releases. No replay
# code controls the hands, head or tumbler.
const ID=preload("res://identity.gd")
const Rooms=preload("res://house_rooms.gd")
const Craft=preload("res://craft.gd")
const Home=preload("res://family_home.gd")
const DT=1./48.
class Village extends "res://cast.gd":
 var cam=Camera3D.new()
 var pos=Vector3.ZERO
 func surface_height(_x,_z):return 0.

func _initialize():run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 var g=Village.new()
 root.add_child(g)
 g.rng.seed=4866
 var cam=g.cam
 g.add_child(cam)
 cam.current=true
 cam.near=.018
 cam.far=15.
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 g.floor_forms=g.walls
 g.architecture=preload("res://building_finish.gd").material()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("87b9bc")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("edf3ff")
 env.ambient_light_energy=.57
 cam.environment=env
 var b=Craft.new()
 Rooms.exterior(b,Color("e0ad72"))
 Rooms._interior(b,0)
 var shell=b.flush(g)
 shell.material_override=g.architecture
 var light=OmniLight3D.new()
 g.add_child(light)
 light.position=Vector3(-1.32,2.02,-.38)
 light.omni_range=4.
 light.light_energy=1.37
 light.light_color=Color("ffebd3")
 light.shadow_enabled=true
 var p=ID.preset(0)
 p.footwear=2
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 var h={"frame":Transform3D.IDENTITY,"index":0}
 var a={"m":m,"task":"Eating","slot":0,"p":Home.station(h,0,"Eating"),"seed":417,"queue":[],"walking":false,"tool":null,"tool_kind":"","greet":0.,"mood":"neutral","pastime":"","needs":{"energy":.68}}
 h.family=[a]
 var home=Home.new()
 cam.position=Vector3(-1.95,1.43,.49)
 cam.look_at(Vector3(-.475,.832,-1.48))
 cam.fov=34.
 var start=(3./.274-.15)/(.94+.024*(p.seed%7))
 for j in 192:
  home.pose(g,h,a,DT,start+j*DT)
  home.props(g,h,true,false)
  if j%2:continue
  var n=j/2
  if "--check" in args and n!=51:continue
  if "--preview" in args and n not in [0,17,29,41,51,62,72,84,94]:continue
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_png(args[0].path_join("meal-%03d.png"%n))!=OK:
   quit(1)
   return
 print("CAPTURE meal")
 g.free()
 quit()
