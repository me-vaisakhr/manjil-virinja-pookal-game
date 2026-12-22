extends RefCounted
# Two independent shopping runs on opposite halves of the through service.
# The resident owns their identity and rig. The ticket owns a seat only
# between getting on and getting off, even outside the player's draw range.
const Paths=preload("res://family_paths.gd")
const Parcel=preload("res://market_parcel.gd")
const Budget=preload("res://household_budget.gd")
const FARE=1
const COST=Budget.RICE+2*FARE
const SEAT=Vector3(.761,1.324,-1.939)
const SERVICES=[[26,6,1,645],[17,1,6,815]]
const WALKING=["out","shop","to_return","home","walk_back"]
const WAITING=["wait","wait_return"]
const TRANSIT=["enter","ride","exit"]
var trips=[]
var crossing=null
var aboard=null
var pending={}

func setup(g):
 var k=g.households
 var line=g.traffic_brain.service12
 for run in SERVICES:
  # Only use a home with an elder and a surveyed approach on this road.
  var near=line.posts[run[0]]
  var best=60.*60.
  var home
  for h in k.families:
   if not h.has("key") or not h.family.back().elder:continue
   var gap=h.frame.origin.distance_squared_to(near)
   if gap>=best:continue
   if Paths._road(g,k.paths.homes[Paths._flat(h.frame.origin)].walk[-1])!=Paths._road(g,Paths._flat(near)):continue
   best=gap
   home=h
  if home==null:continue
  var a=home.family.back()
  var r={"id":trips.size(),"h":home,"a":a,"who":a.who,"kind":"bus","seat":SEAT,"size":.889,
   "art":g.bus_art,"origin":run[0],"junction":run[1],"back":run[2],"depart":run[3],
   "state":"idle","day":-1,"start":run[0],"alight":run[1],"returning":false,
   "time":0.,"greet":0.,"speech":0.,"called":false,"bought":false,"tickets":0,
   "path":[],"index":0,"m":null,"at":home.frame.origin}
  # A stable map pin can follow the journey even while the rig unloads.
  r.marker=Node3D.new()
  r.marker.name="Market trip "+a.who
  g.add_child(r.marker)
  trips.append(r)
  _platforms(g,r)
  r.marker.position=r.home
 restore(g,pending)

func _platforms(g,r):
 var line=g.traffic_brain.service12
 # One pace behind the landing, leaving the first step clear for exits.
 var along=.815+g.bus_entry(r.art)-.94
 r.home=line.kerb(g,r.origin,along,2.57)
 r.again=line.kerb(g,r.back,along,2.57)
 r.approach=g.households.paths.route(g,r.h,"market",r.a.slot,r.home).points
 r.counter=g.bazaar.sites.grocery.point+Vector3.RIGHT*(.73 if r.id==0 else -.73)

func change_coach(g,art):
 for r in trips:
  r.art=art
  _platforms(g,r)
  if r.state in WAITING+["out","to_return"]:
   if r.state in WAITING:_walk(r,"to_return" if r.returning else "out",[r.again if r.returning else r.home])
   else:r.path[-1]=r.again if r.returning else r.home

# Use the same street margins and the bazaar's west entrance as its staff.
func _market(g,r,from):
 var trail=[Paths._flat(from)]
 g.households.paths._join(g,trail,Vector2(-64.,-7.8))
 trail.append_array([Vector2(-64.,-7.8),Vector2(-64.,5.5),Vector2(r.counter.x,5.5),Paths._flat(r.counter)])
 return trail.map(func(v):return Paths._point(g,v))

func _return_path(g,r):
 var points=_market(g,r,r.again)
 points.reverse()
 return points

func _home(r):
 var points=r.approach.duplicate()
 points.reverse()
 return points

func _walk(r,state,points):
 r.state=state
 r.path=points
 r.index=0
 r.time=0.
 r.a.walking=true

