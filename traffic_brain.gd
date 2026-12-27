extends RefCounted
# The planner chooses a speed and occasionally a clear passing arc. Movement
# is separately gated using the current footprint of every machine, including
# those that have already advanced in this physics tick.
const Passing=preload("res://passing_lane.gd")
const Geometry=preload("res://separation.gd")
const Contact=preload("res://wheel_contact.gd")
const Circuit=preload("res://village_circuits.gd")
const UP=Vector3.UP
const WALKER_RADIUS=.229
const SCAN_GAP=.048
const WALKER_CLEARANCE=WALKER_RADIUS+SCAN_GAP+.025
var jobs=preload("res://driver_jobs.gd").new()
var kerb=preload("res://kerbside.gd").new()
var hull_cache={}
var player_hull=Hull.new()
var foot_hulls=[]
var saved_scan=-1.
var reuse_in_test=false
var actor_at_scan=Vector3.INF
var rider_at_scan=false
# Ignore a parked two-wheeler for *crossing priority*. It remains in
# every actual footprint, braking and door-clearance query.
static func off_lane(g,o):
 return o.controlled and o.role in ["bullet","scooter","bicycle"] and o.speed<.05 and g.road_distance(o.p.x,o.p.y)>3.02

var scan_slot=0
var rescue=preload("res://obstruction.gd").new()
var junctions:Array[Vector2]=[]
var service12=preload("res://route12.gd").new()
var coach={}
var stops=[]
var space={}
var by_body={}
var queues={}
var next_roster=0.
var started=false
var decisions={"passes":0,"reversals":0,"holds":0,"stops":0}

class Hull:
 var p:Vector2
 var x:Vector2
 var h:Vector2
 var offset=0.
 var side=0.
 var r=0.
 var body
 var speed=0.
 var person=false
 var controlled=false
 var role=""
 func set_pose(t:Transform3D):
  p=Vector2(t.origin.x,t.origin.z)
  x=Vector2(t.basis.x.x,t.basis.x.z).normalized()
  p+=Vector2(-x.y,x.x)*offset+x*side

static func flat(q:Vector3)->Vector2:
 return Vector2(q.x,q.z)

func setup(g):
 junctions.append(Vector2(g.road(-11.),-11.))
 var route=service12.build(g)
 stops=service12.stops
 coach={"body":g.bus,"path":route,"d":stops[g.stop_idx],"model":"bus","lane":2,
  "vel":0.,"loop":true,"coach":true}
 reset(coach)

func reset(c):
 c.brake_until=0.
 Passing.profile(c)
 jobs.reset(c)
 c.first_scan=true
 c.plan={}
 c.pause=0.
 c.retry=0.
 c.hazard=0.
 c.headway=1.e3
 c.rollback=0.
 c.near=[]
 c.next_scan=0.
 c.resolve_for=null
 c.backed=false
 c.sees=null
 c.give_way=null
 c.readout="clear"
 c.reason=""
 c.recorded=-1.

func add(body,h:Vector2,v=0.,delta=0.,person=false,controlled=false,role=""):
 if person and body.has_meta(&"road_patient_seated"):return null
 if not body.visible:return null
 var obj:Hull=hull_cache.get(body)
 if not obj:
  obj=Hull.new()
  hull_cache[body]=obj
 obj.side=0.
 obj.body=body
 obj.h=h
 obj.r=h.length()
 obj.offset=delta
 obj.speed=v
 obj.person=person
 obj.role=role
 obj.controlled=controlled
 obj.set_pose(body.global_transform)
 by_body[body]=obj
 index_hull(obj)
 return obj

func index_hull(obj:Hull):
 var cell=Vector2i(floori(obj.p.x/32.),floori(obj.p.y/32.))
 if not space.has(cell):space[cell]=[]
 space[cell].append(obj)

# Night goods, an on-call taxi and the scheduled coach continue. Other
# drivers finish their current leg out of view. No silent parked colliders.
static func working(c,minute):
 var seed0=posmod(hash(c.driver),101)
 if c.driver=="Sasi" or (c.lane>=4 and c.kind=="lorry" and c.lane%3==1):return true
 var open=260.+seed0*1.31 if c.kind=="lorry" else 307.+seed0*1.52
 var close=1170.+seed0*1.6 if c.kind=="lorry" else 1160.+seed0*2.22
 return minute>=open and minute<close

func service(c,active):
 c.body.visible=active
 c.collider.collision_layer=4 if active else 0
 c.collider.global_transform=c.body.global_transform
 c.vel=0.
 c.hold=0.
 c.stopped=not active
 c.brake_lit=false
 reset(c)

func depart(g,c,eye):
 var length=c.path.get_baked_length()
 var ext=Contact.ENVELOPE[c.model]
 var h=Vector2(ext.x,(ext.y+ext.z)*.5)
 var offset=(ext.z-ext.y)*.5
 for i in 36:
  var d=fposmod(c.d+i*length/36.,length)
  var candidate=pose(c,d)
  var p=flat(candidate.origin)
  if eye.distance_squared_to(p)<50.*50.:continue
  var u=axis(candidate)
  var center=p+Vector2(-u.y,u.x)*offset
  if Geometry.obstacle(g,c.body,center,u,h,center,u,3.5)!="":continue
  var clear=true
  for w in g.walker:
   if w.m.root.visible and flat(w.m.root.position).distance_squared_to(center)<36.:clear=false;break
  if not clear:continue
  for j in junctions:
   if j.distance_squared_to(center)<225.:clear=false;break
  if not clear:continue
  c.d=d
  c.body.transform=candidate
  service(c,true)
  return

