extends RefCounted

# A bystander can assist one patient at a time. Use live pedestrians and
# passing vehicles, never duplicate a cast member or create traffic nearby.
const U=Vector3.UP
const HOSPITAL=Vector3(-74.,0.,-17.2)
const Hull=preload("res://separation.gd")
var runs=[]
var helpers=[]
var trips=[]

func _near(g,s,c,m,available):
 var node=m.root
 if not is_instance_valid(node) or node==c.victim or node==g.hero.root or not node.is_visible_in_tree():return
 if node.has_meta(&"road_injury") or m.profile.child or m.get("ride_active",false) or m.get("lap_mix",0.)>.05:return
 if not m.has("head") or node==s.station.officer or available.has(node):return
 var delta=node.global_position-c.at
 if delta.length_squared()>24.*24. or absf(delta.y)>2.:return
 var ray=PhysicsRayQueryParameters3D.create(node.global_position+U*1.25,c.at+U*.96,1)
 if g.get_world_3d().direct_space_state.intersect_ray(ray):return
 available[node]={"m":m,"at":node.global_position,"home":node.global_position,"gap":delta.length_squared(),"path":[],"age":0.,"case":c}

func respond(g,s,c,speed):
 var r=s.people.reactions.get(s.people._id(c.victim))
 if not r or not r.has("flight"):return
 var available={}
 for w in g.walker:
  if not w.get("abode",false):_near(g,s,c,w.m,available)
 for row in g.presence.rows:
  if row.mobile and not row.get("on_task",false) and row.has("model"):_near(g,s,c,row.model,available)
 var volunteers=available.values()
 volunteers.sort_custom(func(a,b):return a.gap<b.gap)
 if volunteers.is_empty():return
 var first=volunteers.front()
 first.m.root.set_meta(&"road_injury",true)
 var second=volunteers.size()>1
 if second:_report(g,s,volunteers[1])
 var transfer=speed>=6.5 and c.victim!=g.actor and c.victim!=g.hero.root and c.victim!=s.station.officer
 runs.append({"case":c,"patient":r,"helper":first,"transfer":transfer,"solo":not second,"phase":"approach","time":0.,"scan":0.,"vehicle":null,"elapsed":0.})
 # Hold the resting part of the fall, not the flight or the recovery.
 r.end=maxf(r.end,minf(14.,sqrt(first.gap)/2.6+4.6))

func _present(a):
 var root=a.m.root
 return is_instance_valid(root) and root.is_visible_in_tree() and not root.is_queued_for_deletion() and not a.m.get("ride_active",false)

func _release(s,a):
 var root=a.m.root
 if is_instance_valid(root) and not s.people.active(root):root.remove_meta(&"road_injury")

func _walk(g,a,target,dt,pace):
 var node=a.m.root
 target.y=g.surface_height(target.x,target.z)+.012
 var delta=target-a.at
 var speed=minf(pace,delta.length()/dt)
 if delta.length_squared()>.0001:
  node.rotation.y=rotate_toward(node.rotation.y,atan2(-delta.x,-delta.z),dt*7.)
  a.at=a.at.move_toward(target,dt*speed)
  a.at.y=g.surface_height(a.at.x,a.at.z)+.012
 node.global_position=a.at
 g.pose(a.m,dt,speed)
 g.finish_clothes(a.m)
 return a.at.distance_squared_to(target)<.02

# Route the reporter and the vehicle along the public road graph. Use the
# outside edge for walkers, a left-hand lane for through traffic.
func _route(g,s,start,destination,width):
 var nav=s.station.navigation
 if nav.sites.is_empty():nav._build(g)
 var a=nav.network.get_closest_point(Hull.flat(start))
 var b=nav.network.get_closest_point(Hull.flat(destination))
 var ids=nav.network.get_id_path(a,b)
 var points=[]
 for i in range(1,ids.size()):
  var p=nav.sites[ids[i]]
  var f=nav.sites[ids[i-1]].direction_to(nav.sites[ids[mini(i+1,ids.size()-1)]])
  var q=p+Vector2(f.y,-f.x)*width
  points.append(Vector3(q.x,g.surface_height(q.x,q.y)+.49,q.y))
 return points

func _report(g,s,a):
 a.m.root.set_meta(&"road_injury",true)
 a.path=_route(g,s,a.at,s.station.entry,3.24)
 a.path.append_array([s.station.WALK,s.station.entry,s.station.desk])
 a.back=a.path.duplicate()
 a.back.reverse()
 a.back.append(a.home)
 a.phase="witness"
 helpers.append(a)

