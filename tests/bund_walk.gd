extends SceneTree
# Replay the north bund approach at breakfast time and put the player
# directly on the return path. Exercise the actual gait, snack and detour.
const Jobs=preload("res://pedestrian_jobs.gd")
const Food=preload("res://refreshments.gd")
const Portrait=preload("res://portrait.gd")
const Looks=preload("res://identity.gd")
const Beds=preload("res://paddy_beds.gd")

class Trial extends "res://game.gd":
 func _ready():
  day=5
  mins=485.
  actor=CharacterBody3D.new()
  add_child(actor)
  add_child(sight.shield)
  add_child(damage.effects.cloud)
  add_child(damage.effects.light)
  walls=StaticBody3D.new()
  add_child(walls)
  # The real obstacles close to each walking lane.
  solid(14.42,-1.37,.62,.62)
  solid(8.,25.,.24,.24)
  solid(16.,26.,.56,.56)
  solid(18.,24.,.56,.56)

var failures=0
func _initialize():run.call_deferred()
func check(ok,label):
 if ok:return
 failures+=1
 if failures<10:printerr("FAIL ",label)

func exercise(hz,hungry,catch_up=false):
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=2197
 var m=g.person(Vector3.ZERO,g.teal,g.ivory,0,true,0.,Looks.preset(10))
 m.pedestrian=true
 var w={"who":"Radha","m":m,"speed":1.12}
 g.walker=[w]
 if not hungry:g.flags.last_meals={"Radha":g.day*1440.+630.}
 Jobs.setup(g,w,g.mins)
 w.index=3
 w.route=[w.plan[3].p,w.plan[4].p]
 m.root.position=w.route[0]
 m.root.rotation.y=-PI*.5
 g.actor.position=Vector3(14.5,0.,w.plan[3].p.z)
 g.pos=g.actor.position
 g.hero=g.person(g.pos,g.teal,g.ivory)
 g.cast=[m]
 var dt=1./hz
 var inspected=false
 var steps=0
 var feet=[]
 var bites={}
 var lowered=false
 var min_gap=INF
 var passed=false
 var previous
 var worst=0.
 var held=0
 var diner
 var visual_dt=0.
 var previous_pose=[]
 var samples=0
 var head_step=0.
 var worker_gap=INF
 var work_z=Beds.work_z(true)
 for i in range(45*hz):
  var old=m.root.position
  g.mins+=dt*.24
  g.game_time+=dt
  g._step_local(w,m,m.root,dt)
  g.umbrellas.tick_walker(g,w,dt)
  g.greetings.pass_by(g,w,dt)
  # Alternate frames with one and two web physics steps. finish_people
  # runs only on the first step, but the last step is what we see.
  visual_dt+=dt
  if not catch_up or i%3!=2:
   g.finish_people(visual_dt)
   visual_dt=0.
  g.hunger.tick(g,dt)
  for x in Beds.WORK_X:
   worker_gap=minf(worker_gap,Vector2(m.root.position.x-x,m.root.position.z-work_z).length())
  check(m.root.position.z>-.68,"walk through the north tree")
  # The second bend holds steady while her gaze tracks the water.
  if w.index==4 and w.working and w.elapsed>7. and w.elapsed<8.5 and (not catch_up or i%3!=1):
   var now=[-m.head.global_basis.z,m.head.global_position,m.body.global_position,m.hands[0].global_position,-m.wrap.global_basis.z]
   if previous_pose:
    samples+=1
    head_step=maxf(head_step,now[0].angle_to(previous_pose[0]))
    for j in range(1,now.size()):check(now[j].distance_to(previous_pose[j])<.006,"inspection flicker "+str(j))
   previous_pose=now
  if w.index==4 and w.working and not w.has("field_turn") and w.elapsed>1.3 and w.elapsed<=11.1:
   if feet.is_empty():feet=m.feet.map(func(f):return f.global_position)
   for j in 2:check(m.feet[j].global_position.distance_to(feet[j])<.004,"sliding during inspection or snack")
   if w.elapsed<4. and m.body.rotation.x<-.31 and m.head.rotation.x<-.3:
    inspected=true
    check(m.hands[0].global_position.y<.96 and m.hands[1].global_position.y<.96,"empty hand near face")
  if w.has("field_turn"):
   if maxf(m.feet[0].global_position.y,m.feet[1].global_position.y)>.09:steps+=1
  if not g.hunger.lunches.is_empty():
   check(inspected and w.index==4,"skipped inspection")
   diner=g.hunger.lunches[0].diner
   var fruit=diner._piece
   if fruit.is_visible_in_tree():
    check(diner._hand.visible and not m.hands[1].visible and fruit.get_node("BananaPeel").is_visible_in_tree(),"visible grip and peel")
    var count=0
    for n in fruit.get_children():
     if n.has_meta("piece") and n.is_visible_in_tree():count+=1
    if count==0:
     lowered=lowered or fruit.global_position.y<m.hips.global_position.y+.18
    else:
     var tip=fruit.to_global(Food.banana_point(count))
     # The last of the three bites must still extend past the thumb,
     # visible from a player looking down the bund in profile.
     var thumb=diner._hand.to_global(Vector3(-.055,.056,.008))
     check(Vector2(tip.y-thumb.y,tip.z-thumb.z).length()>.042,"fruit hidden by fist")
     held+=1
     var mouth=m.head.get_node("Portrait").to_global(Portrait._front(m.profile,0.,.059,.005))
     if tip.distance_to(mouth)<.005:bites[count]=true
   if previous!=null:worst=maxf(worst,previous.distance_to(m.hands[1].global_position))
   previous=m.hands[1].global_position
  if w.index==4 and not w.working:
   check(not m.get("field_inspection",false),"inspection continued into the walk")
   if old.x>19.25:check((-m.root.global_basis.z.normalized()).dot(Vector3.LEFT)>.99,"moving sideways on departure")
   min_gap=minf(min_gap,m.root.global_position.distance_to(g.actor.global_position))
   check(not m.get("holding_cup",false) and m.hands[1].visible,"grip lingered on walk")
   if m.root.position.x<13.:
    passed=true
    break
 check(inspected and steps>hz*.5,"inspection and pivot steps")
 check(passed and min_gap>.79,"yield and walk past player")
 check(worker_gap>.8,"walk through a hoe worker")
 check(samples>20 and head_step<deg_to_rad(2.),"head shiver during water check")
 check((bites.size()==3 and lowered and held>hz*5 and w.ate=="banana" and diner.wrist_error<.002 and worst*hz<2.8) if hungry else diner==null,"three bites, lower peel and resume")
 print(hz," Hz hungry ",hungry," catch-up ",catch_up," bites ",bites.size()," peak wrist speed ",worst*hz," minimum gap ",min_gap," worker gap ",worker_gap," gaze change (degrees) ",rad_to_deg(head_step))
 g.free()

func south_walk():
 var g=Trial.new()
 root.add_child(g)
 var m=g.person(Vector3.ZERO,g.teal,g.ivory,0,false,0.,Looks.preset(11))
 m.pedestrian=true
 var w={"who":"Babu","m":m,"speed":1.}
 g.walker=[w]
 Jobs.setup(g,w,g.mins)
 g.actor.position=Vector3(14.5,0.,w.plan[2].p.z)
 for i in range(90*30):
  g._step_local(w,m,m.root,1./30.)
  var p=Vector2(m.root.position.x,m.root.position.z)
  for x in Beds.WORK_X:check(p.distance_to(Vector2(x,Beds.work_z(false)))>.8,"south hoe station")
  for wall in g.walls.get_children():
   var d=(p-Vector2(wall.position.x,wall.position.z)).abs()
   check(maxf(d.x,d.y)>wall.shape.size.x*.5+.28,"south palm or pole")
  if w.abode:break
 check(w.abode,"walk both ways past player on south bund")
 g.free()

func run():
 exercise(60,true)
 exercise(30,true)
 exercise(30,true,true)
 exercise(30,false,true)
 south_walk()
 print("Bund walk failures ",failures)
 quit(int(failures>0))
