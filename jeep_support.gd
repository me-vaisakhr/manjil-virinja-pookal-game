extends RefCounted

# Use the actual vehicle footprint for parking. This never runs per frame.
const Geo=preload("res://separation.gd")
var pending={}
var legacy=false

func snapshot(g):
 # The chassis pivots about the locked centre as the suspension leans.
 # Save that point so repeated reloads on a camber do not inch downhill.
 var p=g.jeep.to_global(g.jeep.center_of_mass)
 var front=g.jeep.basis.z
 return {"x":p.x,"z":p.z,"heading":atan2(front.x,front.z),"driver":g.mode=="jeep"}

func read_save(g,data,path):
 pending={"pose":data.get("parked_jeep",{}),"trip":data.get("school_trip",{})}
 # 21.1 didn't record the lift or the jeep transform. Never infer a fare,
 # a passenger, or a completed job from the damage record.
 legacy=(path=="user://monsoon211.json" or data.get("offer_school_recovery",false)==true) and g.damage.loss("jeep")>=1. and not g.flags.has("school_lift")
 if g.passengers!=null:apply_save(g)

func _valid(data):
 if not data is Dictionary:return false
 for key in ["x","z","heading"]:
  var n=data.get(key)
  if not (n is float or n is int) or not is_finite(n):return false
 return absf(data.heading)<=TAU

func apply_save(g):
 if pending.is_empty():return
 var d=pending.pose
 if _valid(d) and g.in_region(d.x,d.z,2.):
  var p=Vector3(d.x,0,d.z)
  var place=_spot(g,p,d.heading)
  var nearby=Geo.flat(g.actor.position).distance_to(Geo.flat(p))<3.2
  var driver=d.get("driver",false)==true
  if place.is_empty():place=_verge(g,p)
  if not place.is_empty():
   var gap=Geo.flat(g.actor.position)-Geo.flat(place.p)
   var side=Geo.axis(place.angle)
   var inside=absf(gap.dot(side))<1.25 and absf(gap.cross(side))<2.18
   _place(g,place,driver or inside or (nearby and p.distance_to(place.p)>3.))
 g.passengers.restore_school(pending.trip)
 pending={}

func offer(g):
 if not legacy:return
 g.menu("Resume Balan’s school lift?\n21.1 omitted the jeep’s position. Resume to repair it\nand meet Balan on a nearby verge.",
  [["Resume with Balan by the road",_accept.bind(g)],["Continue without a lift",_decline.bind(g)]])

func _accept(g):
 legacy=false
 var place=_verge(g,g.actor.position)
 if place.is_empty():
  g.reset_car()
  g.leave_vehicle(g.truck_start+Vector3(0,-.74,1.74))
 else:_place(g,place,true)
 g.motor.service()
 g.damage.repair(g,"jeep")
 g.passengers.restore_school({"active":true})
 g.message("Jeep repaired   ·   E   Get in     I   Start     Q   Drop off at school",6.)
 g.update_camera(1.)

func _decline(g):
 legacy=false
 g.message("G   Find Balan by the banyan     ·     U   Repair beside the jeep",5.)

func service(g):
 if g.mode!="jeep":
  if g.mode!="foot" or g.inside(g.actor.position) or g.pos.distance_to(g.jeep.position)>3.1:return false
  if g.active!="Jeep" and not g.bonnet and (g.loan.near() or g.loan.service_near() or g.active=="Motorcycle"):return false
 if g.jeep.linear_velocity.length()>.45:
  g.message("Hold Space until the jeep stops, then press U.")
 elif g.passengers.locked("jeep"):
  g.message("Wait for Balan to clear the door, then press U.")
 elif g.motor.running or g.motor.crank_time>0.:
  g.message("I   Switch off the engine first, then press U.")
 elif g.motor.temp>85.:
  g.message("Coolant at %d°C   ·   Wait until 85°C to service."%ceili(g.motor.temp))
 else:
  g.motor.service()
  g.damage.repair(g,"jeep")
  g.damage.previous_speed=0.
  g.message("Jeep serviced   ·   "+("I   Start engine" if g.mode=="jeep" else ("E   Close bonnet, then E   Drive" if g.bonnet else "E   Drive, then I   Start")))
  g.save_game()
 g.update_prompt()
 g.update_goal()
 return true

