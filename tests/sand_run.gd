extends SceneTree
const Y=Vector3.UP
var errors=[]
var seen={}
var g
var s
var cash=0
func _initialize():run.call_deferred()
func check(ok,why):
 if not ok and why not in errors:
  errors.append(why)
  printerr("FAIL ",why)

func place(p):
 g.actor.position=p
 g.pos=p
 g.actor.velocity=Vector3.ZERO
 g.households.tick(g,.05)

func reload_order():
 var data=JSON.parse_string(JSON.stringify(s.snapshot()))
 s.restore(g,data)
 check(s.truck.car.course==data.truck.level and s.stage==data.stage,"cargo lost on reload")

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 s=g.sand
 g.mode="foot"
 g.day=1
 g.mins=930.
 g.in_house=false
 for a in s.crew:
  var h=g.households.families[a.family]
  g.households._prepare(g,h)
  check(a.trip.job==s.ROLES[a.sand_role],"wrong household job")
  print(a.who," ",a.trip.job," ",int(a.trip.length)," m, assigned ",a.trip.place)
 place(s.sites.registration)
 check(s.crew.size()==5 and s.crew[0].m!=null and s.crew[1].m!=null,"landing crew missing")
 cash=g.cash
 check(s.stock==0 and not s._available(g),"empty bank cannot fill a lorry")
 var wet={}
 var pours=0
 var previous={}
 for k in 1600:
  g.mins+=.024
  s.tick(g,.1)
  g.households.tick(g,.1)
  for i in 2:
   var w=s.crew[i]
   wet[w.sand_action]=true
   if previous.has(i):check(previous[i].distance_to(w.world)<.28,"teleport during gathering")
   previous[i]=w.world
   if w.sand_action=="dredge":check(g.river_depth(w.world.x,w.world.z)>.4,"collecting on dry land")
   if w.sand_action=="dump":check(g.river_depth(w.world.x,w.world.z)<.01,"dumping into the water")
  if s.stock!=pours:
   pours+=1
   check(s.stock==pours,"skipped a deposit")
   if pours==3:
    var at=s.gathering
    reload_order()
    check(is_equal_approx(s.gathering,at) and s.stock==3,"lost collection progress")
  check(s.truck.car.course==0 and s.completed==0 and s.due==0,"collection paid or filled lorry")
  if s._available(g):break
 check(pours==10 and s.stock==10,"missing shore pile")
 for k in ["wet_lift","dredge","dump","carry","wet_return"]:check(wet.has(k),"missing "+k)
 print("From riverbed to shore: ",pours," pans, ",wet.keys())
 g.update_prompt()
 check(g.active=="Sand","missing sign-up prompt")
 g.interact()
 check(s.busy() and s.stage=="loading","player has a turn")
 s.cancel(g)
 check(not s.busy() and s.due==0 and g.cash==cash,"early exit")
 s.use(g)
 var dt=.1
 var last=""
 var saved={}
 var was=0
 var distance=0.
 for step in 4300:
  if s.stage!=last:
   last=s.stage
   print("stage ",last," at ",step*dt," level ",s.truck.car.course," heap ",s.heap)
   if last=="outbound":
    check(s.truck.car.course==5 and s.due==s.PAN_WAGE and not s.busy(),"completed loading")
    place(s.sites.foreman+Vector3.RIGHT*1.14)
   if last=="unloading":
    check(s.truck.stop=="site" and s.sites.ladder.visible,"unloading before physical stop")
    check(s.crew[2].m!=null and s.crew[3].m!=null and s.crew[4].m!=null,"missing site crew")
   if last=="pay":check(s.truck.car.course==0 and s.heap==1. and not s.sites.ladder.visible,"unloading incomplete")
   if last=="returning":
    check(g.cash==cash and s.owed==s.PAN_WAGE,"paid user before collection")
    check(s.wallets==s.RATES and s.completed==1,"crew pay")
    reload_order()
    g.update_prompt()
    g.interact()
    check(s.action=="collect","cash handoff unavailable")
   if last=="idle":break
  if s.stage in ["outbound","returning"]:
   if g.bus_wait>0.:g.bus_wait-=dt
   else:g.traffic_brain.move_coach(g,dt,true)
   g.traffic_tick(dt,g.actor.position,false,false)
  var before=g.actor.position
  g.mins+=dt*.24
  s.tick(g,dt)
  if s.busy():
   distance=maxf(distance,before.distance_to(g.actor.position))
   if s.player.has("sand_action"):seen["hero-"+s.player.sand_action]=true
  g.households.tick(g,dt)
  for a in s.crew:
   if a.m and a.task=="Working":
    seen[a.sand_action]=true
    check(a.world.is_finite() and a.m.root.position.distance_to(a.world)<.01,"worker position")
    check(a.m.has("sand_work"),"pose overwritten")
  if s.stage in ["loading","outbound","unloading","pay"] and not saved.has(s.stage):
   if (s.stage=="outbound" and s.truck.car.d>10.) or (s.stage=="loading" and s.truck.car.course==2) or (s.stage=="unloading" and s.heap>.4) or (s.stage=="pay" and s.paid!=0):
    saved[s.stage]=true
    reload_order()
  if s.stage=="loading":
   check(s.stock==10-s.shift.pickups(s.elapsed),"missing pickup")
   check(s.truck.car.course>=was,"dropped cargo")
   was=s.truck.car.course
 check(distance<.55,"discontinuous player steps")
 check(s.stage=="idle" and saved.size()==4 and s.completed==1,"complete physical round trip")
 check(g.cash==cash+s.PAN_WAGE and s.owed==0,"one player wage")
 check(not g.hero.has("sand_work"),"player props leaked")
 for k in ["dig","lift","carry","tip","return","climb","unload","pay","receive","hero-tip","hero-receive"]:check(seen.has(k),"missing "+k)
 g.mins=1180.
 s.tick(g,dt)
 reload_order()
 s.tick(g,dt)
 check(s.provisions==9,"provisions transfer repeated or missing")
 g.day=7
 g.mins=600.
 for k in 20:s.tick(g,dt)
 check(s.stage=="idle" and not s.working(g),"Sunday work")
 g.day=8
 g.mins=750.
 s.tick(g,dt)
 check(s.stage=="idle" and not s.working(g),"lunch break")
 g.mins=580.
 place(s.sites.registration)
 for k in 60:s.tick(g,.1)
 s.use(g)
 check(s.action=="queue" and not s.busy(),"waiting for a turn must not lock movement")
 place(s.sites.registration+Vector3.BACK*3.)
 s.tick(g,.05)
 check(s.action=="" and s.relief==-1,"walk away releases a booked turn")
 print("Sand run: ",seen.keys()," max player step ",distance," failures ",errors.size())
 quit(0 if errors.is_empty() else 1)
