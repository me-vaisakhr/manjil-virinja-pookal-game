extends RefCounted
# The Kallumala – Vettukad bus is a through service. The outward and return have separate
# kerbs, linked by one-way district runs around the two termini.
const Places=preload("res://places.gd")
const Roads=preload("res://circuits.gd")
const U=Vector3.UP
const TURNS=[Vector2i(2,0),Vector2i(0,0),Vector2i(0,1),Vector2i(2,1),
 Vector2i(2,4),Vector2i(3,4),Vector2i(3,3),Vector2i(2,3)]
# Keep the original IDs of the six village platforms for passengers & saves.
const Courts=preload("res://courts.gd")
const CALLS=[[2,2],[2,2],[2,2],[2,1],[2,1],[2,2],[2,2],[2,2],[2,3],[2,3],
 [2,0],[1,0],[0,0],[0,1],[1,1],[2,4],[3,4],[3,3],[2,1],[0,0],[1,1],[0,1],[2,3],[3,4],[3,3],[2,0],[2,1]]
const TOWN={0:"Kadavu South",1:"Kadavu Junction",2:"Kadavu School",5:"Kadavu School",6:"Kadavu Junction",7:"Kadavu South"}
const LEGS=[7,7,7,7,3,3,3,3,3,7,7,0,0,1,2,3,4,5,7,0,2,1,7,4,5,0,2]
const ORDER=[0,1,2,18,3,10,25,11,19,12,21,13,20,14,26,4,5,6,7,8,15,23,16,24,17,9,22]
# Stop 0 was centred in the opening of the home compound at z=23.
# Both legs now call on the unobstructed stretch between the palms.
# The coach and the bench share an anchor. Place the new pole off the
# seat centre so neither the seated player nor the rear door clips it.
const SOUTH_Z=35.
const BENCHES=[SOUTH_Z,-5.5,-34.]
static func village_route():
 return [Vector3(-1.46,0,SOUTH_Z),Vector3(-1.46,0,-2.5),Vector3(-1.46,0,-34),
  Vector3(-1.46,0,-40),Vector3(1.46,0,-40),Vector3(1.46,0,-34),
  Vector3(1.46,0,-2.5),Vector3(1.46,0,SOUTH_Z),Vector3(1.46,0,33),Vector3(-1.46,0,33)]
static func pole(g,id):
 var z=BENCHES[id]+(1.04 if id==0 else 0.)
 var x=g.road(z)-3.59
 return Vector3(x,g.height_at(x,z),z)
static func bench(g,id):
 var z=BENCHES[id]
 var x=g.road(z)-4.48
 return Vector3(x,g.height_at(x,z),z)

var order=ORDER
var course=[]
var path=Curve3D.new()
var stops=[]
var posts=[]
var wait_for=-1

func name_of(idx:int):
 if idx>=Courts.START and idx<CALLS.size():return Courts.SITES[idx-Courts.START][2]
 if TOWN.has(idx):return TOWN[idx]
 if idx<0 or idx>=CALLS.size():return "Kadavu"
 return Places.name_at(CALLS[idx][0],CALLS[idx][1])
func next_stop(g):
 return ORDER[(ORDER.find(g.stop_idx)+1)%ORDER.size()]
func label(g):return name_of(next_stop(g))
func towards(idx):
 var i=ORDER.find(idx)
 return name_of(12 if i<ORDER.find(12) or i>=ORDER.find(17) else 17)
func board(g):return towards(g.stop_idx)
func details(g):
 var i=ORDER.find(g.stop_idx)
 return "Jose    ·    Next stops    "+label(g)+"   /   "+name_of(ORDER[(i+2)%ORDER.size()])+"   /   "+name_of(ORDER[(i+3)%ORDER.size()])
func yaw(i):return atan2(-course[i].x,-course[i].z)
func forward(i):return course[i]
func nearest(g,p):
 var by_distance=ORDER.duplicate()
 by_distance.sort_custom(func(a,b):return g.route[a].distance_squared_to(p)<g.route[b].distance_squared_to(p))
 return by_distance

func _add(g,p):
 path.add_point(Vector3(p.x,g.tyre_height(p.x,p.y)+.034,p.y))

