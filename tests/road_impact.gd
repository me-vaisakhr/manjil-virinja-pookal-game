extends SceneTree
# Real vehicle controllers on an isolated test road. This intentionally runs
# with no player inputs and never calls damage.hit() or committed() directly.
const Road=preload("res://road_dynamics.gd")
const Fleet=preload("res://fleet.gd")
const Contact=preload("res://wheel_contact.gd")
const DT=1./60.
const SPEED=50./3.6
class World extends "res://damage_checks.gd".Trial:
 var inertia=preload("res://inertia.gd").new()
 var incidents=preload("res://road_incidents.gd").new()
 var presence=preload("res://presence.gd").new()
 var market_beat={"working":false}
 var households={"visible":[]}
 var hero={}
 var day=1
 var game_time=0.
 var heading=0.
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func box(g,p,size):
 var body=CollisionShape3D.new()
 body.position=p
 body.shape=BoxShape3D.new()
 body.shape.size=size
 g.walls.add_child(body)

func stage(offset=0.):
 var g=World.new()
 root.add_child(g)
 g.walls=StaticBody3D.new()
 g.bus=Node3D.new()
 g.bus_art=Node3D.new()
 g.bicycle=Node3D.new()
 g.yard_dog=Node3D.new()
 for o in [g.walls,g.bus,g.bus_art,g.bicycle,g.yard_dog,g.actor,g.cam]:g.add_child(o)
 for o in [g.bus,g.bicycle,g.yard_dog]:
  o.hide()
  o.position=Vector3(80.,0.,80.)
 g.traffic_brain=preload("res://road_brain.gd").new()
 g.hero={"root":g.actor}
 box(g,Vector3(0.,-.04,0.),Vector3(120.,.08,120.))
 if offset!=0.:box(g,Vector3(offset,1.1,6.),Vector3(.22,2.2,.22))
 g.create_motor()
 g.riding.setup(g)
 for m in g.riding.machines:m.art.position=Vector3(60.,0.,0.)
 g.loan.g=g
 g.damage.setup(g)
 return g

func drive(g,key):
 var l=g.loan
 g.mode="drive"
 l.key=key
 l.slot=key
 l.active=true
 l.body=Node3D.new()
 l.blocker=AnimatableBody3D.new()
 g.add_child(l.body)
 g.add_child(l.blocker)
 l.art=Fleet.mount(l.body,key)
 if key in ["bus","privatebus"]:l.art.position.z=.815
 l.dyn=Road.new()
 l.dyn.setup(key)
 l.dyn.speed=SPEED
 l.contact=Contact.new()
 l.contact.setup(g,key,l.body,l.art)
 l.driver={"seat":Vector3.ZERO}
 l.front=Node3D.new()
 l.rear=Node3D.new()
 l.art.add_child(l.front)
 l.art.add_child(l.rear)
 return l

