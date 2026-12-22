extends SceneTree
# Hold traffic on the road so that the length of the wait does not
# depend on the other drivers. The shift and household rigs run normally.
const DT=.05
const JOBS=["screen","sort","level","sort","record"]
var g
var s
var errors=[]
var last={}
var hands={}
var reach={}
var walked={}
var digging={}
var first_exchange=-1
var largest=0.

func _initialize():run.call_deferred()

func check(ok,why):
 if not ok and why not in errors:
  errors.append(why)
  printerr("FAIL ",why)

func place(at):
 g.actor.position=at
 g.pos=at
 g.actor.velocity=Vector3.ZERO
 g.households.tick(g,DT)

func advance():
 g.mins+=DT*g.atmosphere.STEP
 s.tick(g,DT)
 g.households.tick(g,DT)

func observe(i):
 var a=s.crew[i]
 if not a.m or a.task!="Working":
  check(false,"missing worker %d"%i)
  return
 var m=a.m
 check(a.world.is_finite() and m.root.position.distance_to(a.world)<.01,"rig misplaced %d"%i)
 if last.has(i):
  var step=last[i].distance_to(m.root.position)
  largest=maxf(step,largest)
  check(step<.35,"teleport by worker %d"%i)
 last[i]=m.root.position
 if a.sand_action!=JOBS[i]:return
 # Measure motion in the worker's own coordinates. Walking to a station
 # or turning the whole body cannot stand in for a working hand.
 var pose=[m.root.to_local(m.hands[0].global_position),m.root.to_local(m.hands[1].global_position)]
 if not hands.has(i):hands[i]=pose
 for side in 2:
  reach[i]=maxf(reach.get(i,0.),pose[side].distance_to(hands[i][side]))

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.mode="foot"
 g.in_house=false
 g.day=1
 g.mins=900.
 s=g.sand
 for a in s.crew:g.households._prepare(g,g.households.families[a.family])
 var cash=g.cash
 var wages=s.wallets.duplicate()
 s.stock=10
 s.truck.restore(g,{"to":"site","parked":false,"level":5,"d":35.})
 s.stage="outbound"
 place(s.sites.registration+Vector3.RIGHT)
 for frame in 460:
  advance()
  for i in 2:
   observe(i)
   if first_exchange<0 and s.crew[i].has("exchange"):first_exchange=frame
  check(s.stage=="outbound" and s.truck.car.course==5 and s.heap==0.,"work at the sieve changed cargo")
 check(first_exchange>=0,"no exchange between the river workers")
 check(first_exchange<0 or first_exchange*DT>2.,"river conversation started before work")

 # Simulate the empty lorry reaching its bay. Do not reload the workers
 # or reset their clocks. They must get back from their current positions.
 s.truck.restore(g,{"to":"river","parked":true,"level":0})
 s.stage="returning"
 for frame in 400:
  advance()
  for i in 2:
   observe(i)
   if s.crew[i].sand_action=="walk":walked[i]=true
   if s.crew[i].sand_action=="dig" and walked.has(i):digging[i]=true
  check(s.truck.car.course==0,"cargo appeared before the first pour")
  if digging.size()==2:break
 check(s.stage=="loading" and digging.size()==2,"both workers must walk back and resume digging")

 place(s.sites.foreman+Vector3.RIGHT*1.14)
 for frame in 240:
  advance()
  for i in range(2,5):observe(i)
  check(s.stage=="loading" and s.truck.car.course==s.shift.tips(s.elapsed)/2,"site preparation changed cargo")
 for i in JOBS.size():
  check(reach.get(i,0.)>.015,"no hand movement during %s for worker %d"%[JOBS[i],i])
 check(g.cash==cash and s.wallets==wages and s.paid==0 and s.due==0 and s.owed==0 and s.completed==0,"preparation awarded wages or a delivery")
 print("Sand preparation hand travel ",reach," max step ",largest," first exchange ",first_exchange*DT)
 if errors.is_empty():print("PASS river and site work, crew exchange and return to loading")
 quit(0 if errors.is_empty() else 1)