func _messenger(g,s,a,dt):
 if not _present(a) or s.people.active(a.m.root):return true
 if a.path:
  if _walk(g,a,a.path.front(),dt,3.18 if a.phase=="witness" else 1.68):a.path.pop_front()
 elif a.phase=="witness":
  a.case.witness=true
  a.case.reported=true
  a.case.statement=true
  a.phase="statement"
  if g.actor.position.distance_to(a.at)<36.:g.message("A witness gave a statement at Kadavu station.")
 elif a.phase=="statement":
  a.age+=dt
  g.pose(a.m,dt,0.)
  a.m.fore[0].rotation.x=1.2+.35*sin(a.age*5.)
  if a.age>=2.6:
   a.phase="return"
   a.path=a.back
 else:return true
 return false

func _flag(g,r):
 var at=r.patient.at
 var best=null
 var range_sq=INF
 for c in g.traffic:
  if not c.body.visible or c.kind not in ["auto","saloon","taxi","matador"]:continue
  if c==g.hailed or c==g.ride or c.called or c.hold>0. or c.get("borrowed",false) or c.has("stand_fare"):continue
  if c.has("pickup") or c.has("bay") or not c.plan.is_empty() or c.get("coach",false) or c.get("clearing",false):continue
  if c.get("accident_until",0.)>g.game_time or c.get("resting",false) or c.get("finishing",false):continue
  var gap=c.body.to_local(at)
  if absf(gap.x)>6.8 or absf(gap.y)>1.8 or gap.z< -1.8 or gap.z>maxf(6.,5.+c.vel*c.vel/8.):continue
  if gap.length_squared()<range_sq:
   best=c
   range_sq=gap.length_squared()
 if best:
  best.called=true
  best.borrowed=true
  best.hospital_run=true
  r.vehicle=best
  r.phase="brake"
  g.message(best.driver+"   ·   I’ll take them to the hospital.",3.)

func _drive(g,c,dt,speed):
 var brain=g.traffic_brain
 var wanted=brain.limit(g,c,speed,dt)
 var last=c.vel
 c.vel=move_toward(c.vel,wanted,dt*(4.8 if wanted<c.vel else 2.23))
 var moved=brain.advance(g,c,c.vel*dt)
 c.collider.global_transform=c.body.global_transform
 c.brake_lit=g.traffic_braking(c,last,dt)
 c.angle=fposmod(c.angle+moved/c.radius,TAU)
 for wheel in c.roll:wheel.rotation.x=c.angle
 return absf(moved)

func _boarding(g,r,out):
 var c=r.vehicle
 var level=g.surface_height(c.body.position.x,c.body.position.z)-c.art.global_position.y
 r.hinge=null
 r.factor=g.RIDE_SCALE[c.kind]
 if g.Hinge.FIT.has(c.kind):
  r.hinge=g.Hinge.plan(c.art,c.kind,1.,level,c.seat,r.factor,2.3)
  r.hinge.progress=1. if out else 0.
  r.curb=r.hinge.start
 else:r.curb=Vector3(1.45,level,-.34)
 r.time=0.
 r.phase="exit" if out else "walk"
 r.steps=[]
 var origin=c.art.to_local(r.patient.at)
 if not out and origin.x<.2:
  var end=(c.length+.65)*(-1. if origin.z<0. else 1.)
  r.steps=[c.art.to_global(Vector3(-1.62,level,end)),c.art.to_global(Vector3(1.62,level,end))]
 r.steps.append(c.art.to_global(r.curb))

func _step(g,r,dt,out):
 var m=r.patient.m
 var c=r.vehicle
 r.time+=dt
 var t=minf(1.,r.time/(r.hinge.duration if r.hinge else 2.1))
 if r.hinge:
  var old=g.open_side
  g.Hinge.play(g,m,r.hinge,r.time,out,dt)
  g.open_side=old
 else:g.StepIn.place(g,m,c.art,r.curb,c.seat,r.factor,1.-t if out else t,out,dt,c.kind,1.)
 g.finish_clothes(m)
 return t>=1.

func _seat(g,r,dt):
 var m=r.patient.m
 var c=r.vehicle
 g.pose(m,dt,0.,2)
 m.root.global_transform=c.art.global_transform*Transform3D(Basis(U,PI).scaled(Vector3.ONE*r.factor),c.seat)
 m.body.position=U*.101-m.body.basis*(U*.79)
 g.StepIn.seated(g,m,c.art,c.seat,r.factor,c.kind,1.)
 g.finish_clothes(m)

