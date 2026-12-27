extends SceneTree
# Same two street events in both packs. The quest flag and approaching
# taxi are the only triggers. Animation comes from the normal game scripts.
const DT=1./48.
const ID=preload("res://identity.gd")
const SCENES={"parcel":[76,35],"near":[72,34]}
class EmptySeats:
 var chosen=null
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
 g.passengers=EmptySeats.new()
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
 var carry=id=="parcel"
 var p=ID.preset(0 if carry else 7)
 var m=g.person(start,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.phase=.31
 g.hero=m
 if carry:
  m.avatar=true
  g.flags.bundle=true
  g.speed=1.19
 else:
  g.hero=g.person(start,p.shirt,p.cloth,p.hair,p.female,0.,p)
  g.hero.root.hide()
  m.pedestrian=true
  g.mode="drive"
  g.speed=5.6
  g.loan.key="taxi"
  g.loan.art=preload("res://fleet.gd").mount(g,"taxi")
  g.cast.erase(g.cafe.stall.keeper)
 await physics_frame
 for j in range(-14,SCENES[id][0]*2):
  var n=j/2
  var t=j*DT
  g.game_time+=DT
  g.incidents.people.clear_pose()
  if carry:
   m.root.position=start+Vector3(.42,0.,.63-t*g.speed)
   g.actor.position=m.root.position
   g.pos=g.actor.position
   g.pose(m,DT,g.speed)
   g.finish_people(DT)
  else:
   g.loan.art.position=start+Vector3(-1.37,.0,(t-1.74)*g.speed)
   g.pose(m,DT,0.)
   g.incidents._near(g)
   g.incidents.people.tick(g,DT)
   g.finish_clothes(m)
  if j<0 or j%2:continue
  if "--check" in args and n!=SCENES[id][1]:continue
  if "--preview" in args and n not in [0,18,24,28,SCENES[id][1],36,45,60,71]:continue
  var aim=m.root.position+(Vector3(0.,1.117,0.) if carry else Vector3(-.37,1.067,0.))
  g.cam.position=aim+(Vector3(.92,.236,-2.42) if carry else Vector3(1.74,.275,-3.34))
  g.cam.fov=32. if carry else 29.
  g.cam.look_at(aim)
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
