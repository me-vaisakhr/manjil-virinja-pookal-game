extends SceneTree
# Run with --headless --script res://kerb_checks.gd. A lorry pulls over,
# another passes, then the first driver merges, finishes and rests.
var failures=0
func check(ok,title):
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",title)

class Map extends "res://transport.gd":
 var test=true
 var journal={"target":{}}
 var actor=Node3D.new()
 var cam=Camera3D.new()
 var service_model="bus"
 var riding={"machines":[]}
 var mins=700.
 var mode="foot"
 var stop_idx=0
 var route=Platforms.village_route()
 var bus_wait=6.
 var bus_speed=0.
 func steer_bus(a,b,c):pass
func _init():call_deferred("go")
func go():
 var g=Map.new()
 var backing={"vel":-1.2}
 check(not g.traffic_braking(backing,-1.,1./60.),"Moving backwards does not imply braking")
 backing.vel=-1.1
 check(g.traffic_braking(backing,-1.2,1./60.),"Braking in reverse lights the stop lamps")
 backing.vel=-1.2
 check(not g.traffic_braking(backing,-1.1,1./60.),"Accelerating in reverse releases the stop lamps")
 root.add_child(g)
 g.grade()
 g.walls=StaticBody3D.new()
 g.jeep=VehicleBody3D.new()
 g.bicycle=Node3D.new()
 g.yard_dog=Node3D.new()
 g.bus=Node3D.new()
 for n in [g.jeep,g.bicycle,g.yard_dog,g.bus,g.walls,g.actor,g.cam]:g.add_child(n);n.position=Vector3(2000.,0.,500.)
 g.bus_art=g.Fleet.mount(g.bus,"bus")
 g.bus_art.position.z=-.815
 g.bus_art.rotation.y=PI
 g.jeep_art=g.Fleet.mount(g.jeep,"jeep")
 for p in g.route.size():
  var v=g.route[p]
  g.route[p].x=g.road(v.z)+v.x
  g.route[p].y=g.height_at(v.x,v.z)+.034
 g.bus.position=g.route[0]
 g.build_traffic()
 preload("res://circuits.gd").new().build(g)
 var dt=.10
 g.traffic_brain.roster(g,g.actor.position,0.)
 var pool=g.traffic
 var c=pool[2]
 var other=pool[6]
 var brain=g.traffic_brain
 var lane=g.traffic[0].line[0]
 var at=lane.get_closest_offset(Vector3(-159.,0.,g.path_z(-159.)))
 g.traffic=[c,other]
 for a in g.traffic:
  brain.reset(a)
  a.path=lane
  a.d=at if a==c else at-14.
  a.body.transform=brain.pose(a,a.d)
  a.vel=7.
  brain.jobs._assign(a,brain.jobs.services[lane])
 var player=c.body.to_global(Vector3(2.73,-.45,-2.))
 brain.observe(g,player,false)
 check(brain.kerb.reserve(g,c),"Kerbside pickup reservation")
 if not c.has("bay"):
  g.free()
  quit(1)
  return
 c.hold=32.
 c.called=true
 g.hailed=c
 var closest=100.
 var jump=0.
 var slowing=0
 var illuminated=0
 dt=1./30.
 for i in 365:
  var before=c.body.position
  var previous_speed=c.vel
  g.traffic_tick(dt,player,false,true)
  if c.vel>.25 and previous_speed-c.vel>dt*.5:
   slowing+=1
   if c.brake_lit:illuminated+=1
  jump=maxf(jump,before.distance_to(c.body.position))
  var a=brain.by_body[c.body]
  var b=brain.by_body[other.body]
  closest=minf(closest,-preload("res://separation.gd").depth(a.p,a.x,a.h,b.p,b.x,b.h))
 var p=c.body.position
 check(slowing>10 and illuminated==slowing,"Stop lamps during the entire pickup deceleration (%d/%d frames)"%[illuminated,slowing])
 check(brain.kerb.parked(c) and c.vel==0. and g.road_distance(p.x,p.z)>4.26 and c.hold>18.,"Off-lane wait starts on arrival")
 check(jump<.45 and closest>.09 and other.d>c.d+18.,"Following lorry clears the waiting driver without overlap or teleport")
 c.called=false
 c.hold=0.
 g.hailed=null
 # Check the acceleration itself. A few seconds later this lorry can
 # legitimately be braking again for the next stretch of road.
 var accelerating=0
 var released=0
 for i in 265:
  var previous_speed=c.vel
  g.traffic_tick(dt,player,false,false)
  if c.vel>.25 and c.vel-previous_speed>dt*.5:
   accelerating+=1
   if not c.brake_lit:released+=1
 check(not c.has("pickup") and c.d>at+37. and c.vel>2.,"Wait, rejoin the lane and resume the interrupted job")
 check(accelerating>10 and released==accelerating,"Stop lamps off while accelerating away (%d/%d frames)"%[released,accelerating])
 g.traffic=[c]
 var bay=c.duty.bay
 c.d=bay.d-bay.span-3.
 c.body.transform=brain.pose(c,c.d)
 c.recorded=c.d
 c.duty.last=c.d
 c.vel=5.
 g.mins=180.
 g.journal.target={"node":c.body}
 var total=c.duty.done
 for i in 1130:g.traffic_tick(dt,player,false,false)
 var info=brain.jobs.describe(c)
 print(info)
 check(c.body.visible and c.get("resting",false) and c.vel==0. and c.body.position.distance_to(bay.pos)<.15 and info.now.contains("Sleeping"),"Followed driver clocks out in the yard and sleeps")
 check(c.duty.done==total+1,"Waiting overnight never duplicates a delivery")
 g.mins=700.
 for i in 330:g.traffic_tick(dt,player,false,false)
 check(not c.get("resting",false) and c.vel>2. and c.body.position.distance_to(bay.pos)>15.,"Morning shift departs the same yard")
 g.free()
 quit(1 if failures else 0)
