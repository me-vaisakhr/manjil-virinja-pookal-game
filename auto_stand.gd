extends RefCounted

# West Bazaar shares a surveyed lay-by with the district service.
# A passenger only occupies the auto between two physical stops. Driving,
# merging and parking stay under the regular traffic controller.
const Steps=preload("res://stepin.gd")
const Identity=preload("res://identity.gd")
const Gestures=preload("res://greetings.gd")
const Letter=preload("res://courts.gd")
const Craft=preload("res://craft.gd")
const WEST=Vector3(-67.62,0.,-5.88)
const U=Vector3.UP
const TRANSFER=2.04
var post=Vector3.ZERO
var line=[]
var trip={}
var arrivals=[]
var open=false
var day=-1
var receipt=""
var income=0
var scan=0.
var clock=0.

func _ground(g,p):
 p.y=g.surface_height(p.x,p.z)+.018
 return p

func setup(g):
 if post!=Vector3.ZERO:return
 post=_ground(g,WEST+Vector3(-1.82,0,2.65))
 var c=Craft.new()
 var timber=Color("75482c")
 var black=Color("222623")
 var ochre=Color("f4b932")
 var centre=post+U*1.89
 c.box(post+U*.91,Vector3(.105,2.08,.105),timber)
 c.box(post+U*.116,Vector3(.23,.25,.23),Color("8a7963"))
 c.box(centre,Vector3(1.95,.81,.1),black)
 for angle in [0.,PI]:
  var forward=Basis(U,angle).z
  c.box(centre+forward*.054+U*.13,Vector3(1.88,.48,.012),ochre)
  var sign=g.text3(g,centre+forward*.067+U*.13,"ഓട്ടോ സ്റ്റാൻഡ്",.003,angle,black)
  Letter.lettering(sign,sign.text,1.78,.43)
  sign.visibility_range_end=48.
  var nameplate=g.text3(g,centre+forward*.059-U*.255,"AUTO   STAND",.0039,angle,ochre)
  nameplate.visibility_range_end=38.
 c.flush(g).visibility_range_end=85.

func _morning(g):
 day=g.day
 var saved=g.rng.state
 for i in 2:
  var r
  if arrivals.size()<=i:
   var m=g.person(post,g.ivory,g.teal,0,i==0,0.,Identity.preset(6 if i==0 else 3))
   m.passenger=true
   m.pedestrian=true
   m.root.hide()
   r={"m":m,"who":"Omana" if i==0 else "Damodaran"}
   arrivals.append(r)
  else:r=arrivals[i]
  r.at=_ground(g,WEST+Vector3(3.9+1.24*i,0,2.6))
  r.cash=2+i
  r.state="wait"
  line.append(r)
 g.rng.state=saved

func _show(g,r):
 var m=r.m
 m.root.visible=r.at.distance_squared_to(g.actor.position)<62.*62.
 if m.root.visible:m.root.position=r.at
 return m.root.visible

func _walk(g,r,p,dt):
 var change=p-r.at
 var moving=change.length()>.03
 if moving:r.at=_ground(g,r.at.move_toward(p,dt*1.31))
 if _show(g,r):
  var m=r.m
  m.root.scale=Vector3.ONE*m.profile.height/178.
  if moving:m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-change.x,-change.z),dt*5.)
  g.pose(m,dt,1.31 if moving else 0.)
 return not moving

func _queue(g,dt):
 for i in line.size():
  var r=line[i]
  var p=_ground(g,WEST+Vector3(.54+i*1.12,0,2.16))
  if not _walk(g,r,p,dt) or not r.m.root.visible:continue
  var turn=fposmod(clock+i*5.2,10.)
  var face=PI if turn<6. else (-1.76 if i==0 else 1.76)
  r.m.root.rotation.y=rotate_toward(r.m.root.rotation.y,face,dt*2.3)
  r.m.head.rotation.y+=.21*sin(turn*1.45)
  if turn>6.8 and turn<8.1:Gestures.hand_wave(r.m,(turn-6.8)/1.3)

func _cab(g):
 for c in g.traffic:
  if c.kind!="auto" or not c.body.visible or c.get("borrowed",false):continue
  if c==g.ride or c==g.hailed or c.called or c.has("pickup") or c.has("stand_fare"):continue
  if not c.has("duty") or c.duty.state!="handling" or c.duty.stops.size()<2:continue
  if c.duty.time>=c.duty.period or absf(c.vel)>.03 or not g.traffic_brain.kerb.available(c):continue
  if c.body.position.distance_squared_to(WEST)<2.:return c
 return null