# At the narrow school frontage, use the local carriageway offsets shared
# with the goods vehicles. Outside Kadavu follow the normal to each bend.
func _lane(g,across,line,t,dir,margin):
 var lane=Roads._lane(g,across,line,t,dir,margin)
 if across or line!=2 or absf(t)>64.:return lane
 var curve=(g.road(t-6.)+g.road(t)+g.road(t+6.))/3.
 var before=smoothstep(14.,25.,t)*(1.-smoothstep(35.,43.,t))
 var offset=1.94 if dir<0. else 1.66
 if t<0.:
  before=smoothstep(12.,22.,-t)*(1.-smoothstep(32.,44.,-t))
  offset=2.18-.50*smoothstep(30.,41.,-t) if dir<0. else 1.06+.53*smoothstep(30.,40.,-t)
 var village=lerpf(g.road(t)+dir*1.46,curve+dir*offset,before)
 return Vector2(village,t).lerp(lane,smoothstep(40.,64.,absf(t)))

func build(g):
 path.bake_interval=.34
 var cuts=[]
 var widths=[]
 var legs=[]
 var marks={}
 for i in TURNS.size():
  var n=TURNS[i]
  var centre=g.junction(n.x,n.y)
  var tangents=[]
  for delta in [n-TURNS[i-1],TURNS[(i+1)%TURNS.size()]-n]:
   if delta.x!=0:tangents.append(Vector2(1.,g.road_z(n.y,centre.x+.5)-g.road_z(n.y,centre.x-.5))*signf(delta.x))
   else:tangents.append(Vector2(g.road_x(n.x,centre.y+.5)-g.road_x(n.x,centre.y-.5),1.)*signf(delta.y))
  var angle=tangents[0].angle_to(tangents[1])
  # The inside turn starts closer to the crown. Long wheelbase coaches
  # need at least eight metres of rear-axle radius through the junction.
  var width=.36 if angle<0. else 1.66
  var cut=(9.05-width*signf(angle))*tan(absf(angle)*.5)
  cuts.append(Vector2(cut/tangents[0].length(),cut/tangents[1].length()))
  widths.append(width)
 for i in TURNS.size():
  var n=TURNS[i]
  var j=(i+1)%TURNS.size()
  var m=TURNS[j]
  var start=g.junction(n.x,n.y)
  var end=g.junction(m.x,m.y)
  var across=n.y==m.y
  var line=n.y if across else n.x
  var a=start.x if across else start.y
  var b=end.x if across else end.y
  var dir=signf(b-a)
  a+=dir*cuts[i].y
  b-=dir*cuts[j].x
  var count=ceili(absf(b-a)*2.)
  var lane=PackedVector2Array()
  for k in count+1:
   var t=lerpf(a,b,float(k)/count)
   var w=1.68+(widths[i]-1.68)*(1.-smoothstep(0.,19.,absf(t-a)))+(widths[j]-1.68)*(1.-smoothstep(0.,19.,absf(t-b)))
   lane.append(_lane(g,across,line,t,dir,w))
  for id in CALLS.size():
   if LEGS[id]!=i:continue
   var hub=g.junction(CALLS[id][0],CALLS[id][1])
   var along=hub.x if across else hub.y
   # Keep stopped traffic and stepping riders outside the crossroads.
   var t=g.route[id].z if TOWN.has(id) else along+dir*(32. if id in [4,9] else -32.)
   if id>=Courts.START:t=Courts.SITES[id-Courts.START][1]
   marks[id]=lane[clampi(roundi((t-a)/(b-a)*count),0,count)]
  legs.append(lane)
 for i in legs.size():
  var lane=legs[i]
  var after=legs[(i+1)%legs.size()]
  for p in lane:_add(g,p)
  # Match the actual tangents of the two curved approaches using a
  # circular cubic, with the handle lengths corrected for skew.
  var a=lane[-1]
  var b=after[0]
  var f=(a-lane[-2]).normalized()
  var h=(after[1]-b).normalized()
  var angle=absf(f.angle_to(h))
  var gain=4.*tan(angle*.25)/(3.*tan(angle*.5))
  var c=a+f*((b-a).cross(h)/f.cross(h))*gain
  var d=b-h*(f.cross(b-a)/f.cross(h))*gain
  for k in range(1,49):_add(g,a.bezier_interpolate(c,d,b,k/49.))
 path.add_point(path.get_point_position(0))
 g.route.resize(CALLS.size())
 for id in CALLS.size():
  var p=marks[id]
  var wish=Vector3(p.x,g.tyre_height(p.x,p.y)+.034,p.y)
  if TOWN.has(id):wish=g.route[id]
  var dist=path.get_closest_offset(wish)
  stops.append(dist)
  var f=path.sample_baked(dist+.7)-path.sample_baked(dist-.7)
  f.y=0.
  course.append(f.normalized())
  if not TOWN.has(id) or id in [0,7]:g.route[id]=path.sample_baked(dist)
 return path

