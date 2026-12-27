extends SceneTree
# Matched engine replays, with a fixed-scale floor for reading foot travel.
const Identity=preload("res://identity.gd")
const DT=1./48.
const SHOTS=[
 ["kneel",7,72],["floor",7,96],["water",7,100],["basket",7,100],
 ["entry",7,72],["crawl",7,72],["fit",16,72],["leather",5,72],["meal",11,96]]
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 var hero
 var stair_view=false
 func surface_height(_x,z):return clampf(-z/.94,0.,1.)*.34 if stair_view else 0.
var g
var cam
var stairs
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
 for shot in SHOTS:
  if "--only" in args and not shot[0] in args:continue
  await replay(shot[0],shot[1],shot[2])
 g.free()
 quit()

func replay(id,index,count):
 var p=Identity.preset(index)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 var h=m.root.scale.x
 m.pedestrian=true
 m.phase=.31
 g.hero=m
 var stage=Node3D.new()
 g.add_child(stage)
 if id!="crawl" and id!="entry":
  block(stage,Vector3(0.,-.091,0.),Vector3(30.,.182,42.),"546869")
  for j in range(-7,8):
   block(stage,Vector3(0.,.0002,-j*.6),Vector3(16.,.0003,.007),"718686")
   block(stage,Vector3(j*.6,.0004,0.),Vector3(.007,.0003,30.),"677e7d")
 if id=="meal" or id=="floor":
  block(stage,Vector3(0.,0.,-.19),Vector3(1.2,.005,1.24),"ba8149")
  for x in [-.55,.55]:block(stage,Vector3(x,.0029,-.19),Vector3(.024,.002,1.24),"6b3520")
 if id=="crawl":
  m.root.position.y=-.225-1.27*h
  for j in range(-12,13):
   block(stage,Vector3(-.88,-.225,j*.36),Vector3(.44,.008,.33),"5ca5a0")
  block(stage,Vector3(0.,-1.5,0.),Vector3(30.,.12,32.),"174f56")
 var actions=preload("res://event_actions.gd").new()
 var work=preload("res://family_work.gd").new()
 var swim=preload("res://swim_pose.gd").new()
 var jump=preload("res://swimming.gd").new()
 jump.vault=true
 jump.duration=1.43
 var job={"m":m,"task":"Working","trip":{"job":"Plantain grower" if id=="water" else "Market assistant"},"seed":0.,"greet":0.}
 for k in range(-60 if id=="crawl" else -6,count*2):
  var s=k*DT
  var t=clampf(s*24./count,0.,1.)
  var aim=Vector3(0.,.82,-.19)*h
  var dist=4.22*h
  var view=Vector3(1.,.125,-.46)
  var fold=smoothstep(.05,.47,t)-smoothstep(.57,.975,t)
  g.pose(m,DT,0.,2 if id in ["floor","meal"] and fold>0. else 0)
  match id:
   "fit","leather":
    aim=Vector3(0.,.125,-.06)*h
    view=Vector3(cos(PI*(.02+.94*t)),.39+.68*sin(t*PI),-sin(PI*(.02+.94*t)))
    dist=(1.17+.25*sin(PI*t))*h
   "kneel":
    var beat=clampf((s-.31)/2.05,0.,1.)
    var weight=smoothstep(.06,.46,beat)*(1.-smoothstep(.62,1.,beat))
    actions._kneel(g,m,{"kind":"flowers"},beat,weight)
    view=Vector3(.92,.21,-.54)
   "meal","floor":
    preload("res://event_guests.gd")._sit(g,m,fold)
    aim.z=-.1
    view=Vector3(.58,.27,-1.) if id=="meal" else Vector3(-1.,.24,-.66)
   "basket","water":
    var clock=(s-fposmod(p.seed,61.)*.174)/(.96+.018*(p.seed%7))
    work.pose(g,job,DT,clock)
    view=Vector3(.74,.25,-.88) if id=="basket" else Vector3(1.,.15,-.45)
    aim.z=-.24
   "entry":
    jump.air=jump.duration*(1.-lerpf(-.069,1.,t))
    jump.airborne(m)
    dist=5.05*h
    aim=Vector3(0.,.86,-.04)*h
    view=Vector3(.96,.11,-.7)
   "crawl":
    swim.pose(g,DT,1.,m,1.65,0.)
    aim=m.root.position+Vector3(0.,1.03,.18)
    dist=4.42*h
    view=Vector3(1.,.43,-.54)
  g.finish_clothes(m)
  if k<0 or k%2:continue
  var n=k/2
  if "--preview" in args and n%8!=0:continue
  cam.position=aim+view.normalized()*dist
  cam.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("%s-%03d.png"%[id,n])
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 m.root.hide()
 stage.free()
 print("CAPTURE ",id)
