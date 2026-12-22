extends SceneTree
# A streamed pedestrian has no physics body and isn't registered in cast.
# Exercise the real driver scan, swept advances and manual contact queries.
const Traffic=preload("res://traffic_brain.gd")
const Geo=preload("res://separation.gd")
const Wheel=preload("res://wheel_contact.gd")
class Road extends Node3D:
 var presence=preload("res://presence.gd").new()
 var actor={"position":Vector3.ZERO}
 var households={"visible":[]}
 var bus=Node3D.new()
 var bus_art=Node3D.new()
 var bus_speed=0.
 var service_model="bus"
 var bicycle=Node3D.new()
 var jeep=RigidBody3D.new()
 var jeep_art=Node3D.new()
 var yard_dog=Node3D.new()
 var riding={"machines":[]}
 var fowl=[]
 var traffic=[]
 var passengers
 var auto_stand
 var market_beat
 var walker=[]
 var cast=[]
 var stopped_for_people=0
 func in_region(_x,_z):return true
 func crossing_at(_x,_z):return false
 func river_depth(_x,_z):return 0.

var failures=0
func check(ok,msg):
 if not ok:
  if failures<7:printerr("FAIL ",msg)
  failures+=1

func _initialize():run.call_deferred()

func waiting(g,brain):
 var group=[]
 for name0 in ["Balan","Janaki","Omana","Constable","Porter"]:
  var node=Node3D.new()
  g.add_child(node)
  var model={"root":node}
  g.cast.append(model)
  group.append({"who":name0,"m":model,"state":"wait"})
 g.passengers={"riders":[group[0]],"calls":[group[1]]}
 g.auto_stand={"arrivals":[group[2]]}
 g.market_beat={"working":true,"people":{"officer":group[3].m,"porter":group[4].m}}
 brain.observe(g,Vector3.ZERO,true)
 for r in group:check(brain.by_body.has(r.m.root),"missed "+r.who)
 group[0].state="enter"
 group[1].state="ride"
 group[2].state="board"
 g.market_beat.working=false
 brain.observe(g,Vector3.ZERO,true)
 for r in group:check(not brain.by_body.has(r.m.root),"kept rider or absent staff "+r.who)

func run():
 var g=Road.new()
 root.add_child(g)
 for o in [g.bus,g.bus_art,g.bicycle,g.jeep,g.jeep_art,g.yard_dog]:
  g.add_child(o)
  o.position=Vector3(55.,0.,0.)
  o.hide()
 var person=Node3D.new()
 var vehicle=Node3D.new()
 g.add_child(person)
 g.add_child(vehicle)
 var resident={"m":{"root":person},"task":"Walking to work","walking":true}
 g.households.visible.append(resident)
 var path=Curve3D.new()
 path.add_point(Vector3(0.,0.,-19.))
 path.add_point(Vector3(0.,0.,31.))
 var car={"body":vehicle,"art":vehicle,"model":"taxi","path":path,"d":0.,"loop":false,"vel":7.,"lane":5}
 g.traffic=[car]
 var brain=Traffic.new()
 brain.reset(car)
 car.body.transform=brain.pose(car,0.)
 var dt=1./30.
 var stopped=false
 for i in 320:
  if i==139:resident.on_bus=true
  g.presence._collect(g)
  brain.observe(g,Vector3.ZERO,true)
  car.vel=move_toward(car.vel,brain.limit(g,car,7.,dt),dt*3.6)
  brain.advance(g,car,car.vel*dt)
  if i<139:
   check(car.body.position.z< -2.39,"vehicle entered pedestrian footprint")
   if i>106 and car.vel<.1 and car.sees==person:stopped=true
  else:check(not brain.by_body.has(person),"retired pedestrian retained")
 check(stopped,"no measured yield to a streamed walker")
 check(car.body.position.z>9.,"queue did not resume after crossing")
 check(not brain.hull_cache.has(person),"traffic cached a temporary model")
 resident.on_bus=false
 g.presence._collect(g)
 var contact=Wheel.new()
 contact.g=g
 contact.body=vehicle
 contact.half_size=Vector2(.96,2.17)
 contact.radius=contact.half_size.length()
 check(contact.obstruction(Vector3.ZERO,0.)=="Pedestrian","manual driver missed person")
 for machine in ["bike","scooter","bullet","jeep"]:
  check(not Geo.passage(g,vehicle,machine,Vector3(0.,0.,4.),0.,Vector3(0.,0.,-4.),0.),machine+" tunnelled through walker")
  var hit=Vector3(0.,0.,-Geo.SMALL[machine].y)
  check(Geo.passage(g,vehicle,machine,Vector3(0.,0.,-4.),0.,hit,0.),machine+" could not back away")
 g.households.visible.clear()
 g.presence._collect(g)
 check(contact.obstruction(Vector3.ZERO,0.)=="","blocked after boarding")
 waiting(g,brain)
 print("Traffic walker failures ",failures)
 quit(int(failures>0))
