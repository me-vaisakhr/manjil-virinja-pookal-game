extends RefCounted

# A commute borrows a resident only for the bus leg and its connecting
# walks. The existing household, workplace and school own the rest of the day.
const Day=preload("res://family_day.gd")
const Paths=preload("res://family_paths.gd")
const Journey=preload("res://bus_journey.gd")
const STEP=preload("res://atmosphere.gd").STEP
# Home, family slot, outward pair, return pair, queue side, stall.
# Rows 0 and 2 in coach.py have permanent riders, 1 is for the market
# and the regular service, and 3 includes the player's reserved cushion.
const SEATS=[Vector3(-.761,1.324,.506),Vector3(.761,1.324,.506)]
const RUNS=[
 [4,2,0,2,5,7,1,""],
 [15,2,4,5,2,3,1,""],
 [8,0,0,1,6,7,-1,""],
 [43,1,9,1,6,8,1,"produce"],
 [33,1,4,6,1,3,-1,"textile"]]
const MOVING=["to_stop","last_walk","detour"]
var trips=[]
var seats={}
var crossing=null
var pending={}
var last_time=-1.
var last_day=-1

func setup(g):
 var k=g.households
 for run in RUNS:
  var h=k.families[run[0]]
  var a=h.family[run[1]]
  if run[7]!="":a.work_site=run[7]
  k._prepare(g,h)
  var marker=Node3D.new()
  marker.name="Commute "+a.who
  g.add_child(marker)
  var r={"id":trips.size(),"h":h,"a":a,"who":a.who,"kind":"bus","art":g.bus_art,
   "line":run,"marker":marker,"state":"home","at":a.trip.points.front(),"time":0.,
   "returning":false,"paid":false,"index":0,"path":[],"m":null,"greet":0.,
   "called":false,"speech":0.,"size":.76 if a.child else .889,"reason":"","day":-1}
  r.key=h.account_key+"/"+str(a.slot)
  trips.append(r)
  _paths(g,r)
 restore(g,pending)

func _link(g,r,kerb):
 var trail=[Paths._flat(kerb)]
 var end=r.a.trip.points.back()
 if r.a.child:
  g.households.paths._join(g,trail,Vector2(-3.18,-42.3))
  trail.append(Vector2(-3.18,-42.3))
 else:
  g.households.paths._join(g,trail,Vector2(-64.,-7.8))
  trail.append_array([Vector2(-64.,-7.8),Vector2(-64.,5.5),Vector2(end.x,5.5)])
 var path=trail.map(func(v):return Paths._point(g,v))
 path.append(end)
 return path

func _paths(g,r):
 var line=g.traffic_brain.service12
 var door=.815+g.bus_entry(r.art)
 var run=r.line
 var home=line.kerb(g,run[2],door+run[6]*.81,2.94)
 var back=line.kerb(g,run[4],door+(.94 if run[4]==2 else run[6]*.81),3.04 if r.id!=4 else 3.85)
 r.outward=g.households.paths.route(g,r.h,"bus",r.a.slot,home).points
 r.inward=_link(g,r,back)
 r.inward.reverse()
 r.from_bus=g.households.paths.route(g,r.h,"bus",r.a.slot,line.kerb(g,run[5],door,2.414)).points
 r.from_bus.reverse()
 r.to_site=_link(g,r,line.kerb(g,run[3],door,2.414))

func change_coach(g,art):
 for r in trips:
  r.art=art
  _paths(g,r)
  if r.state in ["wait","to_stop"]:
   var target=(r.inward if r.returning else r.outward).back()
   if r.state=="wait":_walk(r,"to_stop",[target])
   else:r.path[-1]=target

static func _length(points):
 var d=0.
 for j in range(1,points.size()):d+=points[j].distance_to(points[j-1])
 return d

func _plan(g,r):
 var a=r.a
 if a.plan_day!=g.day:Day.plan(r.h,a,g.day)
 var idx=a.tasks.find("Walking home")
 r.day=g.day
 r.state="home"
 r.reason=""
 r.paid=false
 r.returning=false
 r.at=a.trip.points.front()
 r.marker.position=r.at
 if idx==-1:
  r.state="off"
  return
 r.dismiss=a.times[idx]
 r.due=a.times[a.tasks.find("At school" if a.child else "Working")]
 r.depart=a.depart
 r.pace=a.pace
 # Longer walks to a district stop need a head start after breakfast.
 r.check_after=maxf(a.times[a.tasks.find("Eating")]+12.,r.depart-(32. if a.has("work_site") else 18.))

