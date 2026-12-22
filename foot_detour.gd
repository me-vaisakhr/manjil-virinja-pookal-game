extends RefCounted

# Build a short visibility graph only when an actual step was refused.
# Corners follow the live vehicle hull (including its yaw and open doors).
# Never put the bypass in a traffic lane, across a fence or in the water.
const Jobs=preload("res://pedestrian_jobs.gd")

static func flat(p:Vector3)->Vector2:
 return Vector2(p.x,p.z)

static func gap(p:Vector2,car)->float:
 var d=p-car.p
 return maxf(absf(d.dot(car.x))-car.h.x,absf(d.cross(car.x))-car.h.y)

static func _clear(g,grid,halted,a:Vector2,b:Vector2)->bool:
 var count=maxi(1,ceili(a.distance_to(b)/.13))
 var player=flat(g.actor.position)
 for i in range(1,count+1):
  var p=a.lerp(b,float(i)/count)
  if player.distance_squared_to(p)<.82*.82 and player.distance_squared_to(p)<player.distance_squared_to(a):return false
  for car in halted:
   # Allow a walker already up against the bumper to step away.
   if gap(p,car)<.36 and gap(p,car)<minf(.36,gap(a,car)+.00001):return false
  if not g.in_region(p.x,p.y,.6) or g.road_distance(p.x,p.y)<3.12:return false
  if absf(p.x-28.75)<56. and not g.crossing_at(p.x,p.y) and p.x>g.bank_at(p.y,true)-.65 and p.x<g.bank_at(p.y,false)+.65:return false
  for box in grid.get(Vector2i(floori(p.x*.125),floori(p.y*.125)),[]):
   if box[3] and box[3].disabled:continue
   var margin=(p-box[0]).abs()-box[1]
   if maxf(margin.x,margin.y)<.38:return false
 return true

static func _around(g,grid,halted,car,start:Vector2,goal:Vector2):
 var best=[]
 var cost=INF
 var right=car.x*(car.h.x+.60)
 var back=car.x.orthogonal()*(car.h.y+.60)
 var corners=[car.p-right-back,car.p+right-back,car.p+right+back,car.p-right+back]
 for i in 4:
  var first=corners[i]
  if not _clear(g,grid,halted,start,first):continue
  for direction in [1,-1]:
   var points=[first]
   var dist=start.distance_to(first)
   var point=first
   for step in 3:
    if step>0:
     var next=corners[posmod(i+step*direction,4)]
     dist+=point.distance_to(next)
     if dist+next.distance_to(goal)>=cost or not _clear(g,grid,halted,point,next):break
     points.append(next)
     point=next
    if dist+point.distance_to(goal)<cost and _clear(g,grid,halted,point,goal):
     cost=dist+point.distance_to(goal)
     best=points+[goal]
     break
 return best

static func begin(g,w,dt)->bool:
 if w.get("bypass_retry",0.)>0.:
  w.bypass_retry-=dt
  return false
 w.bypass_retry=.78
 var brain=g.traffic_brain
 if not brain.has_method("neighbours_point"):return false
 var start=flat(w.m.root.position)
 var parked=[]
 var blocker=null
 var closest=.54
 for car in brain.neighbours_point(start,21.):
  if car.person or absf(car.speed)>.16:continue
  parked.append(car)
  var d=gap(start,car)
  if d<closest:
   closest=d
   blocker=car
 # A stationary player can obstruct a footpath just like a parked car.
 var passing_player=not blocker
 if passing_player and start.distance_to(flat(g.actor.position))<1.05:
  blocker={"p":flat(g.actor.position),"x":Vector2.RIGHT,"h":Vector2(.38,.38),"r":.55}
 if not blocker:return false
 var phase=-1.
 var goal
 var district=w.get("regional",false)
 if district:
  var task=w.tasks[Jobs.district_index(w,w.phase)]
  phase=minf(task.arrival,w.phase+(blocker.r*2.+1.65)/w.speed)
  if phase<=w.phase:return false
  var offset=move_toward(task.from,task.dist,(phase-task.start)*w.speed)
  goal=flat(w.path.sample_baked(offset))
 else:
  var endpoint=flat(w.route[w.next])
  goal=start.move_toward(endpoint,blocker.r*2.+1.65)
  # Stay on the curved footpath instead of cutting across the bend.
  if w.west or w.who=="Sasi":
   goal.y=move_toward(start.y,endpoint.y,blocker.r*2.+1.65)
   goal.x=(Jobs._west(g,goal.y) if w.west else Jobs._east(g,goal.y)).x
  elif w.who=="Kannan":
   goal.x=move_toward(start.x,endpoint.x,blocker.r*2.+1.65)
   goal.y=g.path_z(goal.x)+3.28
 # Household workers are not in the pedestrian list. Leave their
 # working space clear when choosing which side to pass the player.
 if w.has("field_row"):
  for x in preload("res://paddy_beds.gd").WORK_X:
   parked.append({"p":Vector2(x,w.field_row),"x":Vector2.RIGHT,"h":Vector2(.45,.45)})
  # The path passes between palms. The first field walk can predate
  # the first drive, when the shared tree and post grid is built.
  if not g.walls.has_meta("district_grid"):
   var contact=preload("res://wheel_contact.gd").new()
   contact.g=g
   contact._map()
 var grid=g.walls.get_meta("district_grid",{})
 var points=_around(g,grid,parked,blocker,start,goal)
 if points.is_empty() and passing_player and w.has("field_row"):
  # The north bund narrows between a tree and the hoes. A tighter
  # corner can still clear the player (the same .82 m check applies).
  blocker.h=Vector2(.38,.30)
  points=_around(g,grid,parked,blocker,start,goal)
 if points.is_empty():return false
 w.bypass={"points":points,"phase":phase,"wait":0.,"last":start}
 w.bypass_retry=0.
 return true

# A route is only a suggestion. Recheck live traffic, people and speed
# every step, and never consume the original errand during a detour.
static func advance(g,w,dt,speed):
 var plan=w.bypass
 var root=w.m.root
 var p=flat(root.position)
 # A shift reset or a meal can relocate the same pooled actor.
 if p.distance_squared_to(plan.last)>.04:
  w.erase("bypass")
  return 0.
 var q=p.move_toward(plan.points[0],speed*dt)
 var next=Vector3(q.x,g.surface_height(q.x,q.y)+.018,q.y)
 var clear=g.traffic_brain.cross_safe(root.position,next)
 if q.distance_squared_to(flat(g.actor.position))<.82*.82 and q.distance_squared_to(flat(g.actor.position))<p.distance_squared_to(flat(g.actor.position)):clear=false
 for other in g.walker:
  if other.m.root==root or not other.m.root.visible:continue
  var there=flat(other.m.root.position)
  if q.distance_squared_to(there)<.8 and q.distance_squared_to(there)<p.distance_squared_to(there):
   clear=false
   break
 if not clear:
  plan.wait+=dt
  if plan.wait>1.15:w.erase("bypass")
  return 0.
 plan.wait=0.
 plan.last=q
 root.rotation.y=lerp_angle(root.rotation.y,atan2(p.x-q.x,p.y-q.y),minf(1.,dt*7.))
 root.position=next
 if q==plan.points[0]:
  plan.points.pop_front()
  if plan.points.is_empty():
   if plan.phase>=0.:w.phase=plan.phase
   w.erase("bypass")
 return p.distance_to(q)/maxf(.001,dt)