func sweep(side,key):
 var g=stage(side)
 await physics_frame
 var l=drive(g,key)
 var rest=l.art.position
 g.inertia.update_vehicle(l.art,DT)
 check(l.contact.obstruction(Vector3(0.,0.,5.),0.)=="Tree or post",key+" post prediction")
 check(g.incidents.last.is_empty() and g.damage.records.is_empty(),key+" prediction has no effect")
 var lead=0.
 for i in 60:
  lead=l.camera_lead
  l.step(DT,Vector2.DOWN,false)
  if l.contact.blocked!="":break
 var hit=g.incidents.last
 check(l.contact.blocked=="Tree or post" and l.dyn.speed==0.,key+" stops")
 check(not hit.is_empty() and hit.reason=="Tree or post",key+" committed point")
 if hit:
  print("Sweep ",key," x=",side," ",hit)
  check(absf(hit.point.x-side)<.16 and hit.point.z>0.,key+" offset")
  check(hit.speed>11. and hit.slide<.35,key+" pre-stop velocity")
  check(g.damage.records.has(key) and g.damage.records[key].side*side>0.,key+" matching dent")
  var site=g.damage.records[key].sites[0]
  check(site.size()==10 and is_equal_approx(site[9],.11),key+" measured post width")
  check(g.inertia.sample(l.art).rate.x>0.,key+" occupants pitch toward the windscreen")
  if key=="taxi":check(absf(l.body.position.z+2.17-5.89)<.003,"taxi closes last sweep interval")
  var stopped=l.body.position.z
  check(l.camera_lead>lead*.8 and l.camera_lead<lead,key+" chase camera eases after impact")
  for i in 7:
   l.step(DT,Vector2.ZERO,false)
   g.damage.tick(g,DT)
  check(l.art.position.z>rest.z+.08 and l.art.position.z<rest.z+.36,key+" short compression")
  check(l.body.basis.z.y<-.008 and l.body.basis.x.y*side<-.002,key+" struck corner compresses")
  for i in 70:
   l.step(DT,Vector2.ZERO,false)
   g.damage.tick(g,DT)
  check(l.art.position.is_equal_approx(rest),key+" artwork settles on the chassis")
  check(absf(l.dyn.pitch)+absf(l.dyn.roll)<.002 and absf(l.camera_lead)<.001,key+" body and camera settle")
  check(absf(l.body.position.z-stopped)<.001,key+" no creep on recoil")
  l.dyn.speed=-2.
  l.step(DT,Vector2.ZERO,false)
  check(l.contact.blocked=="" and l.body.position.z<stopped,key+" can back away")
 g.free()

func suspension():
 var d=Road.new()
 d.setup("taxi")
 d.jolt(Vector3.BACK,Vector3.FORWARD,1.9)
 d.update(.1,0.,0.,false,0.,0.,1.)
 check(is_zero_approx(d.pitch) and is_zero_approx(d.roll),"no impact bounce at parking pace")
 d.jolt(Vector3.FORWARD,Vector3.BACK,SPEED)
 d.update(.1,0.,0.,false,0.,0.,1.)
 check(d.pitch<-.02 and is_zero_approx(d.roll),"centred rear strike dips tail without roll")

func jeep(side):
 var g=stage(side)
 g.mode="jeep"
 g.jeep.position=Vector3(0.,.55,-5.)
 g.jeep.rotation=Vector3.ZERO
 for i in 60:
  await physics_frame
  g.incidents.jeep_contacts(g)
 check(g.incidents.last.is_empty(),"resting tyres")
 g.jeep.linear_velocity=Vector3(0.,0.,SPEED)
 var seen=false
 for i in 90:
  g.incidents.jeep_contacts(g)
  g.motor_tick(DT,Vector2.DOWN,false,false)
  g.damage.tick(g,DT)
  if g.jeep.get_contact_count()>0:seen=true
  if not g.incidents.last.is_empty():break
  await physics_frame
 var hit=g.incidents.last
 print("Jeep x=",side," ",hit," position ",g.jeep.position)
 check(seen and not hit.is_empty(),"physics contact report")
 if hit:
  check(hit.reason=="Chassis" and hit.speed>9. and hit.point.z>1.3,"front chassis")
  check(absf(hit.point.x-side)<.2 and g.damage.records.has("jeep") and g.damage.records.jeep.side*side>0.,"physical offset")
 g.free()

func car(g,model,d,v):
 var body=Node3D.new()
 g.add_child(body)
 var art=Fleet.mount(body,model)
 var path=Curve3D.new()
 path.add_point(Vector3(0.,.49,0.))
 path.add_point(Vector3(0.,.49,34.))
 var c={"body":body,"art":art,"model":model,"path":path,"d":d,"vel":v,"label":"Driver","loop":false,"lane":5}
 g.traffic.append(c)
 g.traffic_brain.reset(c)
 c.body.transform=g.traffic_brain.pose(c,d)
 return c