func roster(g,player,dt):
 if not jobs.initialized:
  for c in g.traffic:
   if not c.has("plan"):reset(c)
  jobs.setup(g)
 next_roster-=dt
 if next_roster>0.:return
 next_roster=.38
 var eye=flat(player)
 for c in g.traffic:
  if c.get("clearing",false):continue
  if c.has("stand_fare") or c.get("borrowed",false) or c==g.hailed or c==g.ride or c.called:continue
  if not g.board.is_empty() and g.board.art==c.art:continue
  var due=working(c,g.mins)
  c.finishing=not due
  var distance=eye.distance_to(flat(c.body.position))
  if not started and not g.test and c.body.visible and distance<5.:
   # Loaded positions can fall inside a vehicle's initial footprint.
   var p=c.body.to_local(player)
   var ext=Contact.ENVELOPE[c.model]
   if absf(p.x)<ext.x+.52 and p.z>=-ext.y-.52 and p.z<=ext.z+.52:service(c,false)
  if due:
   if not c.body.visible:depart(g,c,eye)
  elif c.body.visible and "journal" in g and g.journal.target.get("node")==c.body:
   # The followed driver visibly finishes this run and parks. The night
   # roster can retire them once the observer has released the journal.
   continue
  elif c.body.visible and (not started or distance>64. or (distance>19. and g.cam.is_position_behind(c.body.position))):
   service(c,false)
 started=true

# Streamed walkers have short-lived roots. Pool their footprints by count
# rather than retaining every resident in hull_cache after they leave.
func _observe_walkers(g):
 var presence=g.get("presence")
 if not presence:return
 var positions=presence.pedestrians(g)
 var used=0
 for i in positions.size():
  var body=presence.people[i]
  if not is_instance_valid(body) or by_body.has(body) or body.has_meta(&"road_patient_seated"):continue
  if used==foot_hulls.size():
   var fresh=Hull.new()
   fresh.person=true
   fresh.role="Pedestrian"
   fresh.x=Vector2.RIGHT
   fresh.h=Vector2.ONE*WALKER_RADIUS
   fresh.r=fresh.h.length()
   foot_hulls.append(fresh)
  var obj:Hull=foot_hulls[used]
  used+=1
  obj.body=body
  obj.p=flat(positions[i])
  by_body[body]=obj
  index_hull(obj)
 # A commuter may retain its near array between planning scans. Invalidate
 # retired positions there immediately, including after boarding a bus.
 for i in range(used,foot_hulls.size()):
  foot_hulls[i].body=null
  foot_hulls[i].p=Vector2.INF

func observe(g,player,rider,solo=false):
 space.clear()
 by_body.clear()
 var e=Contact.ENVELOPE["bus"]
 add(g.bus,Vector2(e.x,maxf(e.z,e.y)),g.bus_speed,0.,false,g.bus.has_meta("borrowed"),"bus")
 Geometry.add_doors(g.bus,g.bus_art,by_body.get(g.bus))
 if solo:return
 if g.get("incidents") and g.incidents.station.jeep:
  var station=g.incidents.station
  add(station.jeep,Vector2(.91,1.83),station.speed,0.,false,true,"police")
 rescue.observe(self)
 for c in g.traffic:
  if not c.body.visible:continue
  var ext=Contact.ENVELOPE[c.model]
  var current=add(c.body,Vector2(ext.x,(ext.y+ext.z)*.5),c.vel,(ext.z-ext.y)*.5,false,c.get("borrowed",false),c.model)
  Geometry.add_doors(c.body,c.art,current)
 var jeep=add(g.jeep,Vector2(.91,1.83),g.jeep.linear_velocity.length(),0.,false,true,"jeep")
 Geometry.add_doors(g.jeep,g.jeep_art,jeep)
 add(g.bicycle,Vector2(.37,.99),absf(g.speed) if g.get("mode")=="bike" else 0.,0.,false,true,"bicycle")
 for m in g.riding.machines:
  var mounted=m.get("state","park")=="ride"
  add(m.art,Vector2(.40,m.spec.reach+.03),absf(m.speed) if mounted else 0.,0.,false,true,m.kind)
  if mounted:rider=true
 for w in g.walker:add(w.m.root,Vector2.ONE*WALKER_RADIUS,0.,0.,true,false,w.who)
 # The old cast includes people outside the regular walker list. The
 # vehicle holds its own boarding animation, so do not see a seated or
 # boarding passenger as an obstruction inside the vehicle.
 var passengers=g.get("passengers")
 if passengers:
  var balan=passengers.riders[0]
  if balan.has("walk_to_school") or balan.state=="wait":
   add(balan.m.root,Vector2.ONE*WALKER_RADIUS,0.,0.,true,false,balan.who)
  for r in passengers.calls:
   if r.state in ["wait","walk","errand","done"]:
    add(r.m.root,Vector2.ONE*WALKER_RADIUS,0.,0.,true,false,r.who)
 var stand=g.get("auto_stand")
 if stand:
  for r in stand.arrivals:
   if r.state in ["wait","approach","quote","pay","away"]:
    add(r.m.root,Vector2.ONE*WALKER_RADIUS,0.,0.,true,false,r.who)
 var market=g.get("market_beat")
 if market and market.working:
  add(market.people.officer.root,Vector2.ONE*WALKER_RADIUS,0.,0.,true,false,"Constable")
  add(market.people.porter.root,Vector2.ONE*WALKER_RADIUS,0.,0.,true,false,"Porter")
 _observe_walkers(g)
 add(g.yard_dog,Vector2(.24,.51),0.,0.,true,false,"dog")
 for h in g.fowl:
  if h.body.visible:add(h.body,Vector2(.21,.21),0.,0.,true,false,"hen")
 if not rider:
  var obj=player_hull
  obj.body=g.actor
  obj.p=flat(player)
  obj.h=Vector2(.33,.33)
  obj.x=Vector2.RIGHT
  obj.r=.48
  obj.person=true
  obj.role="player"
  index_hull(obj)

