extends RefCounted
const UP=Vector3.UP
static func run(g):
 var dt=1./60.
 var hero=g.hero
 g.rescue()
 g.flags={}
 g.passengers.reset()
 # Both sides of the river under the full game loop, including camera and inputs.
 for port in [0,2]:
  g.tie_to(port)
  g.try_here(g.markers.Canoe)
  var boat_start=g.canoe.position
  var roll=0.
  var gap=0.
  var last=null
  var follow=true
  var no_drift=true
  var clear=true
  for i in 238:
   if i==45:g.interact()
   g._physics_process(dt)
   if not g.board.is_empty() and g.canoe.position.distance_to(boat_start)>.055:no_drift=false
   if last!=null:gap=maxf(gap,last.distance_to(hero.hips.global_position))
   last=hero.hips.global_position
   roll=maxf(roll,absf(g.canoe.rotation.z))
   if i>=5 and i<220 and not hero.root.visible:follow=false
   if not g.cam.global_transform.is_finite() or not hero.body.global_transform.is_finite():clear=false
  g.check(g.mode=="boat" and g.board.is_empty() and no_drift,"boarding locks input and vessel at dock "+str(port))
  g.check(gap<.115 and roll>.045,"continuous hip path and load response at dock "+str(port))
  print("Dock transfer ",port," max frame hip delta ",gap," roll ",roll)
  g.check(clear and follow,"finite camera and visible avatar at dock "+str(port))
  var soles=true
  for foot in hero.feet:
   var sole=g.canoe.to_local(foot.to_global(-UP*.061))
   if absf(sole.y+.043)>.002 or absf(sole.x)>.226:soles=false
  g.check(soles,"paddler soles on slats at dock "+str(port))
  g.speed=0.
  g.interact()
  for i in 237:g._physics_process(dt)
  g.check(g.mode=="foot" and g.board.is_empty() and g.boat_blade.position.distance_to(g.stowed_paddle().origin)<.01,"paddle stows before disembarking at dock "+str(port))
 g.rescue()
 g.tie_to(0)
 var m=g.passengers.calls[0].m
 for out in [true,false]:
  var pins=0
  var hands=0
  var hip_max=0.
  var last_hip=null
  for n in 501:
   var t=(500-n if out else n)/500.
   g.Stairs.place(g,m,g.bus_art,Vector3(2.361,-.024,g.bus_entry(g.bus_art)-.145),Vector3(-.761,1.324,-1.939),.889,t,out,dt)
   if last_hip!=null:hip_max=maxf(hip_max,last_hip.distance_to(m.hips.global_position))
   last_hip=m.hips.global_position
   if n%5==0:g.finish_clothes(m)
   for j in 3:
    if absf(t-[.236,.322,.402][j])<.0001:
     for foot in m.feet:
      var sole=g.bus_art.to_local(foot.to_global(-UP*.061))
      if absf(sole.y-(.3995+.194*j))<.001 and absf(sole.x-(1.105-.224*j))<.11:pins+=1
   var palm=g.bus_art.to_local(m.fore[0 if out else 1].to_global(-UP*.282))
   if palm.distance_to(Vector3(1.132,1.384,-4.638 if g.bus_entry(g.bus_art)<0. else .601))<.003:hands+=1
  var label="down" if out else "up"
  g.check(pins==3,"sole plants at each of three steps going "+label)
  g.check(hands>8,"handrail held through weight transfer going "+label)
  g.check(hip_max<.044,"smooth change of support on bus going "+label)
  print("Bus ",label," steps ",pins," palm contact ",hands," max shift ",hip_max)
 for sample in ["shoe","latch","wood","pull","splash"]:
  var wav=g.contacts.make_sample(sample)
  g.check(wav.data.size()>4400 and wav.get_length()<.5,sample+" sound generated")
 g.rescue()
 g.reset_car()
 g.jeep.global_transform=Transform3D(Basis(UP,PI*.5),Vector3(12,.48,-3.54))
 g.jeep.linear_velocity=Vector3.ZERO
 g.passengers.reset()
 var r=g.passengers.riders[0]
 g.leave_vehicle(g.jeep_art.to_global(Vector3(-1.8,-.478,-.28)))
 g.passengers.offer(r)
 g.choose(0)
 for i in 431:g._physics_process(dt)
 g.check(r.state=="ride" and g.passengers.verify_seat(r),"passenger boarded through complete physics loop")
 g.interact()
 var engine_early=false
 for i in 431:
  g._physics_process(dt)
  if not g.board.is_empty() and absf(g.jeep.engine_force)>1.:engine_early=true
 g.check(g.mode=="jeep" and g.board.is_empty() and not engine_early,"driver cannot power jeep during boarding")
 g.check(g.passengers.verify_seat(r) and hero.hips.global_position.distance_to(r.m.hips.global_position)>.61,"driver and passenger maintain separate seats after boarding")
 g.rescue()