func traffic(player):
 var g=stage()
 await physics_frame
 var b=g.traffic_brain
 var parked=car(g,"saloon",10.,0.)
 var driver
 var l
 if player:
  l=drive(g,"taxi")
  check(l.contact.obstruction(Vector3(0.,0.,8.),0.)=="Driver","clearance sees saloon")
  check(g.damage.records.is_empty() and g.incidents.cases.open_cases.is_empty(),"no penalty on clearance")
  for i in 50:
   l.step(DT,Vector2.DOWN,false)
   if l.contact.blocked!="":break
  check(l.contact.blocked=="Driver" and l.contact.impact.other==parked.body,"identified the counterparty")
  check(g.damage.snapshot().keys()==["taxi"],"no NPC damage in save")
 else:
  driver=car(g,"taxi",0.,SPEED)
  g.actor.position=Vector3(-3.,0.,0.)
  b.observe(g,g.actor.position,false)
  driver.near=b.neighbours(b.by_body[driver.body],28.)
  # A stopped vehicle appears too late for the planning layer to brake.
  b.advance(g,driver,8.)
  check(driver.vel==0. and driver.d<6.,"emergency stop before penetration")
  check(g.damage.snapshot().is_empty(),"AI-only collision excluded from save")
 var cases=g.incidents.cases.open_cases
 check(cases.size()==1 and cases[0].kind=="Vehicle damage" and cases[0].driver==player,"responsible driver")
 check(not cases.is_empty() and ((cases[0].fee>0)==player),"AI crash does not fine human")
 var target="npc_"+str(parked.body.get_instance_id())
 var origin="taxi" if player else "npc_"+str(driver.body.get_instance_id())
 check(g.damage.records.size()==2 and g.damage.records.has(target) and g.damage.records.has(origin),"bilateral damage")
 if g.damage.records.has(target) and g.damage.records.has(origin):
  check(g.damage.records[target].rear and not g.damage.records[origin].rear,"opposite faces")
 if not player:
  parked.body.hide()
  b.observe(g,g.actor.position,false)
  driver.near=b.neighbours(b.by_body[driver.body],28.)
  check(b.advance(g,driver,.5)==0.,"driver pauses for incident")
  g.game_time+=9.
  check(b.advance(g,driver,.5)>.45,"driver resumes after scene clears")
 g.free()

func head_on():
 var g=stage()
 await physics_frame
 var target=car(g,"saloon",8.,12.5)
 target.body.rotation.y=PI
 target.body.position.x=1.08
 var l=drive(g,"taxi")
 l.dyn.speed=12.5
 for i in 45:
  l.step(DT,Vector2.DOWN,false)
  if l.contact.blocked!="":break
 var other="npc_"+str(target.body.get_instance_id())
 check(g.incidents.last.get("speed",0.)>24.,"closing speed includes oncoming car")
 check(g.damage.records.has(other) and g.damage.records.has("taxi"),"both cars affected")
 for slot in ["taxi",other]:
  if not g.damage.records.has(slot):continue
  var d=g.damage.records[slot]
  check(d.parts.has("glass_shattered") and d.get("flat","")!="","hard corner damages glass and tyre")
  check(d.wear<.9 and d.fire==0.,"closing speed is not applied twice")
  check(g.damage.panels[slot].has("travel"),"mutual compression")
 check(target.get("accident_until",0.)>=8.,"traffic hold follows dazed driver")
 check(g.inertia.condition(target.art).count==2,"other car driver and rear passenger")
 var ledger=g.incidents.cases
 check(ledger.open_cases.size()==1 and ledger.open_cases[0].get("injured")==3,"one incident with correct seat count")
 ledger.restore(JSON.parse_string(JSON.stringify(ledger.snapshot())))
 check(ledger.open_cases.size()==1 and ledger.open_cases[0].get("injured")==3,"injuries included in police register after reload")
 g.free()

