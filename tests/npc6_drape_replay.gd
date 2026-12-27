extends SceneTree
# Repeat the H6 mat transition closer to the garment. The camera and
# root transforms are identical between packs, including at H6 frame 031.
const Identity=preload("res://identity.gd")
const Guest=preload("res://event_guests.gd")
const Home=preload("res://family_home.gd")
const DT=1./48.
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 var hero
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
 block(g,Vector3(0.,-.091,0.),Vector3(30.,.182,42.),"546869")
 for j in range(-7,8):
  block(g,Vector3(0.,.0002,-j*.6),Vector3(16.,.0003,.007),"718686")
  block(g,Vector3(j*.6,.0004,0.),Vector3(.007,.0003,30.),"677e7d")
 block(g,Vector3(0.,0.,-.19),Vector3(1.2,.005,1.24),"ba8149")
 for x in [-.55,.55]:block(g,Vector3(x,.0029,-.19),Vector3(.024,.002,1.24),"6b3520")
 for id in ["fold","left","right","rear","long","lungi","reach"]:
  if "--only" in args and not id in args:continue
  var p=Identity.preset(3 if id=="lungi" else 11)
  if id=="long":p=Identity.switch_fold(p)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  g.hero=m
  m.pedestrian=true
  m.phase=.31
  var h=m.root.scale.y
  for i in range(-6,192):
   var n=i/2
   var t=clampf(i/192.,0.,1.)
   var w=smoothstep(.05,.47,t)-smoothstep(.57,.975,t)
   g.pose(m,DT,0.,2 if w>0. or id=="reach" else 0)
   if id=="reach":Home._eat(g,m,t*3.65)
   else:Guest._sit(g,m,w)
   g.finish_clothes(m)
   if i<0 or i%2:continue
   if "--preview" in args and n not in [12,16,20,22,24,26,28,30,31,33,35,38,41,46]:continue
   if "--check" in args and n not in [21,26,31,32,33,34,35,36,37,38,39,40,41,46]:continue
   var aim=m.hips.global_position+Vector3(0.,-.135+.192*w,-.118-.034*w)*h
   var view=Vector3(.58,.27,-1.)
   if id=="left":view=Vector3(-1.,.265,-.47)
   if id=="right":view=Vector3(1.,.16,-.13)
   if id=="rear":view=Vector3(-.6,.205,1.)
   if id=="lungi" or id=="long":view=Vector3(-.52,.32,-1.)
   if id=="reach":
    aim=Vector3(0.,.42,-.172)*h
    view=Vector3(.92,.26,-1.)
   cam.position=aim+view.normalized()*(2.51 if id=="reach" else 2.06)*h
   cam.look_at(aim)
   await process_frame
   await RenderingServer.frame_post_draw
   var file=args[0].path_join("%s-%03d.png"%[id,n])
   if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
  m.root.free()
  print("CAPTURE ",id)
 g.free()
 quit()