# Finish chores at home until the next service is within reach. The
# estimate includes intermediate stops. Keep a buffer for a faster bus.
func _due(g,r):
 if r.a.get("leave_for_market",false):return true
 if g.mins<r.get("check_after",0.):return false
 r.check_after=g.mins+.5
 var eta=g.traffic_brain.service12.estimate(g,r.origin)*g.atmosphere.STEP
 return eta<26.+r.approach.size()*.42

func _depart(g,r,skipping=false):
 var k=g.households
 var a=r.a
 var b=k.budget.review(r.h,g.day,g.mins)
 if b.cash<COST or b.rice>=4 or not g.bazaar.is_open("grocery",g.mins):
  a.erase("leave_for_market")
  r.state="done"
  return
 if not skipping and a.m and (a.task!="Getting ready" or not a.queue.is_empty()):
  a.leave_for_market=true
  return
 a.erase("leave_for_market")
 k.encounters.interrupt(a)
 k.budget.reserve(r.h,COST)
 a.errand=r.id
 a.queue.clear()
 a.outdoors=true
 a.greet=0.
 r.returning=false
 r.tickets=0
 r.bought=false
 r.start=r.origin
 r.alight=r.junction
 r.at=r.approach.front()
 _walk(r,"out",r.approach.duplicate())

func _finish(g,r):
 var a=r.a
 a.erase("leave_for_market")
 if a.has("errand"):
  var b=g.households.budget.accounts.get(r.h.account_key)
  if b:
   g.households.budget.review(r.h,g.day,g.mins)
   if r.bought:b.rice=mini(5,b.rice+1)
   g.households.budget.reserve(r.h,0)
  a.erase("errand")
  a.erase("on_bus")
  a.walking=false
  a.p=g.households.PORCH
  Parcel.clear(a)
  if not r.h.active or not r.h.inside:g.households._release(a)
 if aboard==r:aboard=null
 if crossing==r:crossing=null
 r.m=null
 r.state="done"

func _next(g,r):
 r.time=0.
 r.a.walking=false
 match r.state:
  "out":r.state="wait"
  "shop":r.state="buy"
  "to_return":r.state="wait_return"
  "home","walk_back":_finish(g,r)

func _advance(g,r,dt):
 var left=dt*(1.08+.04*r.id)
 while left>0. and r.index<r.path.size():
  var end=r.path[r.index]
  var p=r.at.move_toward(end,left)
  var delta=p-r.at
  if delta.length_squared()>.000001:
   if not g.traffic_brain.cross_safe(r.at,p):
    r.a.walking=false
    return
   r.a.yaw=atan2(-delta.x,-delta.z)
   r.a.walking=true
   left-=delta.length()
   r.at=p
  if p.is_equal_approx(end):r.index+=1
  else:break
 if r.index>=r.path.size():_next(g,r)

func _ticket(g,r):
 if r.tickets>int(r.returning):return true
 g.households.budget.review(r.h,g.day,g.mins)
 if not g.households.budget.pay_market(r.h,FARE,false):return false
 r.tickets+=1
 return true

func _arrived(g,r,point):
 var a=r.a
 r.at=point
 if a.m:
  a.m.root.show()
  a.m.root.scale=Vector3.ONE*a.m.profile.height/178.
  a.m.pedestrian=true
  a.m.grounded=[null,null]
 a.on_bus=false
 r.m=null
 aboard=null
 crossing=null
 if r.returning:
  _walk(r,"home",_home(r))
 else:_walk(r,"shop",_market(g,r,point))

func _rig(g,r):
 if not r.a.m:g.households.cast.build(g,r.a)
 r.m=r.a.m
 r.m.pedestrian=false
 g.households.cast.show_tool(g,r.a,"")
 r.a.on_bus=true

func _board(g,r):
 var p=g.passengers
 if aboard or not p.can_transfer() or g.stop_idx!=r.start:return
 _rig(g,r)
 r.m.root.position=r.at
 if not p.can_enter(r) or not _ticket(g,r):
  r.a.on_bus=false
  r.m.pedestrian=true
  return
 aboard=r
 crossing=r
 g.bus_wait=maxf(g.bus_wait,10.2)
 p.begin(r,false,r.at)