func _leg(r,back):
 r.returning=back
 r.start=r.line[4 if back else 2]
 r.alight=r.line[5 if back else 3]
 r.approach=r.inward if back else r.outward
 r.last=r.from_bus if back else r.to_site

func _eta(g,r):
 if g.stop_idx==r.start:
  # A coach just leaving this platform won't return until the next circuit.
  if g.bus_wait>0.:return 0.
  return g.traffic_brain.service12.path.get_baked_length()/9.58*STEP
 return g.traffic_brain.service12.estimate(g,r.start)*STEP

# Compare door-to-door game minutes. Rain buys a longer wait, but a
# child will still walk if the bus is likely to miss assembly.
func choose(g,r,eta):
 var b=g.households.budget.review(r.h,g.day,g.mins)
 if b.cash-b.reserved<1:return "Saving the fare"
 if g.loan.coach:return "No service"
 var access=_length(r.approach)*STEP/r.pace
 if eta+1.5<access:return "Bus too close"
 var line=g.traffic_brain.service12
 var distance=fposmod(line.stops[r.alight]-line.stops[r.start],line.path.get_baked_length())
 var stops=posmod(line.order.find(r.alight)-line.order.find(r.start),line.order.size())
 var ride=(distance/9.58+stops*9.+11.)*STEP
 var finish=_length(r.last)*STEP/r.pace
 var total=maxf(eta,access)+ride+finish
 if not r.returning and g.mins+total>r.due+1.:return "Time for school" if r.a.child else "Shift starting"
 var direct=r.a.trip.length*STEP/r.pace
 if total>direct+(18. if g.raining else 5.):return "Quicker on foot"
 return "Bus"

func _walk(r,state,points):
 r.state=state
 r.path=points
 r.index=0
 r.time=0.
 r.a.walking=true

func _take(g,r):
 var a=r.a
 g.households.encounters.interrupt(a)
 a.erase("leaving_bus")
 a.commuting=r.id
 a.outdoors=true
 a.queue.clear()
 a.greet=0.
 r.at=r.approach.front()
 r.paid=false
 _walk(r,"to_stop",r.approach.duplicate())

func _release(g,r):
 var a=r.a
 a.erase("leaving_bus")
 if a.has("commuting"):
  a.erase("commuting")
  a.erase("on_bus")
  a.walking=false
  if a.child and not r.returning:g.households._release(a)
  elif not r.h.active:g.households._release(a)
  if r.returning:a.p=g.households.PORCH
 if crossing==r:crossing=null
 seats.erase(r.id)
 r.m=null

func _schedule(g,r):
 if r.state=="off" or r.state=="done":return
 var a=r.a
 if r.state=="home":
  if g.mins>r.depart+1.:
   r.state="there"
   a.erase("leaving_bus")
  elif g.mins>=r.check_after:
   r.check_after=g.mins+.35
   _leg(r,false)
   var eta=_eta(g,r)
   r.reason=choose(g,r,eta)
   if r.reason!="Bus":return
   # Get ready in the house, then follow the normal steps and gate.
   if a.m and (a.task!="Getting ready" or not a.queue.is_empty()):
    a.leaving_bus=true
    return
   _take(g,r)
 if r.state=="there" and g.mins>=r.dismiss:
  _leg(r,true)
  r.reason=choose(g,r,_eta(g,r))
  if g.mins>r.dismiss+1. or r.reason!="Bus":r.state="done"
  else:_take(g,r)

func _detour(g,r,reason):
 # The service was missed or the last vacant bench was taken.
 # Continue from the actual stop instead of restarting at home.
 r.reason=reason
 var path
 if r.returning:
  path=g.households.paths.route(g,r.h,"bus",r.a.slot,r.at).points
  path.reverse()
 else:path=_link(g,r,r.at)
 _walk(r,"detour",path)

func _seat():
 for p in SEATS:
  if not seats.values().has(p):return p
 return null

func _pay(g,r):
 if r.paid:return true
 r.paid=g.households.budget.pay_fare(r.h,g.day,g.mins)
 return r.paid

func _board(g,r):
 var p=g.passengers
 if g.stop_idx!=r.start or not p.can_transfer():return
 var seat=_seat()
 if seat==null:
  _detour(g,r,"No free seats")
  return
 Journey.rig(g,r)
 r.m.root.position=r.at
 if not p.can_enter(r) or not _pay(g,r):
  r.a.on_bus=false
  r.m.pedestrian=true
  return
 seats[r.id]=seat
 r.seat=seat
 crossing=r
 g.bus_wait=maxf(g.bus_wait,10.2)
 p.begin(r,false,r.at)

