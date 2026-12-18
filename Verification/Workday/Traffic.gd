extends SceneTree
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
 if OS.get_cmdline_user_args().has("region"):preload("res://circuits.gd").new().build(g)
 var dt=.0625
 var seen={}
 for i in 5000:
  if g.bus_wait>0.:g.bus_wait-=dt;seen[g.stop_idx]=true
  else:g.traffic_brain.move_coach(g,dt,true)
  g.traffic_tick(dt,g.actor.position,false,false)
  if i%800==719 or i==2319:
   print(i," ",g.passed," ",seen," ",g.traffic_brain.jobs.bays.size())
   for c in g.traffic:
    if c.lane>=4 and c.pause<4.:continue
    print(c.driver," ",c.duty.done," ",c.duty.state," ",c.body.position," waiting ",c.pause," ",c.reason)
 quit()