# Offset the stop pole from the rear gate; the shelter is never an exit point.
func kerb(g,i,along=0.,side=2.52):
 var p=g.route[i]+forward(i)*along+U.cross(forward(i))*side
 p.y=g.surface_height(p.x,p.z)+.02
 return p

func _paint(c,at,right,up,col):
 c.face(at-right-up,at+right-up,at+right+up,at-right+up,col)

func signs(g):
 var c=preload("res://craft.gd").new()
 for id in CALLS.size():
  var p=kerb(g,id,.42,3.12)
  if id in [0,1,2]:
   # Share the village bench's existing pole.
   p=pole(g,id)
  else:
   c.box(p+U*1.04,Vector3(.102,2.32,.102),Color("67432c"))
  posts.append(p)
  var ang=atan2(-forward(id).x,-forward(id).z)+PI*.5
  var rot=Basis(U,ang)
  var center=p+U*(1.91 if id<3 else 2.41)
  var place=Places.MALAYALAM[CALLS[id][1]][CALLS[id][0]]
  if id>=Courts.START:place=Courts.LOCAL[id-Courts.START]
  elif TOWN.has(id):place=["കടവ് തെക്ക്","കടവ് കവല","കടവ് സ്കൂൾ"][id if id<3 else 7-id]
  # Painted timber, thin oxide border and full-width place lettering.
  c.box(center,Vector3(2.36,.54,.12),Color("723427"),rot)
  var crest=center+U*.52
  c.box(crest,Vector3(1.68,.50,.12),Color("f1d095"),rot)
  for side in [-1.,1.]:
   var a=ang+(PI if side<0. else 0.)
   var face=Basis(U,a)
   # Paint both faces in the same world direction. The arrow should
   # still point along the coach's lane when read from across the road.
   var oxide=Color("9a3624")
   var paint=Color("ffedc4")
   var ink=crest+face.z*.069
   var x=forward(id)
   var y=U*side
   _paint(c,ink,x*.81,y*.22,oxide)
   var bus_word=g.text3(g,ink+face.z*.008,"BUS",.0065,a,paint)
   bus_word.visibility_range_end=44.
   var arrow=ink+face.z*.005+x*.58
   _paint(c,arrow-x*.10,x*.10,y*.036,paint)
   c.face(arrow-y*.128,arrow+x*.17,arrow+y*.128,arrow-y*.128,paint)
   var emblem=ink+face.z*.005-x*.56
   _paint(c,emblem,x*.15,y*.14,paint)
   for edge in [-1.,1.]:
    var body=emblem+face.z*.004
    _paint(c,body+x*.065*edge+U*.037,x*.053,y*.055,oxide)
    _paint(c,body+x*.096*edge-U*.086,x*.022,y*.017,oxide)
    _paint(c,emblem+x*.096*edge-U*.16,x*.026,y*.02,paint)
   c.box(center+face.z*.064,Vector3(2.29,.47,.012),Color("ebd29b"),face)
   var label=g.text3(g,center+face.z*.078,place,.003,a,Color("371d13"))
   Courts.lettering(label,place,2.12,.36)
   label.visibility_range_end=68.
  c.flush(g).visibility_range_end=92.

