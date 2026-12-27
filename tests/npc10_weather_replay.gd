extends SceneTree
# A free walker at the tea stall. The same spray sheet and ballistic
# delay are replayed on the old and new rig from the same roadside point.
const ID=preload("res://identity.gd")
const Rain=preload("res://rain_reaction.gd")
const U=Vector3.UP
const DT=1./48.
const SCENES={"rain":[84,60],"spray":[84,34]}
class Village extends "res://cast.gd":
 var actor=Node3D.new()
 var cam=Camera3D.new()
 var cafe=preload("res://cafe.gd").new()
 var shops=preload("res://shop_hours.gd").new()
 var waiter=preload("res://waiter.gd").new()
 var umbrellas=preload("res://umbrella.gd").new()
 var rain_cover=preload("res://rain_cover.gd").new()
 var atmosphere={"sun_axis":Vector3(-.4,.72,-.3)}
 var mins=650.
 var day=1
 var game_time=0.
 var mode="foot"
 var board={}
 var hero={}
 var use_view=false
 var test=true
 var pos=Vector3.ZERO
 var raining=true
 var weather_amount=1.
 func surface_height(_x,_z):return 0.

var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()
func take(id):
 var g=Village.new()
 root.add_child(g)
 g.rng.seed=4866
 g.add_child(g.actor)
 var cam=g.cam
 g.add_child(cam)
 cam.current=true
 cam.near=.018
 cam.far=15.
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 g.floor_forms=g.walls
 g.architecture=preload("res://building_finish.gd").material()
 g.architecture.set_shader_parameter("damp",.92)
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("87b9bc")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e1efff")
 env.ambient_light_energy=.59
 cam.environment=env
 g.sun=DirectionalLight3D.new()
 g.add_child(g.sun)
 g.sun.position=Vector3(-1.5,2.28,-2.7)
 g.sun.look_at(Vector3.ZERO)
 g.sun.light_energy=.6
 g.sun.light_color=Color("fff6eb")
 g.sun.shadow_enabled=true
 g.sun.directional_shadow_max_distance=7.
 g.sun.shadow_bias=.028
 g.sun.shadow_normal_bias=.42
 g.sun.shadow_opacity=.53
 var rim=DirectionalLight3D.new()
 g.add_child(rim)
 rim.position=Vector3(1.95,1.4,1.86)
 rim.look_at(Vector3.ZERO)
 rim.light_energy=.36
 rim.light_color=Color("c8ebfc")
 var rain=id=="rain"
 var p=ID.preset(0 if rain else 7)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.pedestrian=true
 m.phase=.31
 g.walker.append({"m":m})
 g.cafe.stall.setup(g)
 m.root.position=g.cafe.stall.point+Vector3(-.83,-.026,-.94)
 g.actor.position=m.root.position+Vector3(0.,0.,-4.)
 var aim=m.root.position+U*(1.281 if rain else 1.032)
 cam.position=aim+(Vector3(-.51,.184,-2.42) if rain else Vector3(-1.64,.22,-3.31))
 cam.look_at(aim)
 cam.fov=31. if rain else 32.
 g.water_mat=ShaderMaterial.new()
 g.water_mat.shader=preload("res://river_surface.gdshader")
 g.water_mat.set_shader_parameter("water_detail",2)
 g.water_mat.set_shader_parameter("currents",g.gust_tile)
 var weather=Rain.new()
 var source=m.root.position-Vector3.RIGHT*1.77
 var burst=g.monsoon.spray_fx
 if not rain:
  g.raining=false
  g.weather_amount=.065
  g.b.box(m.root.position+Vector3.DOWN*.075,Vector3(28.,.14,19.),Color("454b53"))
  g.b.flush(g)
 await physics_frame
 for j in range(SCENES[id][0]*2):
  var n=j/2
  g.game_time+=DT
  weather.clear_pose()
  weather.seen.clear()
  g.pose(m,DT,0.)
  m.head.rotation=Vector3.ZERO
  g.small_motion(m,DT)
  g.finish_clothes(m)
  if rain:
   weather.intensity=g.weather_amount
   weather.age=g.game_time
   weather._react(g,m,true,true)
  else:
   if j in [44,47,50]:
    var at=source+Vector3.FORWARD*(j-47)*.157
    burst.burst(g,at,Vector3.RIGHT,Vector3.FORWARD,10.4,1.,false)
    g.monsoon.hit(m,at,Vector3.RIGHT,Vector3.FORWARD,5.3,5.75)
   burst.tick(g,DT)
   g.monsoon.react(g,DT)
  if j%2:continue
  if "--check" in args and n!=SCENES[id][1]:continue
  if "--preview" in args and n not in [0,17,29,31,SCENES[id][1],37,42,48,53,60,72]:continue
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_png(args[0].path_join("%s-%03d.png"%[id,n]))!=OK:
   quit(1)
   return
 print("CAPTURE ",id)
 g.free()
func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 for id in SCENES:
  if "--only" in args and id not in args:continue
  await take(id)
 quit()
