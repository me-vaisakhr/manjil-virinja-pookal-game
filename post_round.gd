extends RefCounted

# The daily rounds share one clock with the counter and the save file. Stops
# are indexed by household identity, never by a pooled body or display name.
const Carrier=preload("res://post_carrier.gd")
const DEPARTURES=[600,930]
const STEP=preload("res://atmosphere.gd").STEP
const PACE=1.37
const BEFORE=1.08
const AFTER=.46
const U=Vector3.UP
var addresses=[]
var legs=[]
var office=Vector3(48.,0.,-22.81)
var position=office
var status="At the post office"
var out=false
var walking=false
var m={}
var carrier=Carrier.new()
var last=-1.
var end=0.

static func _floor(g,p):
 return Vector3(p.x,g.surface_height(p.x,p.y)+.012,p.y)

func _leg(g,via,stop):
 var here=office if legs.is_empty() else legs.back().points[-1]
 var points=PackedVector3Array([here])
 var lengths=PackedFloat32Array([0.])
 for to in via:
  var start=Vector2(here.x,here.z)
  var n=ceili(start.distance_to(to)/.34)
  for j in n:
   var point=_floor(g,start.lerp(to,(j+1.)/n))
   lengths.append(lengths[-1]+point.distance_to(here))
   points.append(point)
   here=point
 var arrive=end+STEP*lengths[-1]/PACE
 if stop:
  # A whole minute is printed on the receipt. Pace the walk so the
  # envelope enters the slot at that minute, even on a fast clock.
  stop.offset=roundi(arrive+BEFORE)
  arrive=stop.offset-BEFORE
  addresses.append(stop)
 legs.append({"points":points,"lengths":lengths,"start":end,"arrive":arrive,"stop":stop,
  "speed":STEP*lengths[-1]/(arrive-end)})
 end=stop.offset+AFTER if stop else arrive

func _visit(g,index,side,place,via):
 var h=g.households.houses.filter(func(item):return item.index==index)[0]
 var anchor=h.frame.origin
 var plot=g.households.paths.gates[Vector2(anchor.x,anchor.z)].plot
 var post=plot.gate+plot.right*(side*plot.half)
 var stand=post+plot.front*.79
 var p=Vector2(stand.x,stand.z)
 var point=_floor(g,p)
 var a=h.family[0]
 var stop={"id":a.id,"who":a.who,"place":place,"point":point,
  "yaw":atan2(plot.front.x,plot.front.z),"offset":0}
 via.append(p)
 _leg(g,via,stop)

func setup(g):
 if legs:return
 office=_floor(g,Vector2(office.x,office.z))
 position=office
 # Take the footpaths around the back of the office, then cross east of
 # the bridge. Stay on the bank side of each wall, even with closed gates.
 _visit(g,16,1.,"Post Road",[Vector2(51.7,-22.81),Vector2(51.7,-31.8),Vector2(49.6,-34.8),Vector2(45.6,-35.1)])
 _visit(g,17,-1.,"North Lane",[Vector2(46.,-35.),Vector2(49.6,-34.8),Vector2(52.,-31.8),Vector2(57.4,-31.9)])
 _visit(g,4,-1.,"Bridge Road",[Vector2(57.4,-31.4),Vector2(55.,-30.),Vector2(54.5,-20.),Vector2(53.6,-15.1),
  Vector2(51.5,-14.3),Vector2(46.7,-14.25),Vector2(46.7,-7.9),Vector2(43.35,-7.7),Vector2(43.35,-1.35)])
 _visit(g,8,1.,"East Jetty",[Vector2(43.35,.2),Vector2(43.35,14.)])
 _visit(g,14,-1.,"Paddy Bend",[Vector2(43.35,17.),Vector2(43.35,24.),Vector2(44.6,26.)])
 _leg(g,[Vector2(44.6,26.),Vector2(43.35,24.),Vector2(43.35,-7.7),Vector2(46.7,-7.9),Vector2(46.7,-14.25),
  Vector2(48.,-17.),Vector2(48.,office.z)],{})
 carrier.letter_boxes(g,addresses)

func eta(id:String,day:int,minute:float)->int:
 for stop in addresses:
  if stop.id!=id:continue
  for start in DEPARTURES:
   if minute<start:return day*1440+start+stop.offset
  return (day+1)*1440+DEPARTURES[0]+stop.offset
 return -1

func start_at(id:String,due:int)->int:
 for stop in addresses:
  if stop.id==id:return due-stop.offset
 return -1

func _sample(g,t,dt,jump):
 var leg=legs[0]
 for next in legs:
  if next.start<=t:leg=next
  else:break
 var stop=leg.stop
 walking=t<leg.arrive
 var yaw
 var seconds=0.
 if walking:
  var d=leg.lengths[-1]*inverse_lerp(leg.start,leg.arrive,t)
  var j=clampi(leg.lengths.bsearch(d),1,leg.lengths.size()-1)
  var delta=leg.points[j]-leg.points[j-1]
  position=leg.points[j-1].lerp(leg.points[j],inverse_lerp(leg.lengths[j-1],leg.lengths[j],d))
  yaw=atan2(-delta.x,-delta.z)
  status="Walking to "+stop.who+"’s gate" if stop else "Returning to the post office"
 else:
  position=stop.point
  seconds=(t-stop.offset)/STEP
  yaw=stop.yaw
  status="Delivering to "+stop.who
 if g.actor.position.distance_squared_to(position)>48.*48.:
  if m and m.root.visible:m.root.hide()
  return
 if m.is_empty():m=carrier.build(g)
 if jump or not m.root.visible:
  m.root.rotation.y=yaw
  m.grounded=[null,null]
 else:m.root.rotation.y=rotate_toward(m.root.rotation.y,yaw,dt*7.2)
 m.root.position=position
 m.root.show()
 carrier.pose(g,m,dt,leg.speed if walking else 0.,seconds)

func tick(g,dt):
 if legs.is_empty():return
 var now=g.day*1440+g.mins
 var jump=last<0. or now<last or now-last>1.
 var previous=last
 last=now
 var start=DEPARTURES[1] if g.mins>=DEPARTURES[1] else DEPARTURES[0]
 var t=g.mins-start
 out=t>=0. and t<end
 if out:_sample(g,t,dt,jump)
 else:
  position=office
  status="At the post office" if g.mins>=540. and g.mins<1020. else "Off duty"
  walking=false
  if m and m.root.visible:m.root.hide()
 # Settle crossed deadlines after placing the envelope. Save loading and
 # multi-day skips must also catch the mail from earlier rounds.
 if jump or out:
  for stop in addresses:
   if jump or (previous<g.day*1440+start+stop.offset and t>=stop.offset):
    g.post.deliver(g,stop.id)

func after_space():
 if out and not walking and m and m.root.visible:carrier.after_space(m,position)