func _arrived(g,r,point):
 Journey.ashore(g,r,point)
 seats.erase(r.id)
 var path=r.last.duplicate()
 path[0]=point
 _walk(r,"last_walk",path)

func _complete(g,r):
 if r.returning:
  r.a.early_home=[g.day,r.a.return_at]
  r.state="done"
 else:
  r.state="there"
  if r.a.child and g.mins>r.due and g.school.nearby:
   g.school.walkers[r.a.pupil].arrival=g.mins
   g.school._route(r.a.pupil,"Closed",false,false)
 _release(g,r)

func _station(g,r):
 r.state="wait"
 r.time=0.
 r.a.walking=false
 var delta=g.route[r.start]-r.at
 r.a.yaw=atan2(-delta.x,-delta.z)
 # The estimate assumes an open road. Allow for stops and slower traffic
 # on longer trips, then walk from this kerb if the bus fails to show.
 var patience=clampf(r.a.trip.length*.11,20.,74.)+(12. if g.raining else 0.)
 var wait_time=minf(_eta(g,r)*1.4+11.,patience)
 if not r.returning:wait_time=minf(wait_time,r.due-g.mins-_length(r.last)*STEP/r.pace)
 r.until=g.mins+maxf(4.,wait_time)

func _tick(g,r,dt):
 if r.day!=g.day:
  _release(g,r)
  _plan(g,r)
 if not r.a.has("commuting"):
  _schedule(g,r)
  if not r.a.has("commuting"):
   if r.marker.position!=r.a.world and r.a.m:r.marker.position=r.a.world
   return
 r.time+=dt if r.state not in Journey.TRANSIT else 0.
 if r.state in Journey.TRANSIT:Journey.update(g,r,dt,self)
 elif r.state in MOVING:
  if Journey.advance(g,r,dt,r.pace):
   if r.state=="to_stop":_station(g,r)
   elif not r.returning and g.mins<r.due:
    r.state="early"
    r.a.yaw=r.a.trip.facing
    r.a.walking=false
   else:_complete(g,r)
 elif r.state=="early":
  if g.mins>=r.due:_complete(g,r)
 elif r.state=="wait":
  if g.mins>=r.until and (g.stop_idx!=r.start or g.bus_wait<=0.):
   _detour(g,r,"Missed the bus")
  else:_board(g,r)
 r.a.world=r.at
 r.marker.position=r.at

func tick(g,dt):
 var jump=g.day!=last_day or g.mins<last_time or g.mins>last_time+3.
 last_time=g.mins
 last_day=g.day
 for r in trips:
  if jump and r.day==g.day and r.state!="off" and r.state not in Journey.TRANSIT and g.mins>=r.dismiss and not r.returning:
   _release(g,r)
   r.state="there"
  _tick(g,r,dt)

func skip(g,start,distance):
 # Resolve an occupied seat in route order before the coach is advanced.
 var line=g.traffic_brain.service12
 var length=line.path.get_baked_length()
 for r in trips:
  if r.state!="ride":continue
  var gap=fposmod(line.stops[r.alight]-start,length)
  if gap>=distance:continue
  _arrived(g,r,line.kerb(g,r.alight,.815+g.bus_entry(r.art),2.414))

func draw(g,dt):
 var k=g.households
 for r in trips:
  var a=r.a
  if not a.has("commuting"):continue
  a.task=activity(r)
  a.next=_next(g,r)
  if r.state in Journey.TRANSIT:
   if a.m.root.visible:k.visible.append(a)
   continue
  if r.at.distance_squared_to(g.actor.position)>26.*26.:
   k._release(a)
   continue
  if not a.m:k.cast.build(g,a)
  k.visible.append(a)
  a.speed=r.pace if a.walking else 0.
  if r.state=="wait" and r.at.distance_squared_to(g.bus.position)<14.*14.:
   a.m.root.position=r.at
   if a.child:a.m.bag.show()
   r.m=a.m
   r.greet=maxf(0.,r.greet-dt)
   r.speech=a.greet
   a.greet=maxf(0.,a.greet-dt)
   g.passengers.wait_pose(r,dt)
  else:k._pose(g,r.h,a,dt)

