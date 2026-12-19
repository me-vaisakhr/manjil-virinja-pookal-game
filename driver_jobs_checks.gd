extends SceneTree
# Exercise the real lane planner, parked delivery bodies and regional bus.
# Run with --headless --script res://driver_jobs_checks.gd. The fixture
# intentionally keeps the player's vehicles outside the road network.
var failures=0
func check(ok,title):
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",title)

class Map extends "res://transport.gd":
 var test=true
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
 var labels={}
 var completed={}
 var wait={}
 var worst=0.
 var leaps=0
 var summary={}
 var changes=0
 var places={}
 var stages={}
 var shortest=INF
 var destination_ok=true
 var stop_ok=true
 var transfers=true
 var paths={}
 var jobs=g.traffic_brain.jobs
 var count=g.traffic.size()
 var titles={}
 var loads={}
 var handled={}
 var stable=true
 for c in g.traffic:
  if c.kind in ["lorry","auto","matador"]:
   var sign0=c.art.get_node("RearName" if c.kind=="auto" else "CabName")
   var expected=preload("res://vehicle_names.gd").NAMES[c.vehicle_name]
   var readable=sign0.text==expected and sign0.font.has_char(0x0d15) and sign0.language=="ml"
   if c.kind=="lorry":readable=readable and c.art.get_node("RearName").text==expected
   check(readable and not titles.has(c.vehicle_name),c.driver+" has a distinct Malayalam nameboard "+expected)
   titles[c.vehicle_name]=true
  if c.kind=="lorry":loads[c.manifest]=true
  shortest=minf(shortest,c.path.get_baked_length())
  paths[c.path]=true
  visited[c.driver]=[]
  var duty=jobs.describe(c)
  destination_ok=destination_ok and duty.place!="" and duty.remaining>0. and duty.action!="" and duty.destination==c.duty.bay.pos
 check(shortest>1400. and paths.size()>=22 and count>=57,"Local and regional vehicles all have district routes")
 check(destination_ok,"Every driver has a first assignment, bay and remaining distance")
 for i in 4400:
  if g.bus_wait>0.:g.bus_wait-=dt
  else:g.traffic_brain.move_coach(g,dt,true)
  g.traffic_tick(dt,g.actor.position,false,false)
  var traffic=g.traffic_brain.by_body
  for entry in traffic.values():
   if entry.person or entry.controlled:continue
   for other in g.traffic_brain.neighbours(entry,9.):
    if other.person or entry.body.get_instance_id()>=other.body.get_instance_id():continue
    if preload("res://separation.gd").overlaps(entry.p,entry.x,entry.h,other.p,other.x,other.h):
     printerr("FAIL overlapping vehicles ",i," ",entry.role," ",other.role)
     g.free()
     quit(1)
     return
  for c in g.traffic:
   var d=g.traffic_brain.jobs.describe(c)
   var j=c.duty
   if labels.has(c.driver) and labels[c.driver].distance_to(c.body.position)>dt*17.+.17:leaps+=1
   labels[c.driver]=c.body.position
   wait[c.driver]=wait.get(c.driver,0.)+dt if c.vel<.1 and j.state!="handling" else 0.
   worst=maxf(worst,wait[c.driver])
   if wait[c.driver]>30 and i%400==0:print("Long wait ",c.driver," ",c.body.position," ",c.reason," ",j.state," ",wait[c.driver])
   if c.kind=="lorry":
    if c.course>0 and c.cargo!=c.manifest:stable=false
    if j.state!="handling" and c.course!=(5 if j.loaded else 0):stable=false
    if c.course>0 and c.course<5:handled[c.cargo]=true
   if j.state=="handling":
    places[d.place]=true
    stages[d.action]=true
   if j.done>completed.get(c.driver,0):
    completed[c.driver]=j.done
    stop_ok=stop_ok and absf(c.vel)<.13 and j.bay.pos.distance_to(c.body.position)<.2
    visited[c.driver].append(j.bay.title)
   if j.links>summary.get(c.driver,0):
    summary[c.driver]=j.links
    changes+=1
    if j.done<1:transfers=false
 check(loads.size()==6 and handled.size()==6 and stable,"Six cargoes load in stages, remain on board during travel and unload before switching jobs")
 check(g.passed.min()>0,"Through services enter Kadavu from all four directions")
 check(completed.size()==count and completed.values().min()>=2,"Every driver completes at least two jobs")
 check(stop_ok and places.size()>=23,"Only stationary vehicles complete jobs and cover the district")
 check(stages.size()>24,"Drivers have distinct pickup, handling and handover actions")
 check(changes>0 and transfers and leaps==0,"Drivers can change itinerary after a job, without jumping")
 check(worst<40.,"No sustained traffic queues during daytime service")
 print("Drivers ",count," paths ",paths.size()," shortest ",shortest," crossings ",g.passed," places ",places.size()," branch changes ",changes," longest wait ",worst," Joseph ",visited.Joseph)
 g.mins=180.
 g.traffic_brain.roster(g,g.actor.position,1.)
 var night=g.traffic.filter(func(c):return c.body.visible)
 check(night.size()<=10 and night.size()>0 and g.traffic.all(func(c):return c.body.visible or c.collider.collision_layer==0),"Night roster releases unused drivers and removes their colliders")
 g.mins=670.
 g.traffic_brain.roster(g,g.actor.position,1.)
 check(g.traffic.all(func(c):return c.body.visible and c.collider.collision_layer==4),"All drivers can return in the morning")
 g.free()
 quit(1 if failures else 0)
var visited={}