func prompt(g):
 if g.mode!="foot" or g.loan.coach or g.in_house or g.swimming.wet:return false
 for i in posts.size():
  if posts[i].distance_squared_to(g.pos)>2.2:continue
  if i==g.stop_idx and g.bus_wait>.6:
   g.prompt="Go to the "+("rear" if g.bus_entry(g.bus_art)<0. else "front")+" gate   ·   "+board(g)
   g.active="Platform"
   wait_for=i
   return true
  wait_for=i
  g.active="Platform"
  g.prompt="Bus to "+towards(i)+"   ·   See times"
  return true
 return false

func inspect(g):
 var i=wait_for
 if i<0:return
 if g.bus_wait>0. and g.stop_idx==i:
  g.message("Jose   ·   Come to the open gate for your ticket.",3.)
  return
 var elapsed=estimate(g,i)
 var mins=ceili(elapsed*g.atmosphere.STEP)
 var label0="Wait about %d game minutes"%mins if mins>1 else "Bus due shortly"
 var note="Bus to "+towards(i)+"   ·   ₹1   ·   Next stop after here is "+name_of(ORDER[(ORDER.find(i)+1)%ORDER.size()])+"."
 g.menu(name_of(i)+"   ·   Bus stop"+"\n"+note,[[label0,_wait.bind(g,i)],["Keep walking",g.stay]])

func estimate(g,i):
 var distance=fposmod(stops[i]-g.traffic_brain.coach.d,path.get_baked_length())
 var calls=posmod(ORDER.find(i)-ORDER.find(g.stop_idx)-1,ORDER.size())
 return distance/9.58+calls*8.9+g.bus_wait

func _wait(g,i):
 var brain=g.traffic_brain
 var here=brain.coach
 if g.loan.coach or g.bus.has_meta("clearing") or g.passengers.boarding(g.passengers.porter):
  g.message("The crew are busy. Check again in a moment.")
  return
 var distance=fposmod(stops[i]-here.d,path.get_baked_length())
 if distance<18. and next_stop(g)==i:
  g.message("The bus is approaching. Stand clear of the lane.",4.)
  return
 # Rest until the bus is in sight. The final approach remains ordinary
 # physics. Never place a bus in an occupied traffic gap.
 brain.observe(g,g.actor.position,false)
 var me=brain.by_body.get(g.bus)
 var gap=-1.
 if not me:return
 var test=here.duplicate(false)
 test.plan={}
 for offset in [16.,22.,28.,34.,40.]:
  if offset>=distance:break
  var at=brain.pose(test,stops[i]-offset)
  var center=Vector2(at.origin.x,at.origin.z)
  if brain.junctions.any(func(q):return q.distance_squared_to(center)<169.):continue
  var nearby=brain.neighbours_point(center,21.).filter(func(h):return h.body!=g.bus)
  if brain.conflict(me,at,nearby,1.25):continue
  gap=offset
  break
 if gap<0.:
  g.message("The approach is busy. Check the stop again shortly.")
  return
 var duration=maxf(.0,estimate(g,i)-gap/5.)
 g.households.travel.skip(g,here.d,distance-gap)
 g.households.commutes.skip(g,here.d,distance-gap)
 var rider=g.passengers.regular
 if rider and rider.state=="ride":
  var end=rider.get("alight",ORDER[(ORDER.find(rider.start)+1)%ORDER.size()])
  if fposmod(stops[end]-here.d,path.get_baked_length())<distance-gap:
   if rider.get("regional",false):
    rider.m.root.position=rider.work
    rider.state="done"
    rider.time=0.
   else:g.passengers.reset_one(rider)
   g.passengers.regular=null
 g.mins+=duration*g.atmosphere.STEP
 g.day+=floori(g.mins/1440.)
 g.mins=fposmod(g.mins,1440.)
 if g.tea:g.heat=maxf(0.,g.heat-duration)
 brain.reset(here)
 here.vel=0.
 here.d=fposmod(stops[i]-gap,path.get_baked_length())
 g.stop_idx=ORDER[ORDER.find(i)-1]
 g.passengers.last_stop=-1
 g.bus_speed=0.
 g.bus_door=0.
 g.bus_wait=0.
 g.bus_panel(g.bus_art,0.)
 g.bus.transform=brain.pose(here,here.d)
 g.bus_body.global_transform=g.bus.global_transform
 g.message("Bus to "+towards(i)+" approaching   ·   Meet Jose at the gate",5.)