func people():
 var g=stage()
 var walker=Node3D.new()
 g.add_child(walker)
 walker.position=Vector3(.45,0.,5.)
 g.cast=[g.hero,{"root":walker,"head":walker}]
 await physics_frame
 var l=drive(g,"taxi")
 check(l.contact.obstruction(Vector3(0.,0.,4.5),0.)=="Pedestrian","pedestrian prediction")
 check(not g.incidents.people.active(walker) and g.incidents.cases.open_cases.is_empty(),"probe no injury")
 for i in 50:
  l.step(DT,Vector2.DOWN,false)
  if l.contact.blocked!="":break
 check(l.contact.blocked=="Pedestrian" and l.dyn.speed>SPEED*.8 and l.dyn.speed<l.contact.impact.velocity.length() and l.dyn.walker_brake,"pedestrian gets an impulse, then brakes engage")
 check(l.contact.impact.get("other")==walker and g.incidents.people.active(walker),"identified injured pedestrian")
 check(g.incidents.cases.open_cases.size()==1 and g.incidents.cases.open_cases[0].kind=="Pedestrian","injury case")
 check(g.damage.records.is_empty(),"person excluded from hard body damage")
 check(g.incidents.last.delta_v>0. and g.incidents.last.delta_v<1.1,"bounded normal impulse")
 var start=l.body.position
 walker.position.x=30.
 for i in 4*60:
  var previous=l.dyn.speed
  l.step(DT,Vector2.ZERO,false)
  check(l.dyn.speed>=0. and l.dyn.speed<=previous+.001,"no reversal under automatic braking")
  if l.dyn.speed==0.:break
 check(l.body.position.z-start.z>4. and l.dyn.speed==0.,"rolls forward and stops after pedestrian impact")
 check(g.incidents.pedestrian_loss(7.,.18)>g.incidents.pedestrian_loss(7.,1.) and g.incidents.pedestrian_loss(7.,1.)>g.incidents.pedestrian_loss(7.,5.),"lighter vehicles lose more speed")
 l.dyn.speed=-3.
 l.step(DT,Vector2.ZERO,false)
 check(l.contact.blocked=="" and g.incidents.cases.open_cases.size()==1,"reverse without duplicate injury")
 g.free()

func two_wheels(side):
 var g=stage(side)
 await physics_frame
 for m in g.riding.machines:
  g.mode="moto"
  g.riding.active=m
  m.state="ride"
  m.art.transform=Transform3D(Basis.IDENTITY,Vector3(0.,0.,3.7))
  m.yaw=0.
  m.running=true
  m.speed=12.
  g.incidents.last={}
  for i in 30:
   g.riding.integrate(g,m,DT,Vector2.DOWN,false)
   if m.speed==0.:break
  var hit=g.incidents.last
  print("Two wheeler ",m.kind," ",hit)
  check(m.speed==0. and not hit.is_empty() and hit.slot==m.kind,m.kind+" stopped on actual impact")
  check(hit and hit.point.x*side>0. and hit.speed>6.,m.kind+" side and speed")
  check(g.damage.records.has(m.kind),m.kind+" damage")
  m.art.position=Vector3(60.,0.,0.)
 g.free()

func cycle():
 var g=stage()
 g.actor.free()
 g.actor=CharacterBody3D.new()
 g.add_child(g.actor)
 g.hero={"root":g.actor}
 g.mode="bike"
 g.bicycle.show()
 g.bicycle.transform=Transform3D.IDENTITY
 Fleet.mount(g.bicycle,"bike")
 g.speed=7.
 box(g,Vector3(.11,1.1,-1.16),Vector3(.22,2.2,.22))
 await physics_frame
 var pedals=preload("res://active_travel.gd").new()
 check(not pedals.bike_clear(g,Vector3(0.,0.,-.21),0.,0.,true),"led bicycle obstacle")
 check(g.incidents.last.is_empty(),"walking the cycle causes no accident")
 check(not pedals.bike_clear(g,Vector3(0.,0.,-.21),0.,0.),"ride blocked")
 var hit=g.incidents.last
 print("Pedal cycle ",hit)
 check(hit and hit.slot=="bike" and hit.point.z<-.6 and hit.speed>5.,"cycle nose points toward local -Z")
 check(g.damage.records.has("bike") and not g.damage.records.bike.rear,"cycle fork damage")
 g.free()

func run():
 suspension()
 for side in [-.65,.65]:
  for key in Road.AXLES:await sweep(side,key)
  await jeep(side)
  await two_wheels(signf(side)*.22)
 await cycle()
 await traffic(true)
 await traffic(false)
 await people()
 await head_on()
 print("Road impact ",checks,", failures ",failures)
 quit(int(failures>0))