func _leg(g,s,trip,destination,back):
 var c=trip.vehicle
 var path=Curve3D.new()
 var start=c.body.position
 path.add_point(start)
 var points=_route(g,s,start,destination,1.63)
 if points.size()>1 and c.body.basis.z.dot(points[1]-start)<0.:
  # Turn across to the opposite lane at walking speed.
  var axis=c.body.basis.z
  for j in range(1,9):
   var angle=j*PI/8.
   path.add_point(start+(axis*sin(angle)-c.body.basis.x*(1.-cos(angle)))*1.72)
 for point in points:
  if point.distance_to(path.get_point_position(path.point_count-1))>.62:path.add_point(point)
 if back:path.add_point(destination)
 elif points.is_empty():
  path.add_point(start+c.body.basis.z*.25)
 for i in range(1,path.point_count-1):
  var tangent=(path.get_point_position(i+1)-path.get_point_position(i-1))*.14
  path.set_point_in(i,-tangent)
  path.set_point_out(i,tangent)
 c.path=path
 c.d=0.
 c.loop=false
 g.traffic_brain.reset(c)
 trip.phase="return" if back else "hospital"
 trip.stall=0.

func _restore(g,trip):
 var c=trip.vehicle
 if trip.has("original"):
  c.path=trip.original.path
  c.d=trip.original.d
  c.loop=trip.original.loop
 g.traffic_brain.reset(c)
 c.called=false
 c.borrowed=false
 c.erase("hospital_run")
 c.hold=.68
 c.vel=0.
 if c.door:c.door.rotation.y=0.

func _trip(g,s,r,dt):
 var c=r.vehicle
 if r.phase in ["hospital","return"]:
  var left=maxf(0.,c.path.get_baked_length()-c.d)
  var moved=_drive(g,c,dt,minf(8.3,sqrt(5.5*left)) if left>.12 else 0.)
  r.stall=r.stall+dt if moved<.001 else 0.
  if r.phase=="hospital" and _present(r.patient):_seat(g,r,dt)
  if r.stall>3. and c.sees and c.plan.is_empty() and left>18.:
   var hull=g.traffic_brain.by_body.get(c.body)
   if hull:g.traffic_brain.try_pass(g,c,hull)
   r.stall=0.
  if left>.14 or absf(c.vel)>.02:return false
  if r.phase=="return":
   _restore(g,r)
   return true
  if _present(r.patient):
   _boarding(g,r,true)
  else:_leg(g,s,r,r.original.at,true)
 elif r.phase=="exit":
  if not _present(r.patient) or _step(g,r,dt,true):
   var m=r.patient.m
   if _present(r.patient):
    m.root.remove_meta(&"road_patient_seated")
    m.root.scale=r.scale
    m.pedestrian=r.pedestrian
    r.patient.at=m.root.global_position
    # The passenger door is on the left. If the building is across
    # the road, walk around the car before crossing into the forecourt.
    r.steps=[]
    var door=c.body.to_local(HOSPITAL)
    if door.x<0.:
     var around=(c.length+.98)*(-1. if door.z<0. else 1.)
     r.steps=[c.body.to_global(Vector3(1.54,0.,around)),c.body.to_global(Vector3(-1.62,0.,around))]
    r.steps.append(HOSPITAL)
    r.phase="intake"
    r.time=0.
    s.recovery.assist(g,m.root)
    if g.actor.position.distance_to(HOSPITAL)<30.:g.message("Hospital   ·   The injured passenger has arrived.")
   else:_leg(g,s,r,r.original.at,true)
 elif r.phase=="intake":
  if _present(r.patient):
   var next=r.patient.at.move_toward(r.steps.front(),dt*1.19)
   if not g.traffic_brain.cross_safe(r.patient.at,next):
    g.pose(r.patient.m,dt,0.)
    return false
   if _walk(g,r.patient,r.steps.front(),dt,1.19):r.steps.pop_front()
  if not _present(r.patient) or not r.steps:
   if _present(r.patient):
    r.patient.kind="rejoin"
    r.patient.end=0.
   _leg(g,s,r,r.original.at,true)
 return false

func _done(g,s,r):
 var a=r.helper
 if r.phase=="hospital" and r.vehicle:trips.append(r)
 elif r.vehicle:_restore(g,r)
 if r.solo and _present(a) and not s.people.active(a.m.root):_report(g,s,a)
 else:_release(s,a)

