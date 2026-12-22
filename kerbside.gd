extends RefCounted
# A hail reserves a temporary left-side layby on this driver's actual lane.
# Use the delivery planner's offset curve, reservations and merge priority.
# Never treat "zero speed" (a junction queue, crossing, etc.) as permission
# to open a passenger door.
const Geo=preload("res://separation.gd")
const Hinge=preload("res://hinge.gd")
const WALK_LIMIT=20.
const PREFERRED=12.
const CALL_RANGE=35.


static func parked(c):
 if c.has("pickup"):return c.pickup=="parked"
 return c.has("bay") and c.has("duty") and c.duty.state=="handling"

static func available(c):
 if c.has("sand_run") or c.has("stand_fare"):return false
 if c.get("finishing",false) or c.get("resting",false) or c.get("clearing",false):return false
 if not c.get("plan",{}).is_empty() or c.get("rollback",0.)>0.:return false
 if c.has("pickup"):return c.pickup!="leaving"
 return not c.has("bay") or c.duty.state in ["parking","handling"]

static func _clear(grid,p,u,h):
 var cell=Vector2i(floori(p.x/8.),floori(p.y/8.))
 if grid.has(cell):
  for b in grid[cell]:
   if b[3] and b[3].disabled:continue
   if Geo.overlaps(p,u,h,b[0],Vector2.RIGHT,b[1],.16):return false
 return true

func _room(g,c,bay):
 var brain=g.traffic_brain
 var probe={"path":c.path,"bay":bay,"loop":true}
 var ext=Geo.ENVELOPE[c.model]
 var dims=Vector2(ext.x,(ext.y+ext.z)*.5)
 var offset=(ext.z-ext.y)*.5
 var berth=brain.pose(probe,bay.d)
 var q=berth.origin
 # Leave a full through lane even beside the wide mirrors of an oncoming
 # coach. No stopping under a bridge, in the river or inside an intersection.
 if g.road_distance(q.x,q.z)<3.08+ext.x:return false
 var pivot=Geo.flat(q)
 for j in brain.junctions:
  if pivot.distance_squared_to(j)<121.:return false
 for used in brain.jobs.bays:
  if used!=c.get("bay") and q.distance_squared_to(used.pos)<14.*14.:return false
 var left=brain.axis(berth)
 var forward=Vector2(-left.y,left.x)
 var centre=pivot+forward*offset
 var grid=brain.jobs.grid
 var ground=g.surface_height(q.x,q.z)
 var near=brain.neighbours_point(centre,bay.span+dims.y+7.)
 # A clear stopping place can still have a parked motorcycle in the
 # approach curve. Test both wheel paths and the overhang on the way out.
 var parked_hulls=[]
 for obj in near:
  if obj.body!=c.body and obj.controlled and not obj.person and absf(obj.speed)<.18:
   parked_hulls.append(obj)
 var seats=[Hinge.VAN_FRONT.z,Hinge.VAN_BENCH.z] if c.kind=="matador" else [c.seat.z]
 for z in seats:
  var foot=pivot+left*(2.043 if c.kind=="lorry" else 1.835)+forward*z
  var area=Vector2(.59,.88)
  if not _clear(grid,foot,left,area):return false
  if absf(g.surface_height(foot.x,foot.y)-ground)>.35:return false
  if g.bank_clearance(foot.x,foot.y,1.,1.)<.18:return false
  for o in near:
   if o.body!=c.body and o.role!="player" and Geo.overlaps(foot,left,area,o.p,o.x,o.h,.22):return false
 for o in near:
  if o.body!=c.body and Geo.overlaps(centre,left,dims,o.p,o.x,o.h,.30):return false
 # Check the whole approach and departure swept by this particular body.
 # Dynamic traffic still gets the normal frame-by-frame collision check.
 var inc=4 if not parked_hulls.is_empty() else 1
 var radius=ceili(bay.span*inc)
 for i in range(-radius,radius+1):
  var k=float(i)/inc
  var t=brain.pose(probe,bay.d+k)
  var u=brain.axis(t)
  var p=Geo.flat(t.origin)+Vector2(-u.y,u.x)*offset
  for obj in parked_hulls:
   if Geo.overlaps(p,u,dims,obj.p,obj.x,obj.h,.21):return false
  if not _clear(grid,p,u,dims):return false
  if absf(k)<=bay.span-2.:
   if p.x>g.bank_at(p.y,true)-ext.z and p.x<g.bank_at(p.y,false)+ext.z:return false
   if u.dot(left)<.82:return false
  if abs(k)<=3 and g.road_distance(p.x,p.y)<3.+ext.x:return false
 bay.pos=Vector3(q.x,ground+.49,q.z)
 bay.door=_door(c,berth,ground)
 return true

static func _door(c,berth,ground):
 var q=berth.origin
 return Vector3(q.x,ground+.8,q.z)+berth.basis.x*1.91+berth.basis.z*c.seat.z

static func _walk(player,p):
 return Geo.flat(player).distance_to(Geo.flat(p))

