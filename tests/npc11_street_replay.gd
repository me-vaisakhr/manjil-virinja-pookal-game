extends SceneTree
# Same three waiting riders, clock and approach in both versions.
# Isolate wait_pose by skipping the transport network and its timetable.
const DT=1./48.
const ID=preload("res://identity.gd")
const SCENES={"queue":[96,40]}
class Queue extends "res://passengers.gd":
 func _init(village):g=village
 func candidate():return null
class Trial extends "res://game.gd":
 func _ready():
  set_process(false)
  set_physics_process(false)
 func surface_height(_x,_z):return 0.
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()

func take(id):
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=426
 g.test=true
 g.passengers=Queue.new(g)
 g.cam=Camera3D.new()
 g.actor=CharacterBody3D.new()
 g.add_child(g.actor)
 g.add_child(g.cam)
 g.cam.near=.035
 g.cam.far=30.
 g.cam.current=true
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 g.floor_forms=g.walls
 g.architecture=preload("res://building_finish.gd").material()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("93c9ce")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e8f3ff")
 env.ambient_light_energy=.51
 g.cam.environment=env
 for entry in [[Vector3(-2.,3.,-3.),.94,Color("ffecd6")],[Vector3(2.,1.,3.),.38,Color("ffe2c2")]]:
  var sun=DirectionalLight3D.new()
  g.add_child(sun)
  sun.position=entry[0]
  sun.look_at(Vector3.ZERO)
  sun.light_color=entry[2]
  sun.light_energy=entry[1]
  if entry[1]>.6:
   g.sun=sun
   sun.shadow_enabled=true
   sun.directional_shadow_max_distance=9.
   sun.shadow_bias=.026
   sun.shadow_normal_bias=.42
   sun.shadow_opacity=.68
 g.cafe.stall.setup(g)
 var b=preload("res://craft.gd").new()
 b.box(Vector3(0.,-.06,0.),Vector3(40.,.12,38.),Color("ad764e"))
 var start=g.cafe.stall.point-Vector3(0.,.026,1.)
 b.flush(g,start)
 g.bus=Node3D.new()
 g.add_child(g.bus)
 var aim=start+Vector3(.0,1.05,.0)
 g.cam.position=aim+Vector3(.9,.33,-3.57)
 g.cam.fov=34.
 g.cam.look_at(aim)
 g.actor.position=g.cam.position
 g.pos=g.actor.position
 for n in 3:
  var p=ID.preset([1,0,2][n])
  var place=start+Vector3((1.-n)*.838,.0,[.26,-.028,.06][n])
  var r=g.passengers.new_rider(["Mani","Ramesh","Janaki"][n],"bus",place,p.shirt,p.cloth,p.female,Vector3.ZERO,.889,p)
  r.m.root.rotation.y=[.19,-.09,-.57][n]
  g.passengers.calls.append(r)
 g.hero=g.person(g.pos,g.ivory,g.teal)
 g.hero.root.hide()
 g.cast.erase(g.cafe.stall.keeper)
 await physics_frame
 for j in range(-12,SCENES[id][0]*2):
  var n=j/2
  var t=j*DT
  g.game_time=135.37+t
  g.bus.position=start+Vector3(22.-t*3.5,0.,-3.)
  g.bus_speed=3.5
  for r in g.passengers.calls:
   r.greet=maxf(0.,r.greet-DT)
   g.passengers.wait_pose(r,DT)
  g.finish_people(DT)
  if j<0 or j%2:continue
  if "--check" in args and n!=SCENES[id][1]:continue
  if "--preview" in args and n not in [0,20,40,54,70,86,95]:continue
  await process_frame
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_png(args[0].path_join("%s-%03d.png"%[id,n]))!=OK:quit(1);return
 print("CAPTURE ",id)
 g.sight.shield.free()
 g.damage.effects.light.free()
 g.damage.effects.cloud.free()
 g.free()
func run():
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 for id in SCENES:
  if "--only" in args and id not in args:continue
  await take(id)
 quit()