func _entry(g,c):
 return _ground(g,c.art.to_global(Vector3(1.45,0.,-.34)))

func _book(g,c):
 var r=line.pop_front()
 var j=c.duty
 var dest=j.stops[(j.idx+1)%j.stops.size()]
 trip={"r":r,"cab":c,"time":0.,"fare":2,"place":dest.title,"at":dest.pos,"counter":false}
 c.stand_fare=r.who
 c.hold=.55
 r.state="approach"

func _next(state):
 trip.r.state=state
 trip.time=0.

func _release(c):
 c.erase("stand_fare")
 c.hold=0.

func _move(g,dt):
 var t=trip
 var c=t.cab
 var r=t.r
 var m=r.m
 t.time+=dt
 if not c.body.visible or c.get("borrowed",false) or not c.has("duty"):
  _release(c)
  m.root.hide()
  trip={}
  return
 var parked=c.duty.state=="handling" and absf(c.vel)<.05
 var entry=_entry(g,c)
 if r.state=="ride":
  r.at=c.body.position
  if _show(g,r):
   Steps.place(g,m,c.art,c.art.to_local(entry),c.seat,g.RIDE_SCALE.auto,1.,false,dt,"auto",1.)
   g.inertia.apply_live(c.art,m,.7)
   g.rest_lap(m)
  if not parked or c.body.position.distance_squared_to(WEST)<25.:return
  # A busy lay-by can be skipped. Charge only for an agreed destination.
  if entry.distance_to(g.actor.position)<.81:return
  if c.body.position.distance_to(t.at)>3.:
   t.fare=0
   t.place=c.duty.bay.title
  _next("exit")
 c.hold=maxf(c.hold,.55)
 if r.state=="approach":
  if _walk(g,r,entry,dt):_next("quote")
  return
 if r.state=="quote":
  if _show(g,r):
   var toward=c.body.position-r.at
   m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-toward.x,-toward.z),dt*4.7)
   g.pose(m,dt,0.)
   c.head.rotation.y=1.03
   if t.time<1.2:Gestures.hand_wave(m,t.time/1.2)
   else:
    m.fore[0].rotation.x+=1.12+.21*sin(t.time*3.4)
    m.arms[0].rotation.x+=.47
  if t.time<4.2:return
  t.fare=1 if t.counter or not g.raining else 2
  # The quoted destination stays on this lane even at branch points.
  c.duty.change={}
  c.duty.then=t.place
  m.pedestrian=false
  _next("board")
  return
 if r.state=="pay":
  if _show(g,r):
   g.pose(m,dt,0.)
   g.reach_hand(m,1,r.at.lerp(c.body.position,.37)+U*.96,true)
  if t.time<1.3:return
  r.cash-=t.fare
  income+=t.fare
  c.stand_income=c.get("stand_income",0)+t.fare
  receipt=("%s paid %s Rs %d at %s."%[r.who,c.driver,t.fare,t.place]) if t.fare else (r.who+" got off at "+t.place+". No fare charged.")
  _release(c)
  r.goal=_ground(g,r.at-c.body.global_basis.z*6.5+c.body.global_basis.x*.49)
  r.state="away"
  trip={}
  return
 var leaving=r.state=="exit"
 var u=clampf(t.time/TRANSFER,0.,1.)
 r.at=entry
 if _show(g,r):
  Steps.place(g,m,c.art,c.art.to_local(entry),c.seat,g.RIDE_SCALE.auto,1.-u if leaving else u,leaving,dt,"auto",1.)
 if u<1.:return
 if leaving:
  m.pedestrian=true
  m.root.scale=Vector3.ONE*m.profile.height/178.
  _next("pay")
 else:
  c.hold=0.
  _next("ride")

