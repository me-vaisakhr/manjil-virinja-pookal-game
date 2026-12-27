extends SceneTree
# Simulate a motorcycle pulling away mid-interview and stopping further
# along the public road. Only the player trajectory is scripted.
const DT=1./30.
var errors=0
func _initialize():run.call_deferred()
func check(ok,what):
 if not ok:
  printerr("FAIL ",what)
  errors+=1

func run():
 root.disable_3d=true
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await process_frame
 g.test=true
 g.arrival.cancel(g)
 var s=g.incidents
 s.restore({"cases":[{"kind":"Pedestrian","x":-86.,"z":-9.4,"fee":16,"left":true}]})
 var p=s.station
 var b=g.traffic_brain
 for c in g.traffic+b.commuters:c.body.hide()
 g.bus.hide()
 g.mode="foot"
 g.actor.position=Vector3(-86.,0.,-9.4)
 var prev=p.jeep.position
 var step=0.
 var far=0.
 var last=""
 var runs=0
 var first=false
 var second=false
 var resumed=false
 var idle=0.
 var mounted=false
 var moving_errors=0
 var close=false
 var distance=0.
 var reroutes=0
 var path=null
 for frame in 1700:
  var t=frame*DT
  if t>=4.:
   g.mode="moto"
   # Two departures force a return to the same Jeep after a roadside stop.
   g.speed=4. if t<20. or (t>=34. and t<44.) else 0.
   g.actor.position.x-=g.speed*DT
   g.actor.position.z=g.path_z(g.actor.position.x)+1.69
   g.actor.position.y=g.surface_height(g.actor.position.x,g.actor.position.z)+.48
   if g.speed==0.:g.actor.position.x+=.03*sin(t*21.)
  g.hero.root.position=g.actor.position
  g.game_time+=DT
  b.observe(g,g.actor.position,true)
  s.tick(g,DT)
  var a=s.alert()
  var gap=p.jeep.position.distance_to(g.actor.position)
  check(a.jeep==p.jeep.global_position and a.mounted==(p.phase in ["driving","returning"]),"map state")
  if p.phase!=last:
   print("t %.1f "%t,p.phase," gap %.1f "%gap," officer ",p.officer.position," Jeep ",p.jeep.position)
   if p.phase=="scene":
    runs+=1
    if t<4.:first=true
    if t>20.:second=true
   if p.phase=="collect" and t>=34.:resumed=true
   last=p.phase
  if a.mounted:
   mounted=true
   if path!=p.car.path:
    path=p.car.path
    reroutes+=1
   if t>10. and g.speed>0.:
    if gap<15.:close=true
    distance+=p.jeep.position.distance_to(prev)
  if t>5. and g.speed>0. and p.phase in ["approach","scene"]:moving_errors+=1
  if t>27. and t<34. and p.phase=="scene":idle+=DT
  step=maxf(step,p.jeep.position.distance_to(prev))
  prev=p.jeep.position
  if t>4.:far=maxf(far,p.officer.position.distance_to(p.jeep.position))
 print("Tracking distance ",distance," step ",step," foot range ",far," route changes ",reroutes," settles ",runs," stable ",idle)
 check(first and mounted,"switch from short foot approach to patrol Jeep")
 check(close and distance>40.,"follow the moving bike on the road")
 check(moving_errors==0 and far<20.,"no sustained foot pursuit of a moving bike")
 check(second and resumed,"exit then walk back and reboard")
 check(idle>3. and runs<=3,"steady stance beside a stopped bike")
 check(reroutes<17 and step<.5,"bounded routing and no position jumps")
 check(s.alert().fee==16 and s.alert().stars==3,"pursuit retains unpaid case")
 print("Police pursuit checks ",errors," failures.")
 quit(int(errors>0))