func _clear(g,p,u,half):
 var grid=g.walls.get_meta("district_grid",{})
 var cell=Vector2i(floori(p.x/8.),floori(p.y/8.))
 for b in grid.get(cell,[]):
  if b[3] and b[3].disabled:continue
  if Geo.overlaps(p,u,half,b[0],Vector2.RIGHT,b[1],.09):return false
 if Geo.obstacle(g,g.jeep,p,u,half,p,u,.09)!="":return false
 for m in g.cast:
  if m==g.hero or not m.root.visible:continue
  if g.passengers.school_active() and m.root==g.passengers.chosen.m.root:continue
  var d=Geo.flat(m.root.position)-p
  if absf(d.dot(u))<half.x+.37 and absf(d.cross(u))<half.y+.37:return false
 return true

func _spot(g,p,a):
 if not g.in_region(p.x,p.z,3.):return {}
 var side=Geo.axis(a)
 var front=Vector2(-side.y,side.x)
 var xy=Geo.flat(p)
 var stand=xy-side*1.73
 var y=g.surface_height(p.x,p.z)
 for q in [xy,stand,xy+front*1.65,xy-front*1.65,xy+side*.87,xy-side*.87]:
  if g.river_depth(q.x,q.y)>0. and not g.crossing_at(q.x,q.y):return {}
  if absf(g.surface_height(q.x,q.y)-y)>.38:return {}
 if not _clear(g,xy,side,Geo.SMALL.jeep) or not _clear(g,xy-side*1.46,side,Vector2(.53,.55)):return {}
 return {"p":Vector3(p.x,y+.84,p.z),"angle":a,"door":Vector3(stand.x,g.surface_height(stand.x,stand.y)+.055,stand.y)}

func _verge(g,at):
 # Project onto the nearest curved road, then try both shoulders and
 # a small number of alternatives along the road, clear of junctions.
 var distance=INF
 var index=2
 var horizontal=true
 for i in 5:
  var dx=absf(at.x-g.road_x(i,at.z))
  var dz=absf(at.z-g.road_z(i,at.x))
  if minf(dx,dz)<distance:
   distance=minf(dx,dz)
   index=i
   horizontal=dz<=dx
 var origin=at.x if horizontal else at.z
 for delta in [0.,4.,-4.,8.,-8.,14.,-14.,23.,-23.,35.,-35.]:
  var x=origin+delta
  var p=Vector2(x,g.road_z(index,x)) if horizontal else Vector2(g.road_x(index,x),x)
  var next=Vector2(x+.5,g.road_z(index,x+.5)) if horizontal else Vector2(g.road_x(index,x+.5),x+.5)
  var forward=(next-p).normalized()
  var normal=Vector2(forward.y,-forward.x)
  var home=Geo.flat(g.passengers.riders[0].dest)-p
  var heading=atan2(forward.x,forward.y)+(PI if home.dot(forward)<0. else 0.)
  var sign0=1. if normal.dot(Geo.flat(at)-p)>=0. else -1.
  for side in [sign0,-sign0]:
   var q=p+normal*side*5.32
   if g.road_distance(q.x,q.y)<4.45:continue
   var spot=_spot(g,Vector3(q.x,0,q.y),heading)
   if not spot.is_empty():return spot
 return {}

func _place(g,place,at_door):
 g.motor.stop()
 g.engine_on=false
 g.motor_sound.stop()
 g.bonnet=false
 g.open_side=0
 for leaf in ["FrontL","FrontR"]:g.jeep_art.get_node(leaf).rotation.y=0.
 g.motor.gear=1
 g.motor.shift=0.
 g.jeep.engine_force=0.
 g.car_velocity=0.
 g.car_steer=0.
 g.jeep.steering=0.
 g.damage.previous_speed=0.
 g.set_jeep_parked(true)
 g.jeep.linear_velocity=Vector3.ZERO
 g.jeep.angular_velocity=Vector3.ZERO
 g.jeep.global_transform=Transform3D(Basis(Vector3.UP,place.angle),place.p)
 g.jeep.reset_physics_interpolation()
 if at_door:
  g.board={}
  g.leave_vehicle(place.door)
  g.hero.root.position=place.door
  g.yaw=place.angle-PI*.5
  g.pitch=.27
  g.use_view=false
  g.home_view=false
  g.in_house=false

func recover(g):
 if not (g.mode in ["foot","jeep"] and g.passengers.school_active()):return false
 if g.hailed:g.cancel_hail()
 var place=_verge(g,g.jeep.position)
 g.wading._clear()
 g.board={}
 g.passengers.reset_vehicle("jeep")
 if place.is_empty():
  g.reset_car()
  g.leave_vehicle(g.truck_start+Vector3(0,-.74,1.74))
 else:_place(g,place,true)
 g.passengers.restore_school({"active":true})
 g.message("Balan is still aboard   ·   "+("U   Repair jeep" if g.damage.loss("jeep")>=1. else "E   Drive, then I   Start"))
 g.save_game()
 return true