# Compare left-side passenger doors, never the current position of a driver
# or the middle of the road. Previewing a driver must not hold a parking bay.
func offer(g,c,player,drop=false):
 if c.has("sand_run"):return {}
 var brain=g.traffic_brain
 if not brain.jobs.initialized:brain.jobs.setup(g)
 if not c.has("plan") or (c.recorded>=0. and absf(c.recorded-c.d)>.05):brain.reset(c)
 if c.has("bay"):
  if not parked(c) and c.get("pickup","")!="pulling" and c.duty.state!="parking":return {}
  if drop:return {"bay":c.bay}
  var t=brain.pose(c,c.bay.d)
  var door=_door(c,t,g.surface_height(t.origin.x,t.origin.z))
  var walk=_walk(player,door)
  if walk>WALK_LIMIT:return {}
  # Delivery stops clear the truck, but may lack a passenger footpath.
  if not c.has("pickup") and not _room(g,c,c.bay.duplicate()):return {}
  return {"bay":c.bay,"door":door,"walk":walk}
 if not c.plan.is_empty() or c.rollback>0. or c.vel<-.01:return {}
 var ext=Geo.ENVELOPE[c.model]
 var span=16. if c.kind=="lorry" else (10.5 if c.kind=="auto" else 13.)
 # A low-speed lorry can use a slightly tighter approach. Keep an entire
 # straight metre before the turn and full braking distance at higher speed.
 if not drop and c.kind=="lorry" and c.vel<7.5:span=14.
 var length=c.path.get_baked_length()
 var start=maxf(span+1.,c.vel*c.vel/4.15+3.)
 var shift=1.96+ext.x
 var choices=[]
 # Drop-offs retain the long forward search so a passenger can always
 # disembark beyond a bridge. Hails only consider nearby, forward laybys.
 var steps=34 if drop else maxi(0,ceili(_walk(c.body.position,player)+WALK_LIMIT+6.-start))
 for i in steps:
  var gap=start+float(i)
  if drop:gap=start+float(mini(i,14))*2.15+float(maxi(i-14,0))*3.1
  if not c.loop and c.d+gap+span>=length:break
  var d=fposmod(c.d+gap,length)
  var bay={"d":d,"span":span,"offset":shift,"drop":drop}
  if drop:
   if _room(g,c,bay):return {"bay":bay}
   continue
  var t=brain.pose({"path":c.path,"bay":bay,"loop":true},d)
  var door=_door(c,t,t.origin.y)
  var walk=_walk(player,door)
  if walk>WALK_LIMIT:continue
  choices.append({"bay":bay,"door":door,"walk":walk})
 choices.sort_custom(func(a,b):return a.walk<b.walk)
 for choice in choices:
  var bay=choice.bay
  if not _room(g,c,bay):continue
  choice.door=bay.door
  return choice
 return {}

func book(g,c,choice):
 var brain=g.traffic_brain
 var bay=choice.bay
 if c.has("bay"):
  if choice.has("door"):c.bay.door=choice.door
  return
 # If a scheduled layby was passed under passenger priority, record the
 # skipped leg rather than treating it as a visit or circling back.
 if c.has("duty"):
  var j=c.duty
  if not is_finite(j.last) or j.path!=c.path:
   if brain.jobs.services.has(c.path):brain.jobs._assign(c,brain.jobs.services[c.path])
 c.pickup="pulling"
 c.backed=false
 c.give_way=null
 c.bay=bay
 c.next_scan=0.
 brain.jobs.bays.append(bay)

func reserve(g,c,drop=false):
 var player=Vector3.ZERO
 if not drop:
  if "pos" in g:player=g.pos
  else:
   var p=g.traffic_brain.player_hull.p
   player=Vector3(p.x,0.,p.y)
 var choice=offer(g,c,player,drop)
 if choice.is_empty():return false
 book(g,c,choice)
 return true

func speed(g,c,goal,held):
 var brain=g.traffic_brain
 var length=c.path.get_baked_length()
 var distance=wrapf(c.bay.d-c.d,-length*.5,length*.5)
 if c.has("duty"):c.duty.last=c.d
 if c.pickup=="pulling":
  if distance>.055 or absf(c.vel)>.09:
   return minf(goal,minf(maxf(0.,distance)*2.,sqrt(maxf(0.,distance)*4.)))
  c.pickup="parked"
 if c.pickup=="parked":
  if held or not brain.jobs._can_rejoin(g,c):return 0.
  c.pickup="leaving"
  c.next_scan=0.
 if distance< -c.bay.span-1.:
  brain.jobs._release(c)
  c.erase("pickup")
  # Crossing a scheduled stop with a passenger does not complete the job.
  if c.has("duty"):
   var missed=wrapf(c.d-c.duty.bay.d,-length*.5,length*.5)
   if missed>=-c.duty.bay.span and missed<120.:brain.jobs._assign(c,c.duty.stops)
 return goal

# Only offer real, reachable pull-outs on the current service. Recheck
# the space before braking because another car may have taken it.
func destinations(g,c):
 var length=c.path.get_baked_length()
 var span=16. if c.kind=="lorry" else (10.5 if c.kind=="auto" else 13.)
 var result=[]
 var gap=span*2.+6.
 var limit=length-18. if c.loop else length-c.d-span
 var seen={}
 while gap<limit and result.size()<3:
  var d=fposmod(c.d+gap,length)
  var bay={"d":d,"span":span,"offset":1.96+Geo.ENVELOPE[c.model].x,"drop":true,"gap":gap}
  if _room(g,c,bay):
   var p=bay.pos
   var title=preload("res://places.gd").nearest(g,Geo.flat(p))
   if title=="Kadavu":
    if absf(p.z+11.)<10.:title="East bank" if p.x>29. else ("Bridge road" if p.x>0. else "West road")
    else:title="School road" if p.z<0. else ("Paddy road" if p.z<22. else "South lane")
   if not seen.has(title):
    seen[title]=true
    bay.title=title
    result.append(bay)
    gap+=28.
  gap+=3.5 if gap<410. else 24.
 return result
