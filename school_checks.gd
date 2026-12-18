extends SceneTree

# Run with godot --headless --path . --script res://school_checks.gd.
# Isolate the passenger state machine, using a real physics floor and
# a small stub for the rig. Never open the user save or load the village.
const Trips=preload("res://passengers.gd")

class Village extends Node3D:
 const Hinge=preload("res://hinge.gd")
 var ivory=Color.WHITE
 var teal=Color.TEAL
 var truck_start=Vector3(12,.84,-3.54)
 var route=[]
 var rng=RandomNumberGenerator.new()
 var flags={}
 var cash=39
 var mode="foot"
 var board={}
 var hailed=null
 var bonnet=false
 var open_side=0
 var in_house=false
 var pos=Vector3(-132.,0.,-12.)
 var task=""
 var objective=""
 var goal_pos=Vector3.ZERO
 var jeep=VehicleBody3D.new()
 var jeep_art=Node3D.new()
 var actor=CharacterBody3D.new()
 var walker=[]
 var bus=Node3D.new()
 var bus_speed=0.
 var traffic=[]
 var bicycle=Node3D.new()
 var riding={"machines":[]}
 var yard_dog=Node3D.new()
 var fowl=[]
 var bus_art=Node3D.new()
 var canoe=null
 var moored=-1
 var traffic_brain=preload("res://traffic_brain.gd").new()
 var walls=Node3D.new()
 var fauna={"herd":[]}
 var damage=preload("res://damage.gd").new()
 var StepIn=self
 var inertia=self
 var passengers
 var actions=[]
 var note=""
 var payouts=0
 var saved_trip={}

 func _ready():
  for i in 7:route.append(Vector3.ZERO)
  add_child(damage.effects.cloud)
  add_child(damage.effects.light)
  add_child(walls)
  for n in [bus,bus_art,bicycle,yard_dog]:add_child(n)
  traffic_brain.service12=self
  add_child(jeep)
  jeep.freeze=true
  jeep.collision_layer=2
  var frame=CollisionShape3D.new()
  frame.shape=BoxShape3D.new()
  frame.shape.size=Vector3(1.70,.822,3.579)
  frame.position=Vector3(0,.264,-.036)
  jeep.add_child(frame)
  jeep.add_child(jeep_art)
  var leaf=Node3D.new()
  leaf.name="FrontL"
  leaf.position=Vector3(.73,0.,.33)
  jeep_art.add_child(leaf)
  jeep.position=pos+Vector3(0,.5,-2.55)
  add_child(actor)
  actor.collision_layer=8
  actor.position=pos
  var cap=CollisionShape3D.new()
  cap.shape=CapsuleShape3D.new()
  cap.shape.radius=.32
  cap.shape.height=1.73
  cap.position.y=.868
  actor.add_child(cap)
  var floor_body=StaticBody3D.new()
  add_child(floor_body)
  var tile=CollisionShape3D.new()
  tile.shape=BoxShape3D.new()
  tile.shape.size=Vector3(30.,.2,30.)
  floor_body.add_child(tile)
  floor_body.position=Vector3(0,-.1,-33.)
  passengers=Trips.new(self)

 func person(p,_shirt,_cloth,_a,_female,_b,_profile):
  var rig=Node3D.new()
  add_child(rig)
  rig.position=p
  var body=Node3D.new()
  rig.add_child(body)
  return {"root":rig,"body":body}
 func kerb(_g,_idx,_d,_w):return Vector3.ZERO
 func bus_entry(_art):return 0.
 func height_at(_x,_z):return 0.
 func surface_height(_x,_z):return 0.
 func road(_z):return .1
 func dock_point(_idx,_side):return Vector3.ZERO
 func pose(_rig,_dt,_speed,_seat=0):pass
 func seated(_g,_m,_art,_seat,_size,_kind,_side):pass
 func apply_live(_art,_m,_f):pass
 func rest_lap(_m):pass
 func menu(msg,buttons):
  note=msg
  actions=buttons
 func choose(i):
  var action=actions[i][1]
  actions=[]
  action.call()
  saved_trip=passengers.snapshot_school()
 func message(msg,_t=0.):note=msg
 func finished(msg):
  note=msg
  payouts+=1
 func reset_car():
  passengers.reset_vehicle("jeep")
  jeep.global_transform=Transform3D(Basis(Vector3.UP,PI*.5),truck_start)
  jeep.linear_velocity=Vector3.ZERO
  if mode=="jeep":leave_vehicle(truck_start+Vector3(0,0,2))
 func leave_vehicle(p):
  mode="foot"
  actor.position=p
  pos=p

var failures=0
var checks=0
func check(ok,msg):
 checks+=1
 if not ok:
  failures+=1
  push_error(msg)

func _initialize():
 test.call_deferred()