func _on_bus(g,r,dt):
 var p=g.passengers
 if r.state=="ride":
  # Keep the ticket active on distant stretches without evaluating an
  # articulated pose every physics tick on the other side of the district.
  if g.bus.position.distance_squared_to(g.actor.position)>80.*80. and g.stop_idx!=r.alight:
   r.m.root.hide()
   r.at=g.bus.position
   return
  r.m.root.show()
  p.seat_pose(r,dt)
  if g.stop_idx==r.alight and p.try_exit(r):crossing=r
 else:
  g.bus_wait=maxf(g.bus_wait,1.4)
  p.move_rider(r,dt)
  if r.state=="ride":crossing=null
  elif r.state=="walk":
   _arrived(g,r,r.stop)
   return
 r.at=r.m.root.position
 Parcel.show(g,r.a,r.state,r.time,r.bought,r.prev_t)

func _shop(g,r):
 if r.time>=3. and not r.bought and g.bazaar.is_open("grocery",g.mins):
  g.households.budget.review(r.h,g.day,g.mins)
  r.bought=g.households.budget.pay_market(r.h,Budget.RICE,true)
 if r.time<5.:return
 r.returning=true
 r.start=r.back
 r.alight=r.origin
 _walk(r,"to_return",_return_path(g,r))

func _late(g,r):
 # If the service is delayed or borrowed, never leave a villager at a post
 # overnight. Use the ordinary road network for the walk back from town.
 if r.state=="wait" and g.mins>=1080.:
  _walk(r,"home",_home(r))
 elif r.state=="wait_return" and g.mins>=1200.:
  var trail=[Paths._flat(r.at)]
  g.households.paths._join(g,trail,Paths._flat(r.home))
  var points=trail.map(func(v):return Paths._point(g,v))
  points.append_array(_home(r))
  _walk(r,"walk_back",points)

func tick(g,dt):
 for r in trips:
  if r.day!=g.day:
   _finish(g,r)
   r.day=g.day
   r.state="idle"
   r.bought=false
   r.tickets=0
   r.check_after=0.
   r.returning=false
  if r.state=="idle":
   if g.mins<r.depart:continue
   if g.mins>=1005.:
    r.a.erase("leave_for_market")
    r.state="done"
   elif _due(g,r):_depart(g,r)
  if r.state in ["idle","done"]:continue
  if r.state in TRANSIT:_on_bus(g,r,dt)
  else:
   r.time+=dt
   if r.state in WALKING:_advance(g,r,dt)
   elif r.state=="buy":_shop(g,r)
   elif r.state in WAITING:
    _late(g,r)
    if r.state in WAITING:_board(g,r)
  r.a.world=r.at
  if r.marker.position!=r.at:r.marker.position=r.at

# Waiting at a timetable skips part of the route. Process ticket and
# set-down events in route order, including when the line wraps at stop 0.
func skip(g,start,distance):
 var line=g.traffic_brain.service12
 var length=line.path.get_baked_length()
 # A time skip can put the approaching coach just seconds from the
 # platform. Give someone who had time to walk there a place in the queue.
 for r in trips:
  var gap=fposmod(line.stops[r.origin]-start,length)
  if gap>distance+45. or minf(distance,gap)<r.approach.size()*20.:continue
  if r.state=="idle" and g.mins>=r.depart and g.mins<1005.:_depart(g,r,true)
  if r.state=="out":
   r.at=r.home
   _next(g,r)
 var order=line.order.duplicate()
 order.sort_custom(func(i,j):return fposmod(line.stops[i]-start,length)<fposmod(line.stops[j]-start,length))
 for i in order:
  if fposmod(line.stops[i]-start,length)>=distance:break
  if aboard and aboard.state=="ride" and aboard.alight==i:
   _arrived(g,aboard,line.kerb(g,i,.815+g.bus_entry(g.bus_art),2.414))
  for r in trips:
   if aboard or r.state not in WAITING or r.start!=i or not _ticket(g,r):continue
   _rig(g,r)
   aboard=r
   r.state="ride"
   r.entry=Vector3(2.57,0.,g.bus_entry(r.art))
   r.prev_t=1.