func neighbours_point(p:Vector2,dist:float)->Array:
 var probe=Hull.new()
 probe.p=p
 return neighbours(probe,dist)

func neighbours(obj:Hull,dist:float)->Array:
 var found=[]
 for i in range(floori((obj.p.x-dist)/32.),floori((obj.p.x+dist)/32.)+1):
  for j in range(floori((obj.p.y-dist)/32.),floori((obj.p.y+dist)/32.)+1):
   var key=Vector2i(i,j)
   if not space.has(key):continue
   for other:Hull in space[key]:
    if other!=obj and obj.p.distance_squared_to(other.p)<dist*dist:found.append(other)
 return found

static func point(c,d:float)->Vector3:
 var path:Curve3D=c.path
 var l=path.get_baked_length()
 return path.sample_baked(fposmod(d,l) if c.loop else clampf(d,0.,l))

static func shift(c,d:float)->float:
 if c.plan.is_empty():return 0.
 var s=c.plan
 var u=d-s.from
 var l=c.path.get_baked_length()
 if u< -l*.5:u+=l
 elif u>l*.5:u-=l
 return s.shift*smoothstep(0.,s.taper,u)*(1.-smoothstep(s.exit,s.end,u))

static func sample(c,d:float)->Vector3:
 if c.has("bay"):return preload("res://driver_jobs.gd")._sample(c.path,c.bay,d)
 var p=point(c,d)
 var offset=shift(c,d)
 if absf(offset)>.001:
  var axis=point(c,d+.45)-point(c,d-.45)
  p+=UP.cross(axis).normalized()*offset
 return p

static func pose(c,d:float)->Transform3D:
 # The bus terminal path is the track of its rear axle (aft of
 # the collision origin). Put the cab and mirrors ahead on the tangent.
 var wheel=c.get("axle",0.)
 var distance=.72 if wheel>0. else .58
 var p:Vector3
 var delta:Vector3
 if wheel==0. and not c.has("bay") and c.plan.is_empty():
  # Straight route queries dominate long-range scans. Reuse path and length
  # for all three tangent samples when no lane offset or bay is in play.
  var path:Curve3D=c.path
  var l=path.get_baked_length()
  if c.loop:
   p=path.sample_baked(fposmod(d,l))
   delta=path.sample_baked(fposmod(d+distance,l))-path.sample_baked(fposmod(d-distance,l))
  else:
   p=path.sample_baked(clampf(d,0.,l))
   delta=path.sample_baked(clampf(d+distance,0.,l))-path.sample_baked(clampf(d-distance,0.,l))
 else:
  p=sample(c,d)
  delta=sample(c,d+distance)-sample(c,d-distance)
 if wheel>0.:
  var ground=sample(c,d-wheel)
  var tangent=sample(c,d-wheel+distance)-sample(c,d-wheel-distance)
  var outward=clampf((absf(p.z)-43.)*.25,0.,1.)
  var path0=ground+tangent.normalized()*wheel
  p=p.lerp(path0,outward)
  delta=delta.lerp(tangent,outward)
 var dir=Vector2(delta.x,delta.z)
 var yaw=atan2(dir.x,dir.y)+(PI if c.get("coach",false) else 0.)
 var pitch=atan2(delta.y,dir.length())*(1. if c.get("coach",false) else -1.)
 return Transform3D(Basis(UP,yaw)*Basis(Vector3.RIGHT,pitch),p)

static func axis(t:Transform3D)->Vector2:
 return Vector2(t.basis.x.x,t.basis.x.z).normalized()

static func centre(t:Transform3D,x:Vector2,h:Hull)->Vector2:
 return flat(t.origin)+Vector2(-x.y,x.x)*h.offset+x*h.side