func test():
 var g=Village.new()
 root.add_child(g)
 var trips=g.passengers
 var b=trips.riders[0]
 var active={"active":true}
 check(not trips.restore_school({}) and not trips.school_active(),"Empty legacy save must not invent a passenger")
 check(not trips.restore_school(null) and not trips.school_active(),"Malformed save does not recreate passenger")
 check(trips.restore_school(active) and b.state=="ride","Offer accepted")
 g.mode="drive"
 check(not trips.guide(),"Another job keeps its objective")
 g.mode="foot"
 g.damage.records.jeep={"wear":1.}
 check(trips.guide() and g.objective.begins_with("U"),"Broken jeep hints at roadside repair")
 g.damage.records.clear()
 check(trips.guide() and g.objective.begins_with("E"),"Close enough to reboard")
 g.mode="jeep"
 check(trips.guide() and g.goal_pos==b.dest,"Route goes to the gate once driving")
 g.mode="foot"
 g.pos+=Vector3(10.,0.,0.)
 check(trips.guide() and g.goal_pos==g.jeep.position,"On foot route returns to the jeep")
 trips.route_key()
 g.choose(1)
 check(g.jeep.position==g.truck_start and b.state=="ride" and g.saved_trip==active and g.cash==39,"Restart by the banyan")
 g.mode="jeep"
 trips.route_key()
 g.choose(2)
 check(g.mode=="foot" and b.state=="wait" and g.saved_trip.is_empty() and g.cash==39,"Cancel without paying")
 g.jeep.position=Vector3(-132.,.5,-12.)
 g.pos=b.home
 trips.selected=0
 check(trips.guide() and g.goal_pos==b.home and g.objective.begins_with("Q"),"Recall guide points to Balan when jeep is missing")
 check(trips.speak() and g.actions.size()==2,"Offer to return misplaced jeep")
 g.choose(0)
 check(g.jeep.position==g.truck_start and not trips.school_active(),"Recall without boarding")
 check(trips.candidate()==b,"Can offer Balan a new ride")
 trips.accept(b)
 var saved=JSON.parse_string(JSON.stringify(trips.snapshot_school()))
 check(b.state=="enter" and saved==active,"Boarding saves as pending")
 trips.reset()
 g.jeep.position=b.dest+Vector3(0,.5,-6.)
 check(trips.at_school(b),"Roadside drop by the other end of the gate")
 g.jeep.position=b.dest+Vector3(5.,.5,0.)
 check(not trips.at_school(b),"No drop across the road")
 g.jeep.global_transform=Transform3D(Basis(Vector3.UP,PI),b.dest+Vector3(-.5,.5,.06))
 check(trips.restore_school(saved) and b.m.root.position.distance_to(g.jeep.position)<.8,"Reload seats Balan where jeep was recovered")
 g.mode="jeep"
 g.jeep.linear_velocity=Vector3(1.,0.,0.)
 trips.speak()
 check(b.state=="ride" and g.cash==39 and g.note.contains("Brake"),"Cannot pay or exit while moving")
 g.jeep.linear_velocity=Vector3.ZERO
 await physics_frame
 await physics_frame
 var onlooker=g.person(g.jeep_art.to_global(Vector3(1.34,-.5,-.28)),null,null,null,null,null,null)
 g.walker=[{"m":onlooker}]
 trips.speak()
 check(b.state=="ride" and g.note.contains("blocked"),"Pedestrian blocking the door")
 onlooker.root.position=g.jeep_art.to_global(Vector3(1.89,-.5,.33))
 trips.speak()
 check(b.state=="exit" and b.stop.distance_to(onlooker.root.position)>=.69,"Use an alternate clear landing")
 check(g.cash==39 and trips.snapshot_school()==active,"No early payment")
 trips.restore_school(active)
 g.walker=[]
 g.mode="foot"
 g.pos=g.jeep.position+Vector3(2.,0.,0.)
 check(trips.guide() and g.objective.begins_with("Q"),"Can drop off on foot")
 trips.speak()
 if b.state=="exit":trips.move_rider(b,b.duration+1.)
 check(g.cash==42 and g.payouts==1 and b.state=="done" and trips.snapshot_school().is_empty(),"One payout after exit")
 check(not trips.restore_school(active) and g.cash==42 and not trips.school_active(),"No duplicate payout from stale snapshot")
 g.traffic_brain.observe(g,g.actor.position,false)
 var car=g.traffic_brain.by_body[g.jeep]
 check(g.traffic_brain.by_body.has(b.m.root) and g.traffic_brain.by_body[b.m.root].person,"Traffic sees the walking passenger")
 # Opposite kerb, parked jeep between Balan and the school.
 b.m.root.position=g.jeep.position+Vector3(1.78,-.5,0.)
 g.actor.position=Vector3(10.,0.,0.)
 var clear=true
 for frame in 500:
  if not b.has("walk_to_school"):break
  trips._walk_to_school(b,1./30.)
  var p=b.m.root.position
  var d=Vector2(p.x,p.z)-car.p
  if absf(d.dot(car.x))<1.2 and absf(d.cross(car.x))<2.12:clear=false
 check(clear and not b.has("walk_to_school") and b.m.root.position.distance_to(Trips.SCHOOL_PAVEMENT)<.45,"Walk around a parked jeep to the school pavement")
 g.traffic_brain.observe(g,g.actor.position,false)
 check(not g.traffic_brain.by_body.has(b.m.root),"Crossing ends at the school")
 g.jeep.position=Vector3(8,0,0)
 b.m.root.position=Vector3(-2,0,-34.5)
 b.walk_to_school={"path":[],"retry":0.}
 g.actor.position=Vector3(-4,0,-34.5)
 g.traffic_brain.observe(g,g.actor.position,false)
 var gap=INF
 for frame in 360:
  if not b.has("walk_to_school"):break
  trips._walk_to_school(b,1./30.)
  gap=minf(gap,b.m.root.position.distance_to(g.actor.position))
 check(gap>=.67 and not b.has("walk_to_school"),"Balan can pass a stationary player")
 g.free()
 print("School checks: ",checks,", failures: ",failures)
 quit(1 if failures else 0)
