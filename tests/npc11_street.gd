extends SceneTree
# Exercise the actual queue controller without running the bus timetable.
const ID=preload("res://identity.gd")
const DT=1./60.
class Queue extends "res://passengers.gd":
 func _init(village):g=village
class Trial extends "res://cast.gd":
 var cam=Camera3D.new()
 var bus_speed=3.
 var mode="foot"
 var game_time=0.
 var pos=Vector3(0.,0.,-4.)
 var raining=false
 var samples=0
 var soles=[]
 func surface_height(_x,_z):return 0.
 func pose(m,dt,speed,option=0):
  super.pose(m,dt,speed,option)
  samples+=1
  soles=[m.feet[0].global_position,m.feet[1].global_position]
var g
var service
var failures={}
var checks=0
func check(ok,label):
 checks+=1
 if not ok:failures[label]=failures.get(label,0)+1
func _initialize():run.call_deferred()

func wait(r):
 g.game_time+=DT
 service.wait_pose(r,DT)

func run():
 g=Trial.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.bus=Node3D.new()
 g.add_child(g.bus)
 g.bus.position=Vector3(20.,0.,-3.)
 service=Queue.new(g)
 var wrist_step=0.
 var angle_step=0.
 var min_dot=1.
 for id in [0,1,2,4,7,10,13,16,17]:
  var p=ID.preset(id)
  var r=service.new_rider("Queue","bus",Vector3.ZERO,p.shirt,p.cloth,p.female,Vector3.ZERO,.889,p)
  var m=r.m
  var prev=[]
  var state=g.rng.state
  g.game_time=2.*(13.+posmod(p.seed,7))-.19*posmod(p.seed,59)
  for i in 350:
   wait(r)
   for j in 2:
    var wrist=m.body.to_local(m.hands[j].global_position)
    check(m.feet[j].global_position.distance_to(g.soles[j])<.0001,"sole moved")
    if i==0:prev.append([wrist,m.fore[j].basis])
    wrist_step=maxf(wrist_step,wrist.distance_to(prev[j][0]))
    angle_step=maxf(angle_step,m.fore[j].basis.get_rotation_quaternion().angle_to(prev[j][1].get_rotation_quaternion()))
    prev[j]=[wrist,m.fore[j].basis]
   if i==96:
    var left=m.body.to_local(m.hands[1].global_position)
    var right=m.body.to_local(m.hands[0].global_position)
    if m.has("watch_hour"):
     var dial=m.fore[1].get_node("WristDial")
     var eyes=m.head.to_global(Vector3(0.,.152,-.117))
     min_dot=minf(min_dot,dial.global_basis.x.normalized().dot((eyes-dial.global_position).normalized()))
     check(left.y>1.20 and m.head.rotation.x<-.5,"watch reading")
    elif p.manner in [1,4]:
     check(left.y>1.3 and right.x>.04,"reflective stance")
    else:check(right.y>.90 and m.head.rotation.y<-.32,"looking down the road")
  check(m.body.to_local(m.hands[1].global_position).y<.9,"release")
  check(g.rng.state==state and not r.called and r.state=="wait" and r.time==0.,"schedule or random stream changed")
  if id==0:
   for reason in ["rain","speech","parcel","cup"]:
    g.game_time=35.
    g.raining=reason=="rain"
    r.speech=1. if reason=="speech" else 0.
    r.bought=reason=="parcel"
    m.holding_cup=reason=="cup"
    for i in 35:wait(r)
    check(m.body.to_local(m.hands[1].global_position).y<.9,"arm override during "+reason)
   m.holding_cup=false
   for distance in [3.,26.,44.]:
    g.cam.position=Vector3(0.,1.,-distance)
    g.samples=0
    for i in 60:wait(r)
    var cap=60 if distance==3. else (10 if distance==26. else 4)
    check(g.samples<=cap and g.samples>=cap-2,"cadence "+str(distance))
    print(distance," m  ",g.samples," samples")
   g.bus.position=Vector3(6.5,0.,-.5)
   var count=g.samples
   wait(r)
   check(r.called and r.greet>0. and g.samples==count+1,"missed approach while distant")
   g.bus.position=Vector3(20.,0.,-3.)
   g.cam.position=Vector3.ZERO
  m.root.free()
  g.cast.clear()
 check(wrist_step<.09 and angle_step<.36,"arm jump")
 check(min_dot>.64,"dial faces away")
 g.free()
 print("Queue checks ",checks," max wrist step ",wrist_step," elbow rotation ",angle_step," watch alignment ",min_dot," failures ",failures)
 quit(int(not failures.is_empty()))
