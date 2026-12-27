extends SceneTree
# Identical, externally driven game replays for the two main packs.
const Identity=preload("res://identity.gd")
const Tailor=preload("res://tailor.gd")

const DT=1./48.
class Trial extends "res://cast.gd":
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
 for shot in [["sari",2],["scarf",6],["uniform",13]]:
  if "--only" in args and not shot[0] in args:continue
  await replay(shot[0],shot[1])
 g.free()
 quit()

func replay(id,index):
 var p=Identity.preset(index)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.pedestrian=true
 m.phase=.31
 var size0=m.root.scale.x
 for step in range(-28,144):
  var t=clampf(float(step)/141.,0.,1.)
  g.game_time=step*DT+1.
  var speed=1.22*(1.-smoothstep(.72,.9,t))
  m.root.position.z-=speed*DT
  g.pose(m,DT,speed)
  # A local gust followed by a lull. Use identical game inputs on both packs.
  var gust=smoothstep(.03,.32,t)-smoothstep(.58,.83,t)
  m.breeze=Vector3(.82,0.,.55)*gust
  Tailor.animate(m,g.game_time,m.stride*.62)
  g.finish_clothes(m)
  if step<0 or step%3:continue
  var n=step/3
  if "--preview" in args and n not in [0,8,16,24,32,40,47]:continue
  var camera=Vector3(-.29+.63*t,.08,1.).normalized()*2.24
  var goal=Vector3(.025,.928,.08)
  if id=="scarf":
   camera=Vector3(-.45+.90*t,.06,1.).normalized()*1.93
   goal=Vector3(.03,1.016,.12)
  elif id=="uniform":
   camera=Vector3(.69-.98*t,.15,-1.).normalized()*1.38
   goal=Vector3(0.,1.112,-.064)
  var aim=m.root.to_global(goal)
  cam.position=aim+camera*size0
  cam.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("%s-%03d.png"%[id,n])
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE ",id)
 m.root.hide()
