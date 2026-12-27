extends SceneTree
# Paired replays use the actual controllers, meshes and props from each
# pack. Stage the same time, customer, task and energy on the two sides.
const ID=preload("res://identity.gd")
const School=preload("res://school_day.gd")
const Rooms=preload("res://campus_rooms.gd")
const Home=preload("res://house_rooms.gd")
const Craft=preload("res://craft.gd")
const Family=preload("res://family_cast.gd")
const Jobs=preload("res://pedestrian_jobs.gd")
const U=Vector3.UP
const DT=1./48.
const SCENES={"market":[84,36],"school":[104,42],"sweep":[90,42],"tea":[78,20],"rest":[96,46],"sun":[90,37]}
class Village extends "res://cast.gd":
 var bazaar=preload("res://bazaar.gd").new()
 var actor=Node3D.new()
 var cam=Camera3D.new()
 var shops=preload("res://shop_hours.gd").new()
 var cafe=preload("res://cafe.gd").new()
 var waiter=preload("res://waiter.gd").new()
 var mins=650.
 var day=1
 var game_time=0.
 var mode="foot"
 var board={}
 var hero
 var test=true
 var pos=Vector3.ZERO
 var raining=false
 var weather_amount=0.
 func surface_height(_x,_z):return 0.

var args=OS.get_cmdline_user_args()
var g
var cam
func _initialize():run.call_deferred()

func lens(aim,offset,fov):
 cam.position=aim+offset
 cam.look_at(aim)
 cam.fov=fov

func stage(id):
 g=Village.new()
 root.add_child(g)
 g.rng.seed=4866
 g.add_child(g.actor)
 g.actor.position=Vector3(5.,0.,-3.)
 cam=g.cam
 g.add_child(cam)
 cam.current=true
 cam.near=.018
 cam.far=15.
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 g.floor_forms=g.walls
 g.architecture=preload("res://building_finish.gd").material()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("87b9bc")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("edf3ff")
 env.ambient_light_energy=.44 if id!="school" else .55
 cam.environment=env
 g.sun=DirectionalLight3D.new()
 g.add_child(g.sun)
 var front=1. if id in ["sweep","rest"] else -1.
 g.sun.position=Vector3(-1.5,2.28,front*2.7)
 g.sun.look_at(Vector3.ZERO)
 g.sun.light_energy=1.09 if id=="sun" else .83
 g.sun.light_color=Color("ffebd3")
 g.sun.shadow_enabled=true
 g.sun.directional_shadow_max_distance=7.
 g.sun.shadow_bias=.028
 g.sun.shadow_normal_bias=.42
 g.sun.shadow_opacity=.67
 var rim=DirectionalLight3D.new()
 g.add_child(rim)
 rim.position=Vector3(1.95,1.4,-front*1.86)
 rim.look_at(Vector3.ZERO)
 rim.light_energy=.32
 rim.light_color=Color("ffdbb5")

func house(rest):
 var b=Craft.new()
 var frame=Transform3D(Basis.IDENTITY,Vector3(0.,-.35,2.342) if rest else Vector3(1.18,0.,-3.16))
 Home.exterior(b,Color("e0ad72"))
 Home._interior(b,0)
 var shell=b.flush(g,frame.origin)
 shell.material_override=g.architecture
 if not rest:
  b=Craft.new()
  b.box(Vector3(0.,-.062,0.),Vector3(19.,.12,16.),Color("a6754e"))
  b.box(Vector3(1.,.09,-1.55),Vector3(1.68,.18,.61),Color("95452e"))
  b.box(Vector3(1.,.239,-1.73),Vector3(1.68,.13,.36),Color("8b422a"))
  b.flush(g)
 return {"index":0,"frame":frame}

func pupil():
 var s=School.new()
 s.rooms.build(g)
 s.people.build(g)
 s.current_day=1
 s.last_minute=590.
 s.stage="Lessons"
 s.slot="1"
 for i in 45:
  var p=Rooms.seat(i/8,i%8) if i<40 else Rooms.teacher(i-40)
  s.walkers.append({"p":p,"attends":true,"delay":0.,"dismissal":930.,"transfer":null,"queue":[]})
 for r in 5:s.actions.states.append({"phase":"lesson"})
 var centre=(Rooms.seat(0,0)+Rooms.seat(0,2))*.5
 lens(centre+U*.76,Vector3(-.016,.42,-1.84),54.)
 return s

func take(id):
 stage(id)
 var fam=Family.new()
 var home=preload("res://family_home.gd").new()
 var m
 var h
 var a
 var s
 if id=="school":
  s=pupil()
 elif id in ["market","tea"]:
  if id=="tea":
   g.cafe.stall.setup(g)
   s=g.cafe.stall
   lens(s.keeper.root.global_position+U*1.22,Vector3(-.33,.37,-3.18),31.)
  else:
   g.bazaar.setup(g)
   s=g.bazaar.sites.produce
   lens(s.keeper.root.global_position+U*1.2,Vector3(-.42,.25,-2.56),31.)
  g.actor.position=s.point
 else:
  var rest=id=="rest"
  var p=ID.preset(7 if rest else (0 if id=="sun" else 2))
  m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,PI if id!="sun" else 0.,p)
  m.pedestrian=true
  m.phase=.31
  g.hero=m
  if id=="sun":
   g.cafe.stall.setup(g)
   m.root.position=g.cafe.stall.point+Vector3(-.83,-.026,-.84)
   g.actor.position=m.root.position+Vector3(0.,0.,-4.)
   a={"m":m}
   lens(m.root.position+U*1.274,Vector3(-.88,.15,-2.55),28.)
  else:
   h=house(rest)
   a={"m":m,"task":"Resting" if rest else "Sweeping","slot":0,"p":Vector3.ZERO,"seed":417,"walking":false,"tool":null,"tool_kind":"","greet":0.,"mood":"neutral","pastime":"","needs":{"energy":.24}}
   if rest:lens(Vector3(0.,.978,0.),Vector3(.87,.24,3.6),31.)
   else:lens(Vector3(0.,.836,.23),Vector3(-1.42,.38,3.45),29.)
 await physics_frame
 for j in range(SCENES[id][0]*2):
  var t=j*DT
  var n=j/2
  g.game_time+=DT
  match id:
   "market":g.bazaar.tick(g)
   "tea":s.tick(g,DT)
   "school":
    s.clock=26.2+t
    for k in [0,2,4,6]:s._routine(k,DT)
   "sweep":
    g.pose(m,DT,0.)
    fam.animate(g,h,a,t,DT)
    g.finish_clothes(m)
   "rest":home.pose(g,h,a,DT,t)
   "sun":
    g.pose(m,DT,0.)
    m.head.rotation=Vector3.ZERO
    Jobs.gesture(a,"look",t,8.-t,g)
    g.small_motion(m,DT,false,false,true)
    g.finish_clothes(m)
  if j%2:continue
  if "--check" in args and n!=SCENES[id][1]:continue
  if "--preview" in args and n not in [0,17,29,SCENES[id][1],48,62,72]:continue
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
