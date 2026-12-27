extends SceneTree
# Identical, externally driven game replays for the two main packs.
const Identity=preload("res://identity.gd")
const DT=1./48.
class Trial extends "res://cast.gd":
 var hero
 var mins=565.
 var game_time=0.
 func building_y(_x,_z):return 0.
 func surface_height(_x,_z):return 0.
var g
var cam
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()

func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 root.msaa_3d=Viewport.MSAA_4X
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("284044")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e6eeff")
 env.ambient_light_energy=.60
 cam=Camera3D.new()
 g.add_child(cam)
 cam.environment=env
 cam.current=true
 cam.fov=28.
 cam.near=.01
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 for light in [[Vector3(1.7,2.6,-2.2),1.16,Color("fff3e4")],[Vector3(-1.3,1.7,2.7),.86,Color("fff9ec")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=light[0]
  sun.look_at(Vector3.ZERO)
  sun.light_energy=light[1]
  sun.light_color=light[2]
 g.hero={"root":g}
 for shot in [["fold",11],["long",0],["lungi",1],["sit",11],["run",11],["rear",11],["side",0],["stop",11],["stairs",11],["lower",11],["school",14],["sprint",0],["kara",16]]:
  if "--only" in args and not shot[0] in args:continue
  await replay(shot[0],shot[1])
 g.free()
 quit()

func replay(id,index):
 var p=Identity.preset(index)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 print(id," ",p.bottom," ",p.folded," ",p.border)
 m.phase=.31
 m.pedestrian=true
 var size0=m.root.scale.x
 var bench=preload("res://commons.gd").new()
 if id=="lower":g.hero=m
 if id=="stairs":
  m.avatar=true
  g.verandas.add(Vector3(0.,0.,-.94),Basis.IDENTITY,1.)
  m.root.position.z=.67
 for step in range(-24,144):
  var t=clampf(float(step)/141.,0.,1.)
  g.game_time=step*DT+1.
  var speed=4.27 if id=="run" else (0. if id=="sit" else 1.24)
  if id=="stairs":speed=.66
  if id=="sprint":speed=4.5
  if id=="lower":speed=0.
  if id=="stop":
   speed*=1.-smoothstep(.35,.66,t)
   m.root.rotation.y=1.2*smoothstep(.1,.52,t)
  m.root.position.z-=speed*DT
  if id=="stairs":m.root.position.y=clampf(-m.root.position.z/.94,0.,1.)*.34
  m.breeze=Vector3(.27*sin(5.2*t),0.,.14)
  g.pose(m,DT,speed,2 if id=="sit" else 0)
  if id=="sit":g.rest_lap(m)
  if id=="lower":
   var w=smoothstep(.06,.41,t)-smoothstep(.61,.95,t)
   bench._lower(g,m,w,m.root.to_global(Vector3(0.,lerpf(.79,.52,w),0.)))
  g.finish_clothes(m)
  if step<0 or step%3:continue
  var n=step/3
  if "--preview" in args and n not in [0,7,14,22,29,38,47]:continue
  var aim=m.root.to_global(Vector3(0.,.61 if p.folded else .49,0.))
  var angle=lerpf(-.56,.81,t)
  var dist=1.68 if p.folded else 2.2
  if id=="sit":
   aim=m.hips.global_position+Vector3(0.,-.046,-.14)*size0
   dist=1.59
   angle=lerpf(-.6,1.46,t)
  if id=="lower":
   aim=m.hips.global_position+Vector3(0.,-.094,-.145)*size0
   angle=lerpf(.21,1.25,t)
   dist=1.84
  if id=="stairs":angle=.58+.77*t
  if id=="rear":angle=1.28+2.28*t
  if id=="side":angle=-1.45-2.12*t
  if id=="run":dist=2.1
  cam.position=aim+Vector3(sin(angle),.47 if id=="sit" else .13,-cos(angle)).normalized()*dist*size0
  cam.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("%s-%03d.png"%[id,n])
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE ",id)
 m.root.hide()
