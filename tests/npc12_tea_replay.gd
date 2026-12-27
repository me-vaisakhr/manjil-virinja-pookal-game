extends SceneTree
# Same shop, rig, actor approach and camera in both packs. 48 Hz simulation
# and 24 fps output. First show the counter, then move in to see the grip.
const U=Vector3.UP
const DT=1./48.
class Village extends "res://cast.gd":
 var bazaar=preload("res://bazaar.gd").new()
 var actor=Node3D.new()
 var cam=Camera3D.new()
 var shops=preload("res://shop_hours.gd").new()
 var cafe=preload("res://cafe.gd").new()
 var waiter=preload("res://waiter.gd").new()
 var mins=650.
 var day=1
 var game_time=0.
 var mode="foot"
 var board={}
 var hero
 var test=true
 var pos=Vector3.ZERO
 var raining=false
 var weather_amount=0.
 func surface_height(_x,_z):return 0.

var args=OS.get_cmdline_user_args()
var g
var cam
func _initialize():run.call_deferred()

func lens(aim,offset,fov):
 cam.position=aim+offset
 cam.look_at(aim)
 cam.fov=fov

func stage():
 g=Village.new()
 root.add_child(g)
 g.rng.seed=4866
 g.add_child(g.actor)
 g.actor.position=Vector3(5.,0.,-3.)
 cam=g.cam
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
 env.ambient_light_energy=.51
 cam.environment=env
 g.sun=DirectionalLight3D.new()
 g.add_child(g.sun)
 var front=-1.
 g.sun.position=Vector3(-1.5,2.28,front*2.7)
 g.sun.look_at(Vector3.ZERO)
 g.sun.light_energy=.93
 g.sun.light_color=Color("ffebd3")
 g.sun.shadow_enabled=true
 g.sun.directional_shadow_max_distance=7.
 g.sun.shadow_bias=.028
 g.sun.shadow_normal_bias=.42
 g.sun.shadow_opacity=.67
 var rim=DirectionalLight3D.new()
 g.add_child(rim)
 rim.position=Vector3(1.95,1.4,-front*1.86)
 rim.look_at(Vector3.ZERO)
 rim.light_energy=.32
 rim.light_color=Color("ffdbb5")

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 stage()
 var s=g.cafe.stall
 s.setup(g)
 g.bazaar.setup(g)
 g.actor.position=s.point+Vector3(0.,0.,-2.7)
 await physics_frame
 for j in range(-18,288):
  g.game_time+=DT
  s.tick(g,DT)
  if j<0 or j%2:continue
  var n=j/2
  if "--check" in args and n!=96:continue
  if "--preview" in args and n not in [0,15,44,64,75,96,106,122,143]:continue
  var push=smoothstep(49.,81.,n)
  lens(s.keeper.root.global_position+U*(lerpf(1.285,1.255,push)-.064*smoothstep(110.,135.,n)),
   Vector3(0.,.27,-3.92).lerp(Vector3(-.31,.18,-2.29),push),lerpf(36.,30.,push))
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_png(args[0].path_join("tea-%03d.png"%n))!=OK:
   quit(1)
   return
 print("CAPTURE tea")
 g.free()
 quit()
