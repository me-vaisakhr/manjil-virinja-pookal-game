extends SceneTree
# Matched engine replays, with a fixed-scale floor for reading foot travel.
const Identity=preload("res://identity.gd")
const DT=1./48.
const SHOTS=[
 ["walk",11,1.22],["run",7,4.7],["turn",7,1.55],["brake",13,2.7],
 ["elder",4,1.15],["child",13,1.15],["bare",11,1.37],["sole",16,1.42],
 ["up",7,.82],["down",7,.82],["sari",5,1.2],["pivot",7,0.]]
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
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
 block(g,Vector3(0.,-.091,-7.),Vector3(30.,.182,42.),"546869")
 for j in range(-11,36):
  block(g,Vector3(0.,.0002,-j*.6),Vector3(16.,.0003,.009),"718686")
 for j in range(-8,9):
  block(g,Vector3(j*.6,.0004,-6.),Vector3(.009,.0003,30.),"677e7d")
 stairs=Node3D.new()
 g.add_child(stairs)
 for j in 4:
  var y=g.verandas.height(j)
  var length=.31 if j<3 else 5.
  block(stairs,Vector3(0.,y*.5,-.31*j-length*.5),Vector3(1.64,y,length),"a87958")
  block(stairs,Vector3(0.,y-.01,-.31*j-.006),Vector3(1.642,.019,.013),"e1bb88")
 for shot in SHOTS:
  if "--only" in args and not shot[0] in args:continue
  await replay(shot[0],shot[1],shot[2])
 g.free()
 quit()

func replay(id,index,pace):
 var p=Identity.preset(index)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 var h=m.root.scale.x
 m.pedestrian=true
 m.phase=.31
 var flight=id in ["up","down"]
 g.stair_view=flight
 stairs.visible=flight
 g.verandas.runs.clear()
 if flight:
  g.verandas.add(Vector3(0.,0.,-.94),Basis.IDENTITY,1.)
  m.avatar=true
 for k in range(-24,144):
  var s=k*DT
  var t=clampf(s/3.,0.,1.)
  var speed=pace
  var angle=0.
  if id=="turn":angle=1.86*smoothstep(.62,1.92,s)-1.1*smoothstep(2.,2.94,s)
  if id=="pivot":angle=1.91*smoothstep(.43,1.31,s)-2.52*smoothstep(1.63,2.64,s)
  if id=="brake":speed*=smoothstep(.11,.37,s)-smoothstep(1.66,1.94,s)
  if flight:
   angle=PI if id=="down" else 0.
   m.root.position.z=(-1.7+pace*s) if id=="down" else (.76-pace*s)
   m.root.position.y=g.surface_height(0.,m.root.position.z)
  else:m.root.position+=Vector3(-sin(angle),0.,-cos(angle))*speed*DT
  m.root.rotation.y=angle
  g.pose(m,DT,speed)
  g.finish_clothes(m)
  if k<0 or k%2:continue
  var n=k/2
  if "--preview" in args and n not in [0,7,13,20,28,34,40,48,52,61,68,71]:continue
  var aim=m.root.position+Vector3.UP*.841*h
  var dist=4.2*h
  var view=Vector3(1.,.095,-.33)
  if id=="walk":view=Vector3(1.,.106,-.91+.88*t)
  if id=="turn" or id=="pivot":view=Vector3(.72,.17,-.86)
  if id=="sari":view=Vector3(-.59,.113,1.)
  if id=="run":view=Vector3(1.,.064,-.19)
  if id in ["bare","sole"]:
   aim=m.root.position+Vector3(0.,.252,-.046)*h
   view=Vector3(1.,.08,-.08)
   dist=1.61*h
  if flight:
   view=Vector3(1.,.19,.34)
   dist=4.45*h
  cam.position=aim+view.normalized()*dist
  cam.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("%s-%03d.png"%[id,n])
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE ",id)
 m.root.hide()