func conflict(me:Hull,t:Transform3D,others:Array,gap:float,retreat=false):
 var x=axis(t)
 var p=centre(t,x,me)
 for other:Hull in others:
  var reach=me.r+other.r+gap
  if p.distance_squared_to(other.p)>reach*reach:continue
  var depth=Geometry.depth(p,x,me.h,other.p,x if other.person else other.x,other.h)
  if depth<=-gap:continue
  if retreat and depth<=Geometry.depth(me.p,me.x,me.h,other.p,other.x,other.h)-.000001:continue
  return other
 return null

# FIFO crossing requests. A queue is not a licence to occupy the box.
# A driver entering the crossing retains priority until their tail clears.
func yield_distance(g,c,me:Hull,dir:Vector2,distance:float):
 var p=me.p
 var scope=32.
 var nearest=-1
 for i in junctions.size():
  var d=p.distance_squared_to(junctions[i])
  if d<scope*scope:
   scope=sqrt(d)
   nearest=i
 if nearest<0:return INF
 var center=junctions[nearest]
 var delta=center-p
 var nose=delta.dot(dir)-me.h.y
 if absf(delta.cross(dir))>6.5:return INF
 if nose<5.25:
  # A bus stopped just before the junction can have its nose beyond
  # the ordinary stop line while still outside the crossing. Wait for
  # traffic already traversing the box instead of pinching it in.
  if c.get("coach",false) and nose>3.55 and me.speed<.45:
   for other:Hull in c.near:
    if other.person or absf(me.x.dot(other.x))>.38 or off_lane(g,other):continue
    var rel=other.p-center
    if absf(rel.dot(dir))<3.1 and absf(rel.cross(dir))<other.h.y+3.8:return 0.
  return INF
 var side=absf(dir.x)>absf(dir.y)
 var stop=nose-6.91
 var refused=distance<nose+4.15+me.h.y*2.
 if not queues.has(nearest):queues[nearest]={}
 var q=queues[nearest]
 for ref in q.keys():
  if g.cars_clock-q[ref].seen>.44:q.erase(ref)
 if not q.has(c.body):q[c.body]={"since":g.cars_clock,"side":side}
 var req=q[c.body]
 req.seen=g.cars_clock
 req.clear=not refused
 # Dynamic junction occupancy includes the borrowed car even when its route
 # is suspended. A vacant exit is required before releasing another vehicle.
 for other:Hull in c.near:
  if other.person or off_lane(g,other):continue
  var other_side=absf(other.x.y)>absf(other.x.x)
  if other_side==side:continue
  var k=(other.p-center).abs()
  # Once the back bumper has cleared the crossing, a stalled bus on
  # the exit must not reserve the junction merely because it is long.
  var away=Vector2(-other.x.y,other.x.x)*(-1. if other.body==g.bus or other.role=="cart" else 1.)
  if (other.p-center).dot(away)>other.h.y+3.3:continue
  if k.x<4.05+(other.h.y if other_side else other.h.x) and k.y<4.05+(other.h.x if other_side else other.h.y):
   return maxf(0.,stop)
 if refused:return maxf(0.,stop)
 for body in q:
  if body==c.body:break
  if q[body].side!=side and q[body].clear:return maxf(0.,stop)
 return INF

func scan(g,c,me:Hull,dir:Vector2,range0:float):
 c.next_scan=.115
 c.hazard=0.
 c.headway=INF
 c.reason=""
 var first_hit=null
 var step=.72
 var d=.24
 var curve_speed=50.
 var follow=false
 var local_limit=minf(range0,maxf(8.,c.vel*c.vel/5.1))
 var prior_dir=dir
 c.resolve_for=null
 c.sees=null
 while d<range0:
  if d>local_limit and c.near.is_empty():break
  var next=pose(c,c.d+d)
  if d<=local_limit:
   var next_dir=flat(next.basis.z).normalized()*(-1 if c.get("coach",false) else 1)
   var bend=absf(dir.angle_to(next_dir))/maxf(.5,d)
   if bend>.019:curve_speed=minf(curve_speed,sqrt(2.22/bend+maxf(0.,d-4.)*3.))
   if d>.5:
    var sharp=absf(prior_dir.angle_to(next_dir))/step
    if sharp>.023:curve_speed=minf(curve_speed,sqrt(2.44/sharp+maxf(0.,d-3.)*4.))
   prior_dir=next_dir
  if not first_hit:
   first_hit=conflict(me,next,c.near,SCAN_GAP)
   if first_hit and first_hit.person:
    # A pedestrian beside the tail is behind us. Allow separation, never
    # movement towards that person. The final swept hull still owns safety.
    var rel=first_hit.p-me.p
    if rel.dot(dir)<-me.h.y+.48 and rel.dot(dir)<0. and not conflict(me,next,c.near,SCAN_GAP,true):
     first_hit=null
   if first_hit:
    c.headway=d
    c.reason=first_hit.role
    c.sees=first_hit.body
    if c.reason=="dog" and d<10.:
     # The dog responds to NPC drivers as well as the human driver.
     g.nervous=maxf(g.nervous,1.5)
     var x=g.road(g.yard_dog.position.z)
     var sign0=-1. if g.yard_dog.position.x<x else 1.
     g.dog_target=Vector3(x+sign0*4.1,0.,g.yard_dog.position.z)
     g.dog_timer=2.8
    if first_hit.controlled or first_hit.role=="player":c.resolve_for=first_hit.body
    if first_hit.person and d<2.05:g.stopped_for_people+=1
    # The cart's nose points down local -Z. Match a cart travelling
    # ahead, never one coming towards us across a bend.
    var along=Passing.forward(first_hit).dot(dir)
    if first_hit.role!="bus" and along>.85 and first_hit.speed>1.:
     c.hazard=first_hit.speed
     follow=true
  if first_hit and d>local_limit:break
  d+=step
 var stop=yield_distance(g,c,me,dir,c.headway)
 if stop<c.headway:
  c.headway=stop
  c.reason="junction"
  c.hazard=0.
  follow=false
 var buffer=1.66 if c.get("coach",false) else 1.22
 if follow:buffer+=maxf(0.,c.vel)*lerpf(.87,.57,c.get("urgency",.76))
 if first_hit and first_hit.controlled:buffer=3.2
 if follow and c.reason in Passing.SLOW and c.model!="bike" and not c.get("coach",false):
  # Keep enough space to pull out after waiting for oncoming traffic.
  # The speed controller adds another 0.58 seconds of following distance.
  buffer=maxf(buffer,4.45)
 if first_hit and first_hit.person:buffer=2.07
 c.reserve=buffer
 c.curve=curve_speed
 if c.reason=="junction":c.reserve=.41

