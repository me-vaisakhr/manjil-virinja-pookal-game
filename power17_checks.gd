extends SceneTree
# Standalone straight-road regression. Run from the project directory with
# godot --headless --fixed-fps 60 --script res://power17_checks.gd
# The Jeep uses the real VehicleBody3D and its four suspension ray casts.
# Motorcycles use their mesh-measured hubs. No village or traffic is loaded.
class TestRoad:
 extends "res://transport.gd"
 var service_model="bus"
 var riding=preload("res://riding.gd").new()
 func road_distance(_x,_z):return 0.
 func surface_height(_x,_z):return 0.

const Road=preload("res://road_dynamics.gd")
const DT=1./60.
var failures=0
var checks=0
func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func _initialize():
 call_deferred("run")

func level_road():
 var g=TestRoad.new()
 root.add_child(g)
 g.bus=Node3D.new()
 g.bicycle=Node3D.new()
 for other in [g.bus,g.bicycle]:
  other.visible=false
  g.add_child(other)
 var t=StaticBody3D.new()
 var p=CollisionShape3D.new()
 p.shape=BoxShape3D.new()
 p.shape.size=Vector3(9000.,1.,2000.)
 p.position.y=-.5
 t.add_child(p)
 g.add_child(t)
 g.create_motor()
 return g

func jeep_braking(g,wet):
 var origin=g.jeep.position
 for i in 600:
  g.motor_tick(DT,Vector2.ZERO,true,wet)
  await physics_frame
  if absf(g.car_velocity)<.2:return origin.distance_to(g.jeep.position)
 return INF

func test_jeep(g):
 for i in 75:await physics_frame
 check(g.tires.all(func(w):return w.is_in_contact()),"four tyres in contact")
 g.motor.start()
 var shifts=[1]
 var at40=-1.
 var at10=0.
 for i in 3600:
  g.motor_tick(DT,Vector2.DOWN,false,false)
  await physics_frame
  if shifts.back()!=g.motor.gear:shifts.append(g.motor.gear)
  if at40<0 and g.car_velocity*3.6>40.:at40=(i+1)*DT
  if i==599:at10=g.car_velocity*3.6
 var last=g.car_velocity*3.6
 print("jeep 40 km/h in %.2f s, %.2f at 10 s, %.2f at 60 s, gears "%[at40,at10,last],shifts)
 check(at40>0 and at40<7 and at10>55 and last>90 and last<125,"Jeep clears former plateau and cutoff")
 check(shifts==[1,2,3,4],"Jeep takes each ratio once under full throttle")
 check(not g.motor.change(-1,g.car_velocity),"no reverse engagement at speed")
 check(await jeep_braking(g,false)<95.,"Jeep brakes from terminal speed")
 var stops=[]
 for wet in [false,true]:
  for i in 600:
   g.motor_tick(DT,Vector2.DOWN,false,wet)
   await physics_frame
   if g.car_velocity*3.6>=50.:break
  check(g.car_velocity*3.6>=50.,"Jeep reaches braking test speed")
  stops.append(await jeep_braking(g,wet))
 print("Jeep from 50 km/h, dry %.2f m / wet %.2f m"%stops)
 check(stops[0]>10. and stops[1]>stops[0]+2. and stops[1]<35.,"Jeep takes longer to stop in rain")
 for i in 200:
  g.motor_tick(DT,Vector2.UP,false,false)
  await physics_frame
 check(g.motor.gear==-1 and g.car_velocity< -1.,"Jeep reverses from rest")
 await jeep_braking(g,false)
 for i in 900:
  g.motor_tick(DT,Vector2.DOWN,false,false)
  await physics_frame
 var before=g.jeep.basis.z
 for i in 120:
  g.motor_tick(DT,Vector2(1.,1.),false,false)
  await physics_frame
 var delta=before.angle_to(g.jeep.basis.z)
 print("Jeep two-second turn %.1f degrees, speed %.2f km/h"%[rad_to_deg(delta),g.car_velocity*3.6])
 check(delta>.14 and delta<1.2 and g.jeep.basis.y.y>.9 and g.car_velocity>12.,"high-speed steering remains progressive and upright")

func test_machines(g):
 g.riding.setup(g)
 for m in g.riding.machines:
  # Two clear lanes on the western bank, well away from either river edge.
  m.art.position=Vector3(-180. if m.kind=="scooter" else -220.,0.,-850.)
  m.yaw=0.
  m.running=true
  var at40=-1.
  for i in 3600:
   g.riding.integrate(g,m,DT,Vector2.DOWN,false)
   if at40<0 and m.speed*3.6>40.:at40=(i+1)*DT
  print(m.kind," 40 km/h in %.2f s, %.2f at 60 s"%[at40,m.speed*3.6])
  check(at40>0 and at40<8. and m.gear==4 and m.speed*3.6>(85. if m.kind=="bullet" else 69.),m.kind+" clears the former governor")
  for i in 360:g.riding.integrate(g,m,DT,Vector2.ZERO,true)
  check(is_zero_approx(m.speed),m.kind+" stops from full speed")

func test_fleet():
 for model in Road.ENGINES:
  var m=Road.new()
  var at40=-1.
  m.setup(model)
  for i in 3600:
   m.update(DT,1.,0.,false,0.,0.,1.)
   if at40<0 and m.speed*3.6>40.:at40=(i+1)*DT
  print(model," 40 km/h in %.2f s, %.2f at 60 s"%[at40,m.speed*3.6])
  check(at40>0 and at40<20. and m.speed*3.6>55. and m.gear==m.max_gear,model+" reaches high gear and sustains road speed")
  for i in 480:m.update(DT,0.,0.,true,0.,0.,1.)
  check(is_zero_approx(m.speed),model+" stops from full speed")

func run():
 var g=level_road()
 await test_jeep(g)
 test_machines(g)
 test_fleet()
 preload("res://road_dynamics_checks.gd").run(self)
 print("Powertrain checks ",checks,", failures ",failures)
 quit(1 if failures else 0)