func _care(g,s,r,dt):
 var a=r.helper
 var p=r.patient
 var m=p.m
 var c=r.case
 r.elapsed+=dt
 r.time+=dt
 if not _present(p) or p.kind=="rejoin":return true
 if r.phase=="walk":
  if _present(a):
   var side=a.at-p.at
   var offset=(a.at-p.at).normalized()*.69
   var goal=p.at+offset
   if side.length_squared()>1.2 and r.vehicle.body.to_local(goal).x>1.18 and p.at.distance_to(r.steps.back())>2.:
    _walk(g,a,goal,dt,1.47)
  if _walk(g,p,r.steps.front(),dt,1.28):r.steps.pop_front()
  if not r.steps:
   r.phase="board"
   r.time=0.
   m.pedestrian=false
   m.root.set_meta(&"road_patient_seated",true)
  return false
 if r.phase=="board":
  if _step(g,r,dt,false):
   var car=r.vehicle
   r.original={"path":car.path,"d":car.d,"loop":car.loop,"at":car.body.position}
   _leg(g,s,r,HOSPITAL,false)
   return true
  return false
 if r.phase=="rise":
  if _present(a):
   a.m.root.global_position=a.at
   g.pose(a.m,dt,0.)
   g.grasp(a.m,1,m.fore[0].global_position,.84)
  if p.age>=p.end-dt:
   p.kind="transfer"
   r.scale=m.root.scale
   r.pedestrian=m.get("pedestrian",true)
   c.transport=true
   _boarding(g,r,false)
  return false
 if not _present(a) or s.people.active(a.m.root) and r.phase!="help":return true
 if r.phase=="approach":
  if p.assisted:return true
  # The root is at the feet. Approach the elbow from the side, so the
  # helper can actually reach the arm without stepping over the patient.
  var chest=p.at+p.direction*(.76 if p.room else .32)*p.scale_y
  if not a.has("side"):
   a.side=U.cross(p.direction)
   if a.side.dot(a.at-p.at)<0.:a.side=-a.side
  var target=chest+a.side*.81
  if _walk(g,a,target,dt,2.87) and s.people.can_help(c.victim):
   if s.people.reactions.has(a.m.root.get_instance_id()):s.people.reactions.erase(a.m.root.get_instance_id())
   var pose=s.people._begin(g,a.m.root,"help",a.at-chest,2.25)
   if not pose:return true
   pose.contact=m.fore[0 if a.at.distance_to(m.fore[0].global_position)<a.at.distance_to(m.fore[1].global_position) else 1]
   c.bystander=true
   r.phase="help"
   r.time=0.
   s.recovery.assist(g,m.root)
   if r.transfer:p.end=maxf(p.end,p.age+5.2)
   elif m.root==g.hero.root:p.end=p.age+2.6
   else:
    # Checking on a patient is not an instant cure. Keep time to get off
    # the bike and personally help, even with a volunteer right beside us.
    p.end=maxf(9.5,p.age+2.6)
  return false
 a.m.root.global_position=a.at
 if r.phase=="help":
  if r.time<2.32:return false
  if not r.transfer or c.helped:return true
  a.m.root.set_meta(&"road_injury",true)
  r.phase="signal"
  r.time=0.
  r.scan=.81
 if r.phase=="signal":
  if r.time>17. or c.helped:return true
  p.end=maxf(p.end,p.age+2.65)
  g.pose(a.m,dt,0.)
  a.m.arms[0].rotation=Vector3(2.42,0.,-.45-.26*sin(r.time*7.))
  r.scan-=dt
  if r.scan<=0.:
   _flag(g,r)
   r.scan=.21
 elif r.phase=="brake":
  _drive(g,r.vehicle,dt,0.)
  if absf(r.vehicle.vel)<.03:
   p.assisted=true
   p.end=p.age+2.46
   r.phase="rise"
 return false

func tick(g,s,dt):
 if dt<=0.:return
 for i in range(trips.size()-1,-1,-1):
  if _trip(g,s,trips[i],dt):trips.remove_at(i)
 for i in range(helpers.size()-1,-1,-1):
  var a=helpers[i]
  if _messenger(g,s,a,dt):
   _release(s,a)
   helpers.remove_at(i)
 for i in range(runs.size()-1,-1,-1):
  var r=runs[i]
  if _care(g,s,r,dt):
   _done(g,s,r)
   runs.remove_at(i)