func draw(g,dt):
 var k=g.households
 for r in trips:
  var a=r.a
  if not a.has("errand"):continue
  a.task=_activity(r)
  a.next=_next_task(g,r)
  if r.state in TRANSIT:
   if a.m.root.visible:k.visible.append(a)
   continue
  if r.at.distance_squared_to(g.actor.position)>28.*28.:
   k._release(a)
   continue
  if not a.m:k.cast.build(g,a)
  k.visible.append(a)
  a.speed=1.08+.04*r.id if a.walking else 0.
  if r.state=="buy":a.yaw=PI
  if r.state in WAITING:
   var delta=g.route[r.start]-r.at
   a.yaw=atan2(-delta.x,-delta.z)
   if r.at.distance_squared_to(g.bus.position)<12.*12.:
    a.m.root.position=r.at
    r.m=a.m
    r.greet=maxf(0.,r.greet-dt)
    r.speech=a.greet
    a.greet=maxf(0.,a.greet-dt)
    g.passengers.wait_pose(r,dt)
    Parcel.show(g,a,r.state,r.time,r.bought)
    continue
   r.called=false
  k._pose(g,r.h,a,dt)
  Parcel.show(g,a,r.state,r.time,r.bought)

func _activity(r):
 match r.state:
  "out","to_return":return "Walking to the bus"
  "wait","wait_return":return "Waiting for the bus"
  "enter":return "Boarding"
  "ride":return "Riding the bus"
  "exit":return "Getting off"
  "shop":return "Walking to the grocer"
  "buy":return "Collecting rice" if r.bought else "Buying rice"
  "home","walk_back":return "Walking home"
  "done":return "Home with rice" if r.bought else "At home"
  _:return "At home"

func _next_task(g,r):
 var line=g.traffic_brain.service12
 match r.state:
  "out","to_return","wait","wait_return":return "Catch the bus to "+line.name_of(r.alight)
  "enter","ride":return "Get off at "+line.name_of(r.alight)
  "exit":return "Walk home" if r.returning else "Walk to West Bazaar"
  "shop":return "Buy rice"
  "buy":return "Return via "+line.name_of(r.back)
  "home","walk_back":return "Put the rice away" if r.bought else "Rest at home"
  _:return "Visit West Bazaar"

func describe(g,id):
 var r=trips[id]
 var line=g.traffic_brain.service12
 var loc=r.a.home
 var point=r.approach.front()
 if r.state in ["out","wait","to_return","wait_return"]:
  loc=line.name_of(r.start)
  point=r.again if r.returning else r.home
 elif r.state in TRANSIT:
  loc=line.name_of(r.alight)
  point=g.route[r.alight]
 elif r.state in ["shop","buy"]:
  loc="West Bazaar"
  point=r.counter
 return {"current":_activity(r),"next":_next_task(g,r),"place":loc,"point":point,"remaining":point.distance_to(r.at)}

func reply(g,id):
 var r=trips[id]
 if r.state in ["wait","wait_return","to_return","out"]:
  var place=g.traffic_brain.service12.name_of(r.alight)
  if r.returning:return "I’ve kept a rupee for the bus back to "+place+"."
  return "I’ll get down at "+place+" and buy rice at the bazaar."
 if r.bought:return "The grocer wrapped this up for me. It’s for our supper."
 if r.state=="walk_back":return "It’s getting late. I’ll walk the rest of the way."
 return "I'm going to the grocer. We need rice at home."