func limit(g,c,target:float,dt:float)->float:
 # Keep moving after the initial stop so an injured driver's cautious
 # return to service does not barricade a shared lane for several days.
 if c.has("recovery_pace"):target*=c.recovery_pace
 if c.get("accident_until",0.)>0.:
  if g.game_time<c.accident_until:return 0.
  # An injured commuter can resume only after recovering. Limp on a
  # punctured wheel until the transient vehicle is serviced off screen.
  if c.has("art") and c.art.has_meta(&"flat_tyre"):target=minf(target,3.4)
  else:c.accident_until=0.
 if c.get("clearing",false):return 0.
 if not c.has("plan"):reset(c)
 if c.recorded>=0. and absf(c.recorded-c.d)>.05:reset(c)
 var me=by_body.get(c.body)
 if not me:return 0.
 if not c.has("urgency"):Passing.profile(c)
 target=Passing.pace(c,target,dt)
 var range0=clampf(c.vel*c.vel/5.3+7.5,15.,39.)
 if target<.01:
  c.next_scan=0.
  if c.vel!=0. or c.recorded!=c.d:c.near=neighbours(me,range0+10.)
  return 0.
 c.near=neighbours(me,range0+10.)
 var dir=Vector2(-me.x.y,me.x.x)*(-1 if c.get("coach",false) else 1)
 if c.plan.has("moving"):Passing.hold_merge(self,c,me,dir)
 c.next_scan-=dt
 c.retry=maxf(0.,c.retry-dt)
 if c.next_scan<=0.:
  scan(g,c,me,dir,range0)
  if Passing.consider(g,self,c,me,dir,target):scan(g,c,me,dir,range0)
  # Stagger the fleet after spawn. Every driver still scans on their
  # first tick and passes the swept collision test every physics frame.
  if c.first_scan:
   c.first_scan=false
   var slots=maxi(1,ceili(.115/maxf(dt,.01)))
   c.next_scan=minf(.115,dt*(1+scan_slot%slots))
   scan_slot+=1
 var wanted=minf(target,c.curve)
 # The arc was checked separately from the road bend. Keep braking for
 # actual conflicts, but don't slow to walking pace for the lateral taper.
 if c.plan.has("moving"):wanted=c.plan.speed
 if c.headway<INF:
  var available=c.headway-c.reserve
  wanted=minf(wanted,maxf(0.,minf(1.72*available,sqrt(maxf(0.,c.hazard*c.hazard+5.65*available)))))
 # Choose a line before a parked vehicle forces us to stop bumper to
 # bumper. A bicycle has its own roadside assistance routine.
 if c.resolve_for and c.retry<=0. and c.plan.is_empty() and not c.has("bay") and c.rollback<=0. and c.reason!="junction" and c.headway<14.:
  var parked=by_body.get(c.resolve_for)
  if parked and parked.controlled and parked.role!="bicycle" and parked.speed<.15:
   c.retry=.67
   if try_pass(g,c,me):
    scan(g,c,me,dir,range0)
    wanted=minf(target,minf(3.9,c.curve))
    if c.headway<INF:wanted=minf(wanted,maxf(0.,c.headway-c.reserve))
 # A walker on the shoulder can be inside the overhang swept by a
 # turning vehicle while still standing well beyond its tyre track.
 # If there is a clear corridor, make a small, slow correction before
 # the front reaches them. For a pedestrian in the lane always stop.
 if c.sees and c.reason!="junction" and c.headway<12. and c.retry<=0. and c.plan.is_empty() and not c.has("bay") and c.rollback<=0.:
  var walker=by_body.get(c.sees)
  if walker and walker.person and walker.role not in ["dog","hen"]:
   var hit_pose=pose(c,c.d+c.headway)
   var across=axis(hit_pose)
   var side=(walker.p-centre(hit_pose,across,me)).dot(across)
   if absf(side)>me.h.x*.72:
    c.retry=.6
    var sign0=signf(side)*(1. if c.get("coach",false) else -1.)
    if try_pass(g,c,me,sign0):
     scan(g,c,me,dir,range0)
     if c.headway==INF:wanted=minf(target,2.3)
 # A short retreat may end behind another vehicle. Count that wait as
 # stopped time too, so a mutual hold can be renegotiated once room opens.
 if c.give_way:
  var lead=by_body.get(c.give_way)
  # The free distance behind is a ceiling. Stop backing up as soon
  # as the other driver is moving through the gap.
  if not lead or lead.speed>.45:c.rollback=0.
  if c.rollback<=0.:
   if lead and me.p.distance_to(lead.p)<19. and c.sees==c.give_way:
    wanted=0.
   # Having backed into a lay-by, wait for another gap in the main lane.
   # A driver already partway across must still be allowed to clear it.
   elif c.has("bay") and flat(point(c,c.d)).distance_to(me.p)>me.h.x+1.9 and not jobs._can_rejoin(g,c):
    wanted=0.
   else:c.give_way=null
 if absf(c.vel)<.15 and wanted<.16:
  c.pause+=dt
  if c.sees==g.bicycle and c.pause>.95 and not c.has("turns") and rescue.request(g,self,c):return 0.
  if not c.has("pickup") and c.pause>2. and c.sees and c.retry<=0. and not c.resolve_for and c.reason!="junction":
   negotiate(g,c,me)
  if not c.has("bay") and c.resolve_for!=null and c.pause>1.65 and c.retry<=0. and c.reason!="junction":
   c.retry=1.1
   resolve(g,c,me)
 else:
  if c.vel>.5:
   c.hesitation=0.
   c.pause=0.
   if not c.resolve_for:c.backed=false
 if not c.has("bay") and c.backed and c.resolve_for!=null and c.plan.is_empty() and c.rollback<=0.:
  if c.retry<=0.:
   c.retry=1.2
   try_pass(g,c,me)
  if c.plan.is_empty():return 0.
 if c.rollback>0.:
  if c.vel>.03:return 0.
  c.readout="reverse"
  return -minf(1.39,c.rollback*3.+.13)
 if not c.plan.is_empty():
  c.readout="passing"
  wanted=minf(wanted,c.plan.get("speed",3.9))
 else:
  if c.urgency<.43 and not c.get("coach",false) and c.pause>1. and c.vel<.07 and wanted>.3:
   # A hesitant launch cannot suppress the next headway scan. Delay once
   # per queue, then re-arm only after actually driving away.
   if c.hesitation==0.:c.hesitation=.63-c.urgency
   if c.hesitation>0.:
    c.hesitation-=dt
    if c.hesitation<=0.:c.hesitation=-1.
    wanted=0.
  c.readout="yield" if wanted<.15 else "cruise"
 return wanted

