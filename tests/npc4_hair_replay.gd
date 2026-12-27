extends SceneTree
# Wind, head turns and a brief recovery on the same game rig. This
# replay also runs as an external script against the unmodified H3 pack.
const Identity=preload("res://identity.gd")
const Hair=preload("res://hair14.gd")
const DT=1./48.
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.
func _initialize():run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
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
 env.ambient_light_energy=.63
 var cam=Camera3D.new()
 g.add_child(cam)
 cam.environment=env
 cam.current=true
 cam.fov=28.
 cam.near=.01
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 for light in [[Vector3(-1.8,2.6,2.1),1.19,Color("fff3e4")],[Vector3(1.4,1.7,-2.7),1.,Color("fff9ec")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
 var who=10 if "--loose" in args else (14 if "--school" in args else 5)
 var p=Identity.preset(who)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.phase=.31
 var h=m.root.scale.x
 var target=Vector3(0.,1.455,.094)
 cam.position=(target+Vector3(.085,.045,1.31))*h
 cam.look_at(target*h)
 for k in range(-24,144):
  var t=k*DT
  g.pose(m,DT,0.)
  var gust=smoothstep(.055,.47,t)-smoothstep(1.1,1.76,t)
  var back=smoothstep(1.11,1.83,t)-smoothstep(1.94,2.52,t)
  m.breeze=Vector3(.946*gust-.945*back,0.,.244*(gust+back))
  var glance=smoothstep(.39,.75,t)-smoothstep(.78,1.14,t)
  var turn=smoothstep(1.25,1.76,t)-smoothstep(1.79,2.14,t)
  m.head.rotation=Vector3(.036*glance,-.32*glance+.29*turn,.038*turn-.02*glance)
  Hair.animate(m,t,0.)
  g.finish_clothes(m)
  if k<0 or k%3:continue
  var n=k/3
  if "--preview" in args and n not in [0,8,14,18,24,32,36,41,47]:continue
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("hair-%03d.png"%n)
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE hair ",who)
 g.free()
 quit()
