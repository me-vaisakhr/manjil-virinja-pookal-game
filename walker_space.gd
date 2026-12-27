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

# Plan against this frame's *routes*, before the serial collision pass.
# Facing neighbours each make half the room. A stationary player need not
# move. A stable side avoids the back-and-forth dance of two late dodges.
func _intentions(g,rows):
 var field={}
 if g.mode=="foot" and g.board.is_empty():
  var player=g.actor.position
  var origin=Geometry.flat(player)
  field[Vector2i((origin/4.).floor())]=[[origin,Vector2.ZERO,player.y]]
 for row in rows:
  if not row.mobile or row.has("target") or row.get("on_task",false) or not row.has("model"):continue
  var root=row.root
  var pos=root.global_position
  if pos.distance_squared_to(g.actor.position)>22.*22.:continue
  var last=tracks.get(root.get_instance_id())
  if not last or row.model.get("lap_mix",0.)>.01 or root.has_meta(&"road_injury"):continue
  var goal=Geometry.flat(pos)
  var step=goal-last.plan
  if step.length_squared()<.0000001 or step.length_squared()>.09:continue
  var cell=Vector2i((goal/4.).floor())
  var run=[goal,step.normalized(),pos.y]
  if not field.has(cell):field[cell]=[]
  field[cell].append(run)
  row.path_run=run
 return field

func _margin(field,run,last,dt):
 var cell=Vector2i((run[0]/4.).floor())
 var fwd=run[1]
 var side=Vector2(fwd.y,-fwd.x)
 var wish=0.
 for x in range(cell.x-1,cell.x+2):
  for z in range(cell.y-1,cell.y+2):
   var others=field.get(Vector2i(x,z))
   if not others:continue
   for other in others:
    if absf(other[2]-run[2])>.34:continue
    var player=other[1]==Vector2.ZERO
    if not player and fwd.dot(other[1])>-.85:continue
    var diff=other[0]-run[0]
    var ahead=diff.dot(fwd)
    if ahead<-.32 or ahead>3.91:continue
    var gap=diff.dot(side)
    var amount=(1.04 if player else 1.32)-absf(gap)
    if amount<=0.:continue
    var weight=1.-smoothstep(.58,3.04 if player else 3.91,ahead)
    var candidate=amount*weight*(1. if player else .5)
    if absf(candidate)>absf(wish):wish=-candidate if gap>.035 else candidate
 var previous=last.get("offset",Vector2.ZERO)
 var rate=1.34 if wish!=0. else .72
 return previous.move_toward(side*wish,rate*dt)

# Gait was sampled at the schedule mark. Replant at the resolved mark,
# carrying the previous support point into this step. The upper body can
# turn into the bend without taking an already planted sole with it.
static func _follow(g,row,last,result,old,dt):
 if not row.mobile or not row.has("model") or not row.model.has("footwork"):return
 var m=row.model
 var foot=m.footwork
 if not row.get("path_run") or not foot.ready or not foot.walking:return
 if Geometry.flat(foot.pos).distance_squared_to(result.plan)>.00001:return
 if not g.has_method("plant") or not m.has("body") or not m.has("head"):return
 var d=result.offset-last.get("offset",Vector2.ZERO)
 if d.length_squared()>.012:return
 var delta=Vector3(d.x,0.,d.y)
 var heading=-m.root.global_basis.z.normalized()
 var turn=Geometry.flat(heading).angle_to(result.at-old) if result.at.distance_squared_to(old)>.000001 else 0.
 var yaw=lerpf(last.get("turn",0.),clampf(-turn,-.49,.49),1.-exp(-10.*dt))
 result.turn=yaw
 var targets=[m.feet[0].global_transform,m.feet[1].global_transform]
 var hip=m.body.transform*m.hips.position
 var rot=Basis(Vector3.UP,yaw)
 m.body.transform=Transform3D(rot,hip-rot*hip)*m.body.transform
 # Stride blends a creeping walker's neck back to its gait angle only
 # partially. Scale the counterturn by that blend to avoid accumulation.
 m.head.rotation.y-=yaw*.46*smoothstep(0.,1.,m.get("stride",0.))
 result.held=[false,false]
 for i in 2:
  var ankle=targets[i]
  if m.grounded[i]!=null:
   result.held[i]=true
   if last.has("held") and last.held[i]:
    ankle.origin-=delta
    m.grounded[i]-=delta
    foot.soles[i]-=delta
  g.plant(m,i,ankle.origin,-ankle.basis.z)
  m.feet[i].global_basis=ankle.basis
 if m.get("has_wrap",false):g.finish_clothes(m)

func _step(g,row,last,dt,r,field):
 var target=row.get("target",row.root.global_position)
 var goal=Geometry.flat(target)
 var old=goal
 var pace=1.55*dt
 if last and last.plan.distance_squared_to(goal)<1.:
  old=last.at
  pace=clampf(last.plan.distance_to(goal)+dt*.9,1.55*dt,4.9*dt)
 var travelling=row.mobile and (not last or last.plan.distance_squared_to(goal)>.0000001)
 var offset=Vector2.ZERO
 if row.has("path_run") and last:
  offset=_margin(field,row.path_run,last,dt)
 var p=old.move_toward(goal+offset,pace)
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
 var result={"plan":goal,"at":p}
 if last and (offset!=Vector2.ZERO or last.has("offset")):
  # Record actual progress only. A blocked lane cannot accrue a hidden
  # offset that would suddenly be applied on the other side of a wall.
  offset=(p-goal).limit_length(offset.length())
  result.offset=offset
  _follow(g,row,last,result,old,dt)
  if offset==Vector2.ZERO and absf(result.get("turn",0.))<.002:result.erase("offset")
 row.erase("path_run")
 return result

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
 var field=_intentions(g,rows)
 for row in (rows if regular.is_empty() else regular+rows):
  if not row.mobile and not row.get("standing",false):continue
  var radius=.245 if row.child else .31
  var id=row.root.get_instance_id()
  next[id]=_step(g,row,tracks.get(id),dt,radius,field)
  _mark(row.root.global_position,radius)
 tracks=next
