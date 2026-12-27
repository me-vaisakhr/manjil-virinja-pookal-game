extends SceneTree

# A matched view between two teachers at morning assembly. Both builds run
# the same routines, register, elapsed village minutes and 48 Hz pose steps.
const School=preload("res://school_day.gd")
const Craft=preload("res://craft.gd")
const DT=1./48.
class Village extends "res://cast.gd":
 var cam=Camera3D.new()
 var actor=Node3D.new()
 var distance_lod={"phone":false,"safe":false}
 var mins=555.4
 var day=1
 var test=false
 var pos=Vector3(-25.,.44,-34.)
 var raining=false
 var weather_amount=0.
 func surface_height(_x,_z):return .44

var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()

func stage(g):
 root.add_child(g)
 g.rng.seed=4866
 g.add_child(g.actor)
 g.actor.position=g.pos
 var cam=g.cam
 g.add_child(cam)
 cam.current=true
 cam.near=.018
 cam.far=24.
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 cam.fov=47.
 cam.position=Vector3(-25.,1.79,-33.96)
 cam.look_at(Vector3(-25.04,1.16,-36.34))
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 g.floor_forms=g.walls
 g.architecture=preload("res://building_finish.gd").material()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("92c6cb")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("edf3ff")
 env.ambient_light_energy=.5
 cam.environment=env
 g.sun=DirectionalLight3D.new()
 g.add_child(g.sun)
 g.sun.position=Vector3(-2.32,2.75,1.84)
 g.sun.look_at(Vector3.ZERO)
 g.sun.light_energy=.82
 g.sun.light_color=Color("ffebd3")
 g.sun.shadow_enabled=true
 g.sun.directional_shadow_max_distance=10.
 g.sun.shadow_bias=.028
 g.sun.shadow_normal_bias=.42
 g.sun.shadow_opacity=.67
 var rim=DirectionalLight3D.new()
 g.add_child(rim)
 rim.position=Vector3(1.95,1.4,-2.)
 rim.look_at(Vector3.ZERO)
 rim.light_energy=.32
 rim.light_color=Color("ffdbb5")
 var b=Craft.new()
 b.box(Vector3(-26.,.39,-37.),Vector3(46.,.10,15.),Color("b2794e"))
 b.flush(g)

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 var g=Village.new()
 stage(g)
 var s=School.new()
 s.rooms.build(g)
 s.pitch.build(g)
 s.people.build(g)
 for i in School.Cast.N:s.walkers.append({"p":s.ENTRANCE,"queue":[],"delay":0.,"transfer":null})
 s._bell(g,true)
 await physics_frame
 for j in range(192):
  var n=j/2
  s.clock=22.5+j*DT
  g.mins=550.+s.clock*School.STEP
  s.last_minute=g.mins
  for i in School.Cast.N:s._routine(i,DT)
  if j%2:continue
  if "--check" in args and n!=48:continue
  if "--preview" in args and n not in [0,26,36,48,72]:continue
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_png(args[0].path_join("assembly-%03d.png"%n))!=OK:
   quit(1)
   return
 print("CAPTURE assembly")
 quit()