func notebook(g):
 var rows=[]
 for r in trips:
  var hint=describe(g,r.id)
  var label=r.who+" · "+hint.current
  var target=r.marker
  if r.state in ["idle","done"]:
   target=r.home
   hint.place=g.traffic_brain.service12.name_of(r.origin)
   label=r.who+" · "+hint.place
  rows.append([label,g.stalls.pin.bind(g,target,r.who+" · "+hint.place)])
 rows.append(["West Bazaar · Grocer",g.stalls.locate.bind(g,"grocery")])
 rows.append(["Back",g.trails.start.bind(g,"Village life")])
 g.menu("Market bus trips\nMark a shopper or their usual stop. Press 5 nearby to follow. One rupee each way.",rows)

# Stable household keys survive changes to plot loading order. A save does
# not store the bus location. A passenger caught mid-ride keeps their paid
# ticket at the correct platform rather than appearing on an unrelated leg.
func snapshot():
 var data={}
 for r in trips:
  if r.state=="idle":continue
  data[r.h.account_key]={"day":r.day,"state":r.state,"returning":r.returning,
   "tickets":r.tickets,"bought":r.bought,"time":r.time,"index":r.index,
   "at":[r.at.x,r.at.y,r.at.z]}
 return data

func restore(g,data):
 if trips.is_empty():
  pending=data if data is Dictionary else {}
  return
 pending={}
 crossing=null
 aboard=null
 var book=g.households.budget
 for r in trips:
  var a=r.a
  a.erase("leave_for_market")
  if a.has("errand"):
   a.erase("errand")
   a.erase("on_bus")
   g.households._release(a)
  r.state="idle"
  r.m=null
  r.day=g.day
  r.check_after=0.
  r.bought=false
  r.returning=false
  r.tickets=0
  if book.accounts.has(r.h.account_key):book.reserve(r.h,0)
  if not data is Dictionary:continue
  var row=data.get(r.h.account_key)
  if not row is Dictionary or row.get("day")!=g.day:continue
  var state=row.get("state","")
  if state not in WALKING+WAITING+TRANSIT+["buy","done"]:continue
  var tickets=row.get("tickets")
  if not (tickets is int or tickets is float) or not is_finite(tickets) or tickets!=floorf(tickets) or tickets<0 or tickets>2:continue
  if not row.get("bought") is bool or not row.get("returning") is bool:continue
  if state=="done":
   r.state=state
   r.bought=row.bought
   continue
  var at=row.get("at")
  if not at is Array or at.size()!=3 or not at.all(func(v):return (v is int or v is float) and is_finite(v) and absf(v)<2000.):continue
  if not (row.get("index") is int or row.get("index") is float) or not (row.get("time") is int or row.get("time") is float):continue
  book.review(r.h,g.day,g.mins)
  var remaining=COST-int(row.tickets)*FARE-(Budget.RICE if row.bought else 0)
  if not book.reserve(r.h,remaining):
   book.reserve(r.h,0)
   continue
  r.tickets=int(row.tickets)
  r.bought=row.bought
  r.returning=row.returning
  r.start=r.back if r.returning else r.origin
  r.alight=r.origin if r.returning else r.junction
  r.at=Vector3(at[0],at[1],at[2])
  r.time=clampf(row.time,0.,86400.)
  r.state=state
  if state in TRANSIT+WAITING:
   r.state="wait_return" if r.returning else "wait"
   r.at=r.again if r.returning else r.home
  elif state=="out":r.path=r.approach.duplicate()
  elif state=="shop":r.path=_market(g,r,g.traffic_brain.service12.kerb(g,r.junction,.815+g.bus_entry(r.art),2.414))
  elif state=="to_return":r.path=_return_path(g,r)
  elif state=="home":r.path=_home(r)
  elif state=="walk_back":
   r.state="wait_return"
   _late(g,r)
  if state in WALKING and state!="walk_back":r.index=clampi(int(row.index),0,r.path.size()-1)
  r.marker.position=r.at
  a.errand=r.id
  a.queue.clear()
  a.outdoors=true
  a.walking=r.state in WALKING
  a.world=r.at