func advance(g,c,travel:float)->float:
 if c.get("walker_brake",false):
  # limit() requests zero. Let normal service braking consume the remaining
  # speed as the pedestrian moves away, still sweeping every other obstacle.
  if absf(c.vel)<.02 or g.game_time>=c.accident_until:c.erase("walker_brake")
 if not c.has("walker_brake") and c.get("accident_until",0.)>0. and g.game_time<c.accident_until:
  c.vel=0.
  return 0.
 if c.get("clearing",false):return 0.
 var me=by_body.get(c.body)
 if not me:return 0.
 if travel==0. and c.recorded==c.d:return 0.
 var length=c.path.get_baked_length()
 var steps=maxi(1,ceili(absf(travel)/.16))
 var dd=travel/steps
 var moved=0.
 var old=me.p
 for i in steps:
  var d=c.d+dd
  d=fposmod(d,length) if c.loop else clampf(d,0.,length)
  var next=pose(c,d)
  if not c.plan.is_empty() or c.has("bay"):
   next.origin.y=g.surface_height(next.origin.x,next.origin.z)+(.034 if c.get("coach",false) else .49)
  var hit=conflict(me,next,c.near,.023,true)
  if hit:
   decisions.stops+=1
   var yielding_hit=false
   if absf(c.vel)>1. and g.get("incidents"):
    yielding_hit=g.incidents.traffic_contact(g,c,me,hit,dd)==true
   if not yielding_hit:c.vel=0.
   c.next_scan=0.
   c.reason=hit.role
   if dd<0.:c.rollback=0.
   break
  c.d=d
  c.body.transform=next
  me.set_pose(next)
  moved+=dd
  if dd<0.:
   c.rollback=maxf(0.,c.rollback+dd)
   c.next_scan=0.
 if not c.plan.is_empty():
  var progress=c.d-c.plan.from
  if progress< -length*.5:progress+=length
  if progress>c.plan.end:
   c.plan={}
   c.next_scan=0.
 c.recorded=c.d
 if c.headway<INF:c.headway-=moved
 if c.lane<4 and not c.get("coach",false):
  var center=junctions[0]
  if old.distance_squared_to(center)<25.:
   var i=(0 if me.p.x>old.x else 1) if c.lane<2 else (2 if me.p.y>old.y else 3)
   var axis0=Vector2.RIGHT if i<2 else Vector2.DOWN
   if (old-center).dot(axis0)*(me.p-center).dot(axis0)<0.:
    g.crossings+=1
    g.passed[i]+=1
 return moved