func activity(r):
 match r.state:
  "to_stop":return "Walking to the bus"
  "wait":return "Waiting for the bus"
  "enter":return "Boarding"
  "ride":return "Riding the bus"
  "exit":return "Getting off"
  "early":return "Waiting at school" if r.a.child else "Working"
  "last_walk","detour":return "Walking home" if r.returning else ("Walking to school" if r.a.child else "Walking to work")
  "off":return "Day off"
  _:return r.a.task if r.a.task!="" else "At home"

func _next(g,r):
 match r.state:
  "to_stop","wait":return "Catch the bus to "+g.traffic_brain.service12.name_of(r.alight)
  "enter","ride":return "Get off at "+g.traffic_brain.service12.name_of(r.alight)
  _:return "Go home" if r.returning else ("Go to class" if r.a.child else "Start work")

func describe(g,id):
 var r=trips[id]
 var point=r.last.back()
 var name=r.a.home if r.returning else r.a.trip.place
 if r.state in ["wait","to_stop"]:
  name=g.traffic_brain.service12.name_of(r.start)
  point=r.approach.back()
 elif r.state in Journey.TRANSIT:
  name=g.traffic_brain.service12.name_of(r.alight)
  point=g.route[r.alight]
 return {"current":activity(r),"next":_next(g,r),"place":name,"point":point,"remaining":point.distance_to(r.at)}

func reply(g,id):
 var r=trips[id]
 if r.state=="detour":
  if r.reason=="No free seats":return "No seats left on that one. I’ll walk."
  return "I can’t wait any longer. I’m walking from here."
 if r.state=="early":return "We’re early. The bell hasn’t gone yet." if r.a.child else "A little time before my shift starts."
 if r.returning:return "I’m heading home. I’ve got a rupee for the ride."
 if r.a.child:return "I’ve packed my books. I want to get there before the bell!"
 return "I’m on my way to "+r.a.trip.place+"."

func notebook(g):
 var rows=[]
 for r in trips:
  var a=r.a
  var point=r.marker
  var label=activity(r)
  if not a.has("commuting"):
   var task=Day.update(r.h,a,g.day,g.mins) if r.day==g.day else "At home"
   label=task
   point=a.trip.points.front()
   if task in Day.AWAY:point=a.trip.points.back()
   elif task in Day.OUT:point=a.world
   if task=="At school":point=g.school.ENTRANCE
  rows.append([a.who+" · "+label,g.stalls.pin.bind(g,point,a.who+" · "+a.trip.place)])
 g.menu("School and work\nChoose a traveller. Press 5 nearby to follow. A ride costs one rupee.",rows)

# The coach restarts at its initial stop on load. A paid passenger queues
# at the original stop with the same ticket, without a second debit.
func snapshot():
 var out={}
 for r in trips:
  if not r.a.has("commuting"):continue
  out[r.key]={"day":r.day,"state":r.state,"back":r.returning,"paid":r.paid,
   "at":[r.at.x,r.at.y,r.at.z],"index":r.index,"until":r.get("until",0.),"reason":r.reason}
 return out

func restore(g,data):
 if trips.is_empty():
  pending=data
  return
 pending={}
 crossing=null
 seats.clear()
 last_time=g.mins
 last_day=g.day
 for r in trips:
  _release(g,r)
  r.a.erase("early_home")
  _plan(g,r)
  var row=data.get(r.key) if data is Dictionary else null
  if r.state=="off" or not row is Dictionary or row.get("day")!=g.day:continue
  var state=row.get("state")
  if state not in MOVING+Journey.TRANSIT+["wait","early"]:continue
  if not row.get("back") is bool or not row.get("paid") is bool:continue
  var at=row.get("at")
  if not at is Array or at.size()!=3 or not at.all(func(v):return (v is float or v is int) and is_finite(v) and absf(v)<2000.):continue
  if typeof(row.get("index")) not in [TYPE_INT,TYPE_FLOAT]:continue
  _leg(r,row.back)
  _take(g,r)
  r.at=Vector3(at[0],at[1],at[2])
  r.paid=row.paid
  if state in Journey.TRANSIT or state=="wait":
   r.at=r.approach.back()
   _station(g,r)
  elif state=="detour":_detour(g,r,"Missed the bus")
  else:
   r.state=state
   if state=="last_walk":r.path=r.last.duplicate()
   if state=="early":
    r.a.walking=false
    r.a.yaw=r.a.trip.facing
   r.index=clampi(int(row.index),0,r.path.size()-1)
  r.marker.position=r.at
  r.a.world=r.at
