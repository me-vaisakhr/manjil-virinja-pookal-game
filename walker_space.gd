extends RefCounted
# Schedule controllers supply the route point. Keep a second, physically
# occupied point while somebody steps round an obstruction and rejoins it.
const Geometry=preload("res://separation.gd")
const CELL=1.6
var tracks={}
var grid={}
var lanes={}
var probe=PhysicsShapeQueryParameters3D.new()

func _init():
 var sphere=SphereShape3D.new()
 sphere.radius=.214
 probe.shape=sphere
 probe.collision_mask=1

static func _cell(p:Vector2):
 return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func _mark(p:Vector3,r):
 var pt=Geometry.flat(p)
 var cell=_cell(pt)
 if not grid.has(cell):grid[cell]=[]
 grid[cell].append(Vector4(pt.x,pt.y,p.y,r))

func _near(g,point:Vector2,y:float):
 var local=[]
 var cell=_cell(point)
 for x in range(cell.x-1,cell.x+2):
  for z in range(cell.y-1,cell.y+2):
   var bucket=grid.get(Vector2i(x,z))
   if not bucket:continue
   for other in bucket:
    if absf(other.z-y)<1.39 and point.distance_squared_to(Vector2(other.x,other.y))<2.25:local.append(other)
 var cars=[]
 var brain=g.get("traffic_brain")
 if brain:
  # The traffic grid also includes parked two-wheelers and open doors.
  if not lanes.has(cell):
   var close=[]
   for c in brain.neighbours_point((Vector2(cell)+Vector2(.5,.5))*CELL,8.):
    if not c.person:close.append(c)
   lanes[cell]=close
  for c in lanes[cell]:
   if c.p.distance_squared_to(point)<(c.r+1.3)**2:cars.append(c)
 return [local,cars]

# Preserve the entry side of a bumper even when the scheduled route is
# already past the vehicle. Continue along its edge until clear of the corner.
static func _skirt(car,p,old,goal,r,pace,moving):
 var x=car.x
 var z=Vector2(-x.y,x.x)
 var q=Vector2((p-car.p).dot(x),(p-car.p).dot(z))
 var h=car.h+Vector2.ONE*(r+.04)
 if absf(q.x)>=h.x or absf(q.y)>=h.y:return p
 var last=Vector2((old-car.p).dot(x),(old-car.p).dot(z))
 var side=0 if absf(last.x)-h.x>=absf(last.y)-h.y else 1
 var along=1-side
 var travel=goal-car.p
 var dest=travel.dot(z if side==0 else x)
 var dir=signf(dest-last[along]) if absf(dest)>h[along] else (1. if last[along]>=0. else -1.)
 q[side]=h[side]*(-1. if last[side]<0. else 1.)
 q[along]=last[along]+(pace*dir if moving or absf(dest)>=h[along] else 0.)
 return car.p+x*q.x+z*q.y

static func _pass(p,old,goal,at,gap,pace,moving):
 var delta=p-at
 if delta.length_squared()>=gap*gap:return p
 var away=(old-at).normalized()
 if away.is_zero_approx():away=Vector2.RIGHT
 # If this is the destination (e.g. an occupied post office counter),
 # wait on the near edge instead of orbiting a stationary visitor.
 if not moving and goal.distance_squared_to(at)<gap*gap:return at+away*gap
 var side=Vector2(-away.y,away.x)
 if (goal-old).dot(side)<-.002:side=-side
 # Slide around the shoulder instead of oscillating in a head-on encounter.
 var normal=(away*gap+side*pace).normalized()
 return at+normal*gap

func _step(g,row,last,dt,r):
 var target=row.get("target",row.root.global_position)
 var goal=Geometry.flat(target)
 var old=goal
 var pace=1.55*dt
 if last and last.plan.distance_squared_to(goal)<1.:
  old=last.at
  pace=clampf(last.plan.distance_to(goal)+dt*.9,1.55*dt,4.9*dt)
 var travelling=row.mobile and (not last or last.plan.distance_squared_to(goal)>.0000001)
 var p=old.move_toward(goal,pace)
 var near=_near(g,p,target.y)
 for iteration in 3:
  var before=p
  for o in near[0]:
   p=_pass(p,old,goal,Vector2(o.x,o.y),o.w+r,pace,travelling)
  for car in near[1]:
   if car.role=="cart" and row.get("porter",false):continue
   p=_skirt(car,p,old,goal,r,pace,travelling)
  if p.is_equal_approx(before):break
 if not p.is_equal_approx(goal):
  # Only displaced steps need a static sweep. Normal route points have
  # already been surveyed. Never take a shortcut through a compound wall.
  var motion=Vector3(p.x-old.x,0.,p.y-old.y)
  if motion.length_squared()>.000001:
   probe.transform=Transform3D(Basis.IDENTITY,Vector3(old.x,target.y+.69,old.y))
   probe.motion=motion
   var hit=g.get_world_3d().direct_space_state.cast_motion(probe)
   if hit.size() and hit[0]<1.:
    p=old.lerp(p,hit[0])
 if row.has("target") or not p.is_equal_approx(goal):row.root.global_position=Vector3(p.x,target.y,p.y)
 return {"plan":goal,"at":p}

# These actors use the original cast for rendering but follow their own
# destination controllers. Only steer them while they are on foot.
static func _independent(g):
 var moving={}
 var stand=g.get("auto_stand")
 if stand:
  for r in stand.arrivals:
   if r.state in ["wait","approach","away","quote","pay"]:moving[r.m.root]=false
 var riders=g.get("passengers")
 if riders:
  for r in riders.calls:
   if r.state in ["wait","walk","errand","done"]:moving[r.m.root]=false
  if riders.riders and riders.riders[0].has("walk_to_school"):moving[riders.riders[0].m.root]=false
 var market=g.get("market_beat")
 if market and market.working:
  moving[market.people.officer.root]=false
  if market.people.porter.get("on_round",false):moving[market.people.porter.root]=true
 return moving

func resolve(g,rows,dt):
 grid.clear()
 lanes.clear()
 var next={}
 var moving=_independent(g)
 if rows.is_empty() and moving.is_empty():
  tracks.clear()
  return
 if g.mode in ["foot","sit","hen","fish"] and g.board.is_empty():_mark(g.actor.position,.33)
 var regular=[]
 for m in g.cast:
  if m==g.hero or m.get("ride_active",false) or not m.root.is_visible_in_tree():continue
  if m.root.global_position.distance_squared_to(g.actor.position)<57.*57.:
   if moving.has(m.root):
    regular.append({"root":m.root,"mobile":true,"child":m.profile.child,"porter":moving[m.root]})
   else:_mark(m.root.global_position,.245 if m.profile.child else .31)
 # A person using a desk or a stove owns that spot. Give walkers a stable
 # priority, depositing the resolved point before solving the next person.
 for row in rows:
  if not row.mobile and not row.get("standing",false):_mark(row.root.global_position,.245 if row.child else .31)
 for row in (rows if regular.is_empty() else regular+rows):
  if not row.mobile and not row.get("standing",false):continue
  var radius=.245 if row.child else .31
  var id=row.root.get_instance_id()
  next[id]=_step(g,row,tracks.get(id),dt,radius)
  _mark(row.root.global_position,radius)
 tracks=next