func driver_for(g,body):
 if body==g.bus:return coach
 for c in g.traffic:
  if c.body==body:return c
 return null

func committed(_c):
 return false

# Resolve two drivers facing one another without asking either to jump
# lanes or reverse through a follower. A long bus takes precedence over a
# more manoeuvrable vehicle. If the preferred driver has no retreat, the
# other one offers to move back as soon as the rear corridor is clear.
func negotiate(g,c,me):
 if c.has("pickup") or committed(c):return
 var other=driver_for(g,c.sees)
 if not other or other.get("sees")!=c.body or other.get("pause",0.)<1.4 or other.get("give_way"):return
 if other.get("borrowed",false) or c.rollback>0. or not c.plan.is_empty():return
 var counterpart=by_body.get(other.body)
 if not counterpart:return
 var second=me.r>counterpart.r or (me.r==counterpart.r and c.body.get_instance_id()>other.body.get_instance_id())
 var yielding_turn=committed(other)
 if second and not yielding_turn and c.pause<3.3:return
 var available=0.
 # In a standing queue even a small adjustment can clear a turning
 # handlebar. Only reverse into space that is still free behind us.
 var stride=.12 if yielding_turn else .43
 for i in (15 if yielding_turn else 21):
  var retreat=pose(c,c.d-(i+1)*stride)
  if conflict(me,retreat,c.near,.08,true):break
  available+=stride
 if available<(.12 if yielding_turn else 1.2):
  c.retry=1.3
  return
 c.give_way=other.body
 c.rollback=available
 c.pause=0.
 c.retry=1.4
 decisions.reversals+=1

func resolve(g,c,me):
 if c.has("bay") or not c.plan.is_empty() or c.rollback>0.:return
 # Aim for the free shoulder first. A pass using the other lane needs a
 # longer sight line, and is abandoned when there isn't room to rejoin.
 if try_pass(g,c,me):return
 if c.backed or c.headway>5. or c.headway==INF or c.pause<3.:return
 for i in 14:
  var q=pose(c,c.d-(i+1)*.48)
  if conflict(me,q,c.near,.12):break
  c.rollback+=.48
 if c.rollback>.9:
  c.pause=0.
  c.backed=true
  decisions.reversals+=1
 else:
  decisions.holds+=1
  c.rollback=0.

func try_pass(g,c,me,verge=0.):
 if c.has("bay"):return false
 if c.headway==INF or c.get("coach",false) and c.headway<4. and not verge:return false
 if not g.walls.has_meta("district_grid"):
  var probe=Contact.new()
  probe.g=g
  probe._map()
 var grid=g.walls.get_meta("district_grid")
 var width=me.h.x
 var run=6.8+me.h.y*1.2
 # A stopped queue has less lead-in than a moving approach. The nose
 # swings out first. Keep the gentler return after the rear clears.
 var taper=run if verge else clampf(c.headway+me.h.y,3.+me.h.y,run)
 var length=maxf(taper,c.headway)+me.h.y*2.+6.
 var neighbours0=neighbours(me,length+run+38.)
 # A vehicle already moving away ahead is not a fixed barrier at its
 # current position for the entire duration of the manoeuvre. Keep it
 # in the live headway scan and the per-frame swept clearance checks.
 var forward=Vector2(-me.x.y,me.x.x)*(-1. if c.get("coach",false) else 1.)
 var fixed=[]
 for o:Hull in neighbours0:
  var heading=Vector2(-o.x.y,o.x.x)*(-1. if o.role in ["bus","cart"] else 1.)
  if not o.person and not o.controlled and o.speed>1. and heading.dot(forward)>.82 and (o.p-me.p).dot(forward)>me.h.y+o.h.y+.4:continue
  fixed.append(o)
 # On a bridge a stationary person may be between the kerb and the
 # lane centre. Leave room for their arms and try the smallest safe shift.
 var walking=c.reason=="player"
 var blocker=by_body.get(c.resolve_for)
 var bridge_allowed=walking or verge!=0. or (blocker!=null and blocker.controlled and absf(blocker.speed)<.15)
 var choices=[.35*verge,.59*verge,.82*verge,1.15*verge,1.55*verge] if verge else [.55,-.55,1.35,-1.45,-2.4,-3.21,-3.88]
 for sign0 in choices:
  var clear=true
  c.plan={"from":c.d,"taper":taper,"shift":sign0,"exit":length,"end":length+run}
  var stride=.29 if taper<run else .51
  for i in ceili((length+run)/stride)+1:
   var d=i*stride
   var q=pose(c,c.d+d)
   var p=q.origin
   if g.road_distance(p.x,p.z)+width>3.95 or conflict(me,q,fixed,.12):
    clear=false
    break
   var u=axis(q)
   var center0=centre(q,u,me)
   # Check the projected corners, including overhang and mirrors, even
   # when the centre is still on the approach. The rail's inner face is
   # 3.60 m from the middle of the deck. Never overtake moving traffic here.
   if absf(center0.x-g.CHANNEL_X)<g.DECK_HALF+me.r:
    var lateral=absf(center0.y-g.closest_span(center0.y))
    if lateral<3.85+me.r:
     var reach=absf(u.y)*me.h.x+absf(u.x)*me.h.y
     if not bridge_allowed or lateral+reach>3.43:
      clear=false
      break
   if walking and Geometry.overlaps(center0,u,me.h,player_hull.p,u,player_hull.h,.30):
    clear=false
    break
   var cell=Vector2i(floori(center0.x/8.),floori(center0.y/8.))
   for obstacle in grid.get(cell,[]):
    if obstacle[3] and obstacle[3].disabled:continue
    if Geometry.overlaps(center0,u,me.h,obstacle[0],Vector2.RIGHT,obstacle[1],.085):
     clear=false
     break
   for zone in junctions:
    if flat(p).distance_squared_to(zone)<38.:
     clear=false
     break
   if not clear:break
   for other:Hull in neighbours0:
    if other.person or other.speed<.5:continue
    var f=Vector2(-other.x.y,other.x.x)*(-1. if other.role in ["bus","cart"] else 1.)
    # The swept hull above still checks following vehicles. Only
    # approaching or crossing traffic can close an empty opposing lane.
    if f.dot(forward)>.72:continue
    var rel=other.p-flat(p)
    if rel.length_squared()>pow(other.r+me.r+other.speed*minf(5.,d*.37+.8),2.):continue
    if f.dot(rel)<0. and absf(rel.cross(f))<other.h.x+width+.45:
     clear=false
     break
   if not clear:break
  if clear:
   if walking or verge:c.plan.speed=2.3
   decisions.passes+=1
   c.pause=0.
   c.next_scan=0.
   return true
 c.plan={}
 return false