func tick(g,dt):
 clock+=dt
 open=g.mins>=435. and g.mins<1110.
 if not trip.is_empty():_move(g,dt)
 # A passenger leaving on foot no longer owns the stand. Keep them in
 # view if the player stays to watch the next fare at the destination.
 for r in arrivals:
  if r.state!="away" or not _walk(g,r,r.goal,dt):continue
  if r.m.root.visible and g.cam.is_position_in_frustum(r.at+U):
   r.m.head.rotation.y+=sin(clock)*.36
  else:
   r.m.root.hide()
   r.state="done"
 if not open:
  for r in line:
   r.m.root.hide()
   r.state="done"
  line.clear()
  return
 if day!=g.day and trip.is_empty():
  line.clear()
  _morning(g)
 if line.is_empty():return
 _queue(g,dt)
 scan-=dt
 if scan<=0. and trip.is_empty():
  scan=.18
  var c=_cab(g)
  if c and _entry(g,c).distance_to(g.actor.position)>.77:_book(g,c)

func _can_ask(g):
 return not trip.is_empty() and trip.r.state=="quote" and not trip.counter and g.pos.distance_to(trip.r.at)<3.9

func _counter(g):
 if not _can_ask(g):return
 trip.counter=true
 g.message(trip.cab.driver+"   ·   All right, one rupee to "+trip.place+".",4.)

func _near_cab(g):
 if not open or g.mode!="foot" or g.hailed or g.pos.distance_squared_to(WEST)>11.:return null
 var c=_cab(g)
 return c if c and g.near_door(c,g.pos) else null

func _quote(g,c,stop):
 if c!=_near_cab(g):return
 g.menu(c.driver+"   ·   "+stop.title+"\nTwo rupees. What do you say?",[
  ["Offer the local rate   ·   Rs 1",_ride.bind(g,c,stop,1)],
  ["Agree to Rs 2",_ride.bind(g,c,stop,2)],
  ["Leave",g.stay]])

func _ride(g,c,stop,fare):
 if c!=_near_cab(g):return
 if g.cash<fare:
  g.message("You need Rs %d for this journey."%fare)
  return
 # Keep the chosen drop-off on the same lane and leave normal hail
 # prices untouched. The meter carries the agreed minimum on this ride.
 c.duty.change={}
 g.hailed=c
 var usual=c.fare
 c.fare=fare
 g.take_lift(false,stop)
 c.fare=usual
 if g.ride==c:g.hire_meter.fare=fare

func prompt(g):
 if g.mode!="foot" or g.hailed or g.in_house or not g.board.is_empty():return false
 if _near_cab(g):
  g.active="Auto stand"
  g.prompt="Agree an auto fare"
  return true
 if g.pos.distance_squared_to(post)>4. and not _can_ask(g):
  if line.is_empty() or line[0].at.distance_squared_to(g.pos)>3.:return false
 g.active="Auto stand"
 g.prompt="Ask for the local fare" if _can_ask(g) else "West Bazaar auto stand"
 return true

func notebook(g):
 var rows=[]
 var note="7:15 am – 6:30 pm   ·   %d waiting"%line.size() if open else "Opens at 7:15 am"
 var c=_near_cab(g)
 if c:
  note=c.driver+"   ·   Where are you going?"
  for stop in g.traffic_brain.kerb.destinations(g,c):
   if stop.gap<1000.:rows.append([stop.title+"   ·   %d m"%ceili(stop.gap),_quote.bind(g,c,stop)])
  if rows.is_empty():note="No clear stop ahead. Try the next auto."
  rows.append(["Talk to the driver",g.talk_driver.bind(c)])
  rows.append(["Leave",g.stay])
  g.menu("West Bazaar   ·   Auto stand\n"+note,rows)
  return
 elif _can_ask(g):
  note=trip.cab.driver+" asks Rs 2 to "+trip.place+" for "+trip.r.who+"."
  rows.append(["Ask for the local rate   ·   Rs 1",_counter.bind(g)])
 elif not trip.is_empty():
  note+="\n"+trip.r.who+"   ·   "+trip.cab.driver+" to "+trip.place
 elif receipt!="":note+="\n"+receipt
 rows.append(["Mark West Bazaar stand",g.stalls.pin.bind(g,post,"West Bazaar auto stand")])
 if not trip.is_empty() and trip.r.state in ["board","ride","exit"]:
  rows.append(["Follow "+trip.cab.driver+"’s auto",g.stalls.pin.bind(g,trip.cab.body,"Auto to "+trip.place)])
 rows.append(["Leave",g.stay])
 g.menu("West Bazaar   ·   Auto stand\n"+note,rows)
