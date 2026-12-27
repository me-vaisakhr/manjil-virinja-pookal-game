extends SceneTree
# Actual bicycle rig and live pedal solver. Capture the same actor, cadence,
# turn and camera move against the H3 and H4 packs.
const Identity=preload("res://identity.gd")
const DT=1./48.
class Trial extends "res://game.gd":
 func _ready():
  set_process(false)
  set_physics_process(false)

var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()
func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 root.msaa_3d=Viewport.MSAA_4X
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("284044")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e6eeff")
 env.ambient_light_energy=.59
 var camera=Camera3D.new()
 g.add_child(camera)
 camera.environment=env
 camera.current=true
 camera.fov=29.
 camera.near=.015
 camera.keep_aspect=Camera3D.KEEP_HEIGHT
 for light in [[Vector3(1.7,2.6,-2.2),1.22,Color("fff3e4")],[Vector3(-1.3,1.7,2.7),.86,Color("fff9ec")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
 var p=Identity.preset(int(args[args.find("--preset")+1]) if "--preset" in args else 11)
 g.hero=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 g.hero.phase=.31
 g.vehicles()
 g.bus.hide()
 g.canoe.hide()
 g.mode="bike"
 g.bicycle.position=Vector3(200.,0.,0.)
 g.cycle_stand.update(g,.4)
 for i in range(-24,144):
  var t=i/144.
  g.crank=t*TAU*2.+.21
  g.fork.rotation.y=.11*sin(t*TAU)
  for wheel in g.wheels:wheel.rotation.x=-g.crank*2.25
  g.pose(g.hero,DT,3.,1)
  g.pedal_pose()
  for k in 2:g.reach_hand(g.hero,k,g.fork.to_global(Vector3((-.324 if k==0 else .324),.287,.132)))
  g.finish_clothes(g.hero)
  if i<0 or i%3:continue
  var n=i/3
  if "--preview" in args and n not in [0,6,12,18,24,30,36,42,47]:continue
  if "--preview" in args and g.hero.has("cycle_drape"):print("KNEES ",n," ",g.hero.cycle_drape.to_local(g.hero.knees[0].global_position)," ",g.hero.cycle_drape.to_local(g.hero.knees[1].global_position))
  var angle=.49+.63*t
  var aim=g.bicycle.position+Vector3(0.,.883,.051)
  var offset=Vector3(sin(angle),-.114,-cos(angle)).normalized()*1.385
  camera.position=aim+offset
  camera.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("cycle-%03d.png"%n)
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE cycle")
 # The trial skips world setup, leaving these nodes unparented.
 g.sight.shield.free()
 g.damage.effects.light.free()
 g.damage.effects.cloud.free()
 g.free()
 quit()
