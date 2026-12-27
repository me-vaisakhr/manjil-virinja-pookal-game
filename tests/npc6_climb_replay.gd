extends SceneTree
# Matched engine replays, with a fixed-scale floor for reading foot travel.
const Identity=preload("res://identity.gd")
const Motion=preload("res://sand_motion.gd")
const Shift=preload("res://sand_shift.gd")
const Site=preload("res://sand_sites.gd")
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.
var g
var cam
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()

func block(parent,at,size,tint):
 var part=MeshInstance3D.new()
 part.mesh=BoxMesh.new()
 part.mesh.size=size
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(tint)
 mat.roughness=.96
 part.material_override=mat
 part.position=at
 parent.add_child(part)

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 root.msaa_3d=Viewport.MSAA_2X
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("263e41")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e6eeff")
 env.ambient_light_energy=.64
 cam=Camera3D.new()
 g.add_child(cam)
 cam.environment=env
 cam.current=true
 cam.fov=27.
 cam.near=.018
 cam.far=38.
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 for light in [[Vector3(1.7,2.6,-2.2),1.16,Color("fff3e4")],[Vector3(-1.3,1.7,2.7),.86,Color("fff9ec")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
  if light[0].x>0.:
   sun.shadow_enabled=true
   sun.directional_shadow_max_distance=6.2
   sun.shadow_bias=.045
   sun.shadow_normal_bias=.55
   sun.shadow_opacity=.79
 block(g,Vector3(0.,-.091,-7.),Vector3(30.,.182,42.),"546869")
 for j in range(-11,36):
  block(g,Vector3(0.,.0002,-j*.6),Vector3(16.,.0003,.009),"718686")
 for j in range(-8,9):
  block(g,Vector3(j*.6,.0004,-6.),Vector3(.009,.0003,30.),"677e7d")
 # Use the real site ladder and unloading route. Show the lorry bed as a
 # cutaway platform so the camera can see both knees clear the last rung.
 var site=Site.new()
 site.site=Vector3(0.,0.,-3.22)
 site.river=Vector3(8.,0.,0.)
 site._ladder(g)
 site.ladder.show()
 var shift=Shift.new()
 shift.sites=site
 shift.step_off=31.
 var p=Identity.preset(7)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.phase=.31
 block(g,Vector3(0.,1.849,-2.045),Vector3(1.92,.102,2.84),"b7854b")
 block(g,Vector3(0.,1.732,-2.07),Vector3(1.92,.12,2.84),"5b3831")
 var mark={}
 # 2 s of movement sampled at 36 Hz, shown at 24 fps.
 for n in 72:
  var clock=n/36.
  shift.unloading(g,mark,0,1.5+clock,(1.9-.942)/1.27)
  m.root.position=mark.world
  Motion.pose(g,m,mark.sand_action,mark.sand_t,clock)
  if "--preview" in args and n not in [0,6,12,18,24,30,36,42,48,54,60,66,71]:continue
  var aim=m.root.position+Vector3(0.,.74+.095*smoothstep(.67,.99,mark.sand_t),.02)
  var dir=Vector3(1.,.142,.4)
  cam.position=aim+dir.normalized()*4.52
  cam.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("climb-%03d.png"%n)
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE climb")
 g.free()
 quit()
