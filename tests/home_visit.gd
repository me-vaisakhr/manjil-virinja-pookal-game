extends SceneTree

# Use the furnished homes, actual door colliders and the streamed family cast.
var g
var k
var h
var visit
var errors=[]

func _initialize():run.call_deferred()

func check(ok,label):
 if not ok:
  printerr("FAIL ",label)
  errors.append(label)

func wait_at(x,z,count=2):
 g.leave_vehicle(h.frame*Vector3(x,.36,z))
 for i in count:k.tick(g,.08)

func house(serial,minute):
 h=k.families[serial]
 g.mins=minute
 wait_at(0.,2.6)
 k._toggle(g,h,h.doors[2],true)
 wait_at(0.,2.6,8)
 await physics_frame
 check(h.doors[2].fraction==1.,"front door open")
 check(not visit.house and not visit.speaker,"no greeting on veranda")

func dinner():
 await house(0,1179.)
 check(h.family.size()==4 and h.family.all(func(a):return a.task=="Eating"),"family dining together")
 # Streaming, a wall crossing and a teleport into the room aren't entries.
 wait_at(1.8,2.03)
 wait_at(1.8,1.05)
 check(not visit.house,"through the wall")
 wait_at(0.,2.7)
 wait_at(0.,-1.12)
 check(not visit.house,"teleported through door")
 wait_at(0.,2.33)
 wait_at(.09,1.19,6)
 check(visit.house==h and visit.speaker!=null and visit.caption.contains("Have you eaten"),"supper invitation")
 check(h.family.filter(func(a):return a.has("welcome")).size()==1,"one speaker")
 var looks=0
 for a in h.family:
  if a.get("visitor_look",0.)>k.clock and a.m.has("family_reaction"):
   looks+=1
  check(a.task=="Eating","meal interrupted")
 check(looks>=2,"visible family members look up")
 var first=visit.speaker
 wait_at(.23,.83,45)
 check(visit.speaker==null and visit.caption.is_empty() and visit.greeted,"caption expires once")
 wait_at(0.,2.35)
 check(not visit.house and h.family.all(func(a):return not a.has("visitor_look") and not a.has("welcome")),"visitor state cleared")
 wait_at(0.,1.2,4)
 check(not visit.speaker and not visit.house,"threshold jitter cooldown")
 wait_at(0.,2.7)
 # Advance the real-time cooldown without moving supper forward a day.
 k.clock+=24.
 wait_at(.09,1.19,3)
 check(visit.speaker==first and visit.speaker!=null,"greeting available again")
 visit.respond()
 check(not visit.speaker and visit.caption=="" and visit.greeted,"player replies")
 wait_at(0.,2.5)

func sleep_and_wake():
 await house(8,1365.)
 check(h.family.size()==2 and h.family.all(func(a):return a.task=="Sleeping"),"couple asleep")
 wait_at(0.,1.18,7)
 check(visit.house==h and not visit.speaker and visit.seen.is_empty(),"sleepers do not greet")
 g.mins=1198.
 wait_at(0.,1.18,6)
 check(not visit.house and not visit.speaker,"time jump inside is not a visit")
 wait_at(0.,2.44)
 wait_at(0.,1.18,4)
 check(visit.speaker!=null and visit.caption!="","awake couple welcome player")
 wait_at(0.,2.44)
 check(not visit.speaker and visit.caption=="","leaving ends welcome")

func kitchen():
 await house(0,711.)
 k.clock+=24.
 var cook=h.family[0]
 var door=h.doors[1 if h.k==1 else 0]
 check(cook.task=="Cooking" and door.name=="kitchen","cook in kitchen")
 k._toggle(g,h,door,false)
 wait_at(0.,2.6,8)
 await physics_frame
 wait_at(0.,1.18,5)
 check(visit.house==h and not visit._visible_to(g,cook) and not visit.speaker,"closed kitchen blocks sight")
 k._toggle(g,h,door,true)
 wait_at(0.,1.18,8)
 await physics_frame
 wait_at(.08*h.k,-.34,6)
 check(visit.speaker==cook and visit.caption.contains("stove"),"delayed greeting when visible")
 check(cook.task=="Cooking" and cook.m and cook.tool and cook.tool.visible,"continues cooking")
 k.restore(g,k.snapshot())
 check(not visit.house and not visit.speaker and visit.recent.is_empty() and not cook.has("welcome"),"restore clears transient visit")

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.raining=false
 k=g.households
 visit=k.visit
 await dinner()
 await sleep_and_wake()
 await kitchen()
 print("Home visit failures ",errors.size())
 quit(int(not errors.is_empty()))