func move_coach(g,dt,mixed):
 coach.axle=absf(g.bus_art.position.z+g.bus_art.get_node("Wheel0L").position.z*-1.)
 var stop=service12.next_stop(g)
 var path=coach.path
 var total=path.get_baked_length()
 if point(coach,coach.d).distance_to(g.bus.position)>2. and coach.plan.is_empty():
  coach.d=path.get_closest_offset(g.bus.position)
  reset(coach)
 var remaining=fposmod(stops[stop]-coach.d,total)
 rider_at_scan=g.mode in ["bus","ride","drive","boat","jeep","cart"]
 actor_at_scan=g.actor.position
 observe(g,actor_at_scan,rider_at_scan,not mixed)
 saved_scan=g.cars_clock if mixed and (not g.test or reuse_in_test) else -1.
 var before_cell=Vector2i(floori(g.bus.position.x/32.),floori(g.bus.position.z/32.))
 coach.vel=g.bus_speed
 var initial=g.bus.rotation.y
 var local=absf(g.bus.position.z)<70. and absf(g.bus.position.x)<70.
 var speed=5.88 if local else 12.25
 var desired=limit(g,coach,minf(speed,sqrt(remaining*(6.8 if local else 4.35))),dt)
 var force=3.6 if local or desired<coach.vel else 1.7
 coach.vel=move_toward(coach.vel,desired,dt*force)
 var travel=advance(g,coach,minf(coach.vel*dt,remaining))
 g.bus_speed=coach.vel
 if saved_scan>=0.:
  var b=by_body.get(g.bus)
  if b:
   b.speed=g.bus_speed
   if before_cell!=Vector2i(floori(b.p.x/32.),floori(b.p.y/32.)):saved_scan=-1.
 g.steer_bus(dt,travel,wrapf(g.bus.rotation.y-initial,-PI,PI))
 if remaining-travel<.035 and travel>0.:
  g.stop_idx=stop
  g.bus_wait=14. if stop in [12,17] else 7.5
  g.bus_speed=0.
  if g.mode=="bus":g.message(service12.name_of(stop)+"   ·   E to get off   ·   Continuing to "+service12.board(g),5)

# At a walking crossing the person on the verge waits for a safe gap.
# A walker already crossing clears the lane while the driver yields.
func cross_safe(p:Vector3,q:Vector3)->bool:
 var old=flat(p)
 var next=flat(q)
 for ix in range(floori((next.x-15.)/32.),floori((next.x+15.)/32.)+1):
  for iz in range(floori((next.y-15.)/32.),floori((next.y+15.)/32.)+1):
   for car:Hull in space.get(Vector2i(ix,iz),[]):
    if car.person or car.p.distance_squared_to(next)>225.:continue
    var x=car.x
    var lat=absf((next-car.p).dot(x))
    if lat>car.h.x+.96:continue
    var front=(next-car.p).cross(x)*(1. if car.role in ["bus","cart"] else -1.)
    # Use the driver's projected walker hull on both axes. At a rear corner
    # a slight sideways step may still move the walker into the vehicle.
    var gap=maxf(absf(front)-car.h.y,lat-car.h.x)
    if gap<WALKER_CLEARANCE:
     var prior=maxf(absf((old-car.p).cross(x))-car.h.y,absf((old-car.p).dot(x))-car.h.x)
     if gap<=prior+.00001:return false
    if car.speed>1. and front>0. and front<car.h.y+car.speed*1.12 and lat>car.h.x+.54 and lat<absf((old-car.p).dot(x)):return false
 return true
