extends SceneTree
# Run with godot --headless --path . --script res://obstruction_checks.gd
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func _ready():
  set_physics_process(false)
  add_child(sight.shield)
  test=true
  environment()
  grade()
  walls=StaticBody3D.new()
  add_child(walls)
  floor_forms=StaticBody3D.new()
  add_child(floor_forms)
  vehicles()
  bus_body=make_barrier(bus,2.48,2.87,8.84)
  jeep=VehicleBody3D.new()
  add_child(jeep)
  jeep_art=Fleet.mount(jeep,"jeep")
  yard_dog=Node3D.new()
  add_child(yard_dog)
  actor=CharacterBody3D.new()
  add_child(actor)
  cam=Camera3D.new()
  add_child(cam)
  actor.position=Vector3(-10.,2.,45.)
  hero=person(actor.position,ivory,teal)
  contacts.setup(self)
  for node in [jeep,yard_dog,bus]:node.hide()
  traffic_brain.junctions.append(Vector2(road(-11.),-11.))
  mins=650.
 func message(_a,_b=0.):pass
func _init():call_deferred("run")
const DT=.05
var failures=0
var passed=0
func check(ok,label):
 if ok:passed+=1
 else:
  failures+=1
  printerr("FAIL ",label)
func run():
 var g=Trial.new()
 root.add_child(g)
 await physics_frame
 var brain=g.traffic_brain
 var rescue=brain.rescue
 var path=Curve3D.new()
 for z in range(30,91):
  path.add_point(Vector3(1.46,g.surface_height(1.46,z)+.49,z))
 var all=[]
 for i in [0,1,2,3,4,5,6,8]:
  var c=g.spawn_traffic(i,0,path,10.)
  c.body.hide()
  c.hold=0.
  all.append(c)
 var coach_path=Curve3D.new()
 for z in range(30,91):coach_path.add_point(Vector3(1.46,g.surface_height(1.46,z)+.034,z))
 var bus={"body":g.bus,"path":coach_path,"model":"bus","lane":2,"vel":0.,"loop":false,"coach":true,"d":10.}
 brain.coach=bus
 all.append(bus)
 for i in all.size():
  var c=all[i]
  var target_z=-11. if i==2 else 51.
  if i==2:
   var approach=Curve3D.new()
   for z in range(-34,31):
    var x=g.road(z)+1.46
    approach.add_point(Vector3(x,g.surface_height(x,z)+.49,z))
   c.path=approach
  c.body.show()
  c.loop=false
  c.d=10.
  c.vel=3.
  brain.reset(c)
  c.body.transform=brain.pose(c,c.d)
  var old_count=g.cast.size()
  var sequence=[]
  var p=Vector3(g.road(target_z)+1.46,.0,target_z)
  p.y=g.surface_height(p.x,p.z)+.03
  g.bicycle.transform=Transform3D(Basis(Vector3.UP,PI*.5 if i%2 else 0.),p)
  var follower=all[1] if i==0 else {}
  if follower:
   c.vel=0.
   c.reason="bicycle"
   c.headway=2.
   c.sees=g.bicycle
   g.mode="bike"
   brain.observe(g,g.actor.position,false)
   check(not rescue.request(g,brain,c),"A ridden bicycle stays with its rider")
   g.mode="foot"
   c.vel=3.
   brain.reset(c)
   follower.body.show()
   follower.loop=false
   follower.d=2.
   follower.vel=2.
   brain.reset(follower)
   follower.body.transform=brain.pose(follower,follower.d)
  var junction_stop=false
  var obstruction=0
  var paused_at=null
  var crossed=false
  var multiple=false
  var stopped=Vector3.ZERO
  var max_move=0.
  var max_hand=0.
  var high=0.
  var walk=0.
  var worst=0.
  var pen=0.
  var prior=null
  var reason=""
  var t=0.
  for j in 1600:
   t+=DT
   g.cars_clock+=DT
   g.game_time+=DT
   if i==1 and rescue.phase=="carry":
    if obstruction<140:g.actor.position=rescue.plan.end
    else:g.actor.position=Vector3(-10.,2.,45.)
    obstruction+=1
   brain.observe(g,g.actor.position,false)
   brain.rescue.tick(g,brain,DT)
   if c.body==g.bus:c.vel=g.bus_speed if rescue.busy() else c.vel
   var ask=brain.limit(g,c,4.,DT)
   c.vel=move_toward(c.vel,ask,4.4*DT)
   brain.advance(g,c,c.vel*DT)
   if follower:
    var wish=brain.limit(g,follower,4.,DT)
    follower.vel=move_toward(follower.vel,wish,4.4*DT)
    brain.advance(g,follower,follower.vel*DT)
    if follower.get("clearing",false):multiple=true
   if c.reason:reason=c.reason
   if c.reason=="junction" and c.sees==g.bicycle and c.vel<.02:junction_stop=true
   if rescue.busy():
    if rescue.phase not in sequence:
     sequence.append(rescue.phase)
    if stopped==Vector3.ZERO:stopped=c.body.position
    max_move=maxf(max_move,stopped.distance_to(c.body.position))
    max_hand=maxf(max_hand,rescue.grip_error)
    if rescue.helper.root.visible:
     var now=rescue.helper.root.position
     if prior!=null:
      worst=maxf(worst,now.distance_to(prior))
      walk+=now.distance_to(prior)
     prior=now
    if c.get("art") and c.art.has_node("FrontR"):high=maxf(high,absf(c.art.get_node("FrontR").rotation.y))
    if rescue.phase=="carry":
     var helper=rescue.helper
     var hand_delta=helper.hands[1].global_position-helper.hands[0].global_position
     if hand_delta.dot(helper.root.basis.x)<0.:crossed=true
     if i==1 and rescue.paused>1.:
      if paused_at==null:paused_at=g.bicycle.position
      elif paused_at!=g.bicycle.position:failures+=1
     var bike=brain.by_body[g.bicycle]
     var car=brain.by_body[c.body]
     pen=maxf(pen,brain.Geometry.depth(bike.p,bike.x,bike.h,car.p,car.x,car.h))
   elif c.body.position.z>target_z+3.:break
  print(c.model," ",sequence," end ",g.bicycle.position," arm ",snapped(max_hand,.001)," car ",c.body.position," body delta ",snapped(worst,.001)," prev ",reason," time ",snapped(t,.1))
  check(sequence==["exit","walk","grip","carry","park","return","enter"],c.model+" completes every stage")
  check(not rescue.busy() and g.cast.size()==old_count and not c.body.has_meta("clearing"),c.model+" returns occupant")
  check(max_move<.01 and pen<.0001 and walk>3.,c.model+" stays put while worker is outside")
  check(g.road_distance(g.bicycle.position.x,g.bicycle.position.z)>3.9 and c.body.position.z>target_z+3.,c.model+" clears lane and departs")
  check(max_hand<.067 and not crossed,c.model+" hands follow bike, arms stay uncrossed")
  if follower:
   check(not multiple and follower.body.position.z>41.,"First driver alone helps, following traffic resumes")
   follower.body.hide()
  if i==2:
   check(junction_stop,"Lorry clears a bicycle beyond the junction stop line")
  if i==1:check(paused_at!=null,"Helper pauses for a pedestrian entering the path")
  if c.get("art") and c.art.has_node("FrontR"):check(high>.92 and absf(c.art.get_node("FrontR").rotation.y)<.001,c.model+" driver door opens and closes")
  if rescue.busy():rescue._finish(g,brain)
  c.body.hide()
  await process_frame
 print("OBSTRUCTION ",passed," checks, failures ",failures)
 g.free()
 quit(1 if failures else 0)
