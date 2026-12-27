extends SceneTree
# Replay a walking stride, glance, bench transition and floor sit.
# Pass an output folder and optionally --only followed by the desired shot names.
# --motion captures three matching shots at 24 samples per second.
const Identity=preload("res://identity.gd")
const Guest=preload("res://event_guests.gd")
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
 # Use the same player, gait phase, seated contacts and camera in every release.
 var p=Identity.preset(0)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 g.hero=m
 m.pedestrian=true
 var bench=preload("res://commons.gd").new()
 m.phase=.31
 var h=m.root.scale.y
 var props=Node3D.new()
 g.add_child(props)
 props.scale=Vector3.ONE*h
 block(props,Vector3(0,.39,.045),Vector3(1.34,.058,.34),"7f4d31")
 for x in [-.51,.51]:block(props,Vector3(x,.18,.046),Vector3(.055,.36,.26),"4f3423")
 props.hide()
 for i in 120:
  var speed=1.55 if i<54 else 0.
  m.root.position.z-=speed*DT
  g.pose(m,DT,speed)
  if i>=84:
   props.position=m.root.position
   props.show()
   var w=smoothstep(84.,112.,i)
   # Match the 35 cm approach from commons._on_bench. Track the
   # subject with the camera and offset the bench in the actor frame.
   if "--motion" in args:props.position.z+=.35*h*(1.-w)
   bench._lower(g,m,w,m.root.to_global(Vector3(0.,lerpf(.758,.52,w),0.)))
  if i>=75 and i<84:m.head.rotation=Vector3(.09,.938,.023)
  if "--motion" in args:
   # The three cuts keep the moving hem, head turn and bench in frame.
   # Use the same authored glance amplitude as the still comparison.
   if i>=54 and i<84:
    m.head.rotation=Vector3(.09,.938,.023)*smoothstep(56.,77.,i)
   g.finish_clothes(m)
   if i%2==0:
    var frame="frame%03d"%(i/2)
    if i<54:await take(m,frame,Vector3(0.,.555,0.),Vector3(.92,.18,.344),2.56)
    elif i<84:await take(m,frame,Vector3(0.,1.382,0.),Vector3(-.79,.12,1.),1.66)
    else:await take(m,frame,Vector3(0.,.549,-.17),Vector3(1.,.38,-.41),2.71)
   continue
  g.finish_clothes(m)
  if i==26:await take(m,"walk",Vector3(0.,.54,0.),Vector3(.59,.34,-1.),2.43)
  if i==37:await take(m,"step",Vector3(0.,.51,0.),Vector3(.92,.16,.344),2.36)
  if i==50:await take(m,"rear",Vector3(0.,.51,0.),Vector3(.36,.34,1.),2.53)
  if i==70:await take(m,"waist",Vector3(0.,.694,0.),Vector3(-1.,.79,-.221),1.49)
  if i==73:await take(m,"neck",Vector3(0.,1.389,0.),Vector3(.074,.19,1.),1.51)
  if i==78:await take(m,"turn",Vector3(0.,1.382,0.),Vector3(-.79,.12,1.),1.66)
  if i==80:await take(m,"front",Vector3(0.,1.382,0.),Vector3(.21,.15,-1.),1.74)
  if i==81:await take(m,"side",Vector3(0.,1.372,0.),Vector3(-1.,.27,-.41),1.74)
  if i==101:await take(m,"lower",Vector3(0.,.58,-.10),Vector3(.96,.42,-1.),2.6)
  if i==117:await take(m,"bench",Vector3(0.,.448,-.2),Vector3(.73,.47,-1.),2.4)
  if i==118:await take(m,"benchside",Vector3(0.,.44,-.186),Vector3(1.,.33,-.282),2.3)
 if "--motion" in args:
  g.free()
  quit()
  return
 props.hide()
 g.pose(m,DT,0.,2)
 Guest._sit(g,m,1.)
 g.finish_clothes(m)
 await take(m,"floor",Vector3(0.,.366,-.17),Vector3(.64,.52,-1.),2.3)
 await take(m,"floorside",Vector3(0.,.285,-.14),Vector3(-1.,.374,-.4),2.04)
 g.free()
 quit()

func take(m,id,local,direction,dist):
 if "--only" in args and not id in args:return
 var at=m.root.to_global(local)
 cam.position=at+direction.normalized()*dist*m.root.scale.x
 cam.look_at(at)
 await process_frame
 await RenderingServer.frame_post_draw
 if root.get_texture().get_image().save_png(args[0].path_join(id+".png"))!=OK:quit(1)
 print("CAPTURE ",id)
