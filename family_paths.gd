extends RefCounted
# Plan the outward walk once. Returning residents follow the same measured
# bends backwards, including each house's own steps and surveyed footpath.
const Post=preload("res://post_visits.gd")
const Places=preload("res://places.gd")
const U=Vector3.UP
const STORES={
 "മലഞ്ചരക്ക്":["Hill Produce","Fruit picker"],"പലചരക്കുകട":["Provision Store","Grocer"],
 "ചന്ത":["Market","Market assistant"],"കയർ സംഘം":["Coir Society","Coir worker"],
 "സൈക്കിൾ വർക്സ്":["Cycle Works","Mechanic"],"അരിമിൽ":["Rice Mill","Mill worker"],
 "ബേക്കറി":["Bakery","Market assistant"],"എസ്റ്റേറ്റ് ഓഫീസ്":["Estate Office","Office clerk"],
 "മരുന്നുകട":["Dispensary","Market assistant"],"പള്ളി സ്റ്റോർ":["Parish Stores","Grocer"],
 "ചായക്കട":["Tea Shop","Tea shop helper"],"ടൗൺ ഹാൾ":["Town Hall","Office clerk"],
 "സ്റ്റേഷനറി":["Stationery","Market assistant"],"ചായയും പലഹാരവും":["Tea Shop","Tea shop helper"]}
const SHOPS=["Grocer","Market assistant","Fish seller","Tailor","Market assistant","Market assistant","Market assistant","Mechanic"]
var gates={}
var homes={}
var jobs={}
var junctions=[]
var trees={}
var stops=[]
var reserved={}
var districts={}
var pickups={}
var probe=PhysicsShapeQueryParameters3D.new()

static func _flat(p):
 return Vector2(p.x,p.z)

static func _point(g,v):
 var y=g.tyre_height(v.x,v.y) if absf(v.x)>80. or absf(v.y)>80. else g.surface_height(v.x,v.y)
 return Vector3(v.x,y+.01,v.y)

# Streets 0–4 run east/west and 5–9 run north/south. Index 2 on
# either axis is the old village. Only horizontal streets have bridges.
static func _road(g,p):
 var road=0
 var best=INF
 for i in 5:
  var dz=absf(p.y-g.road_z(i,p.x))
  if dz<best:
   best=dz
   road=i
  var dx=absf(p.x-g.road_x(i,p.y))
  if dx<best:
   best=dx
   road=i+5
 return road

static func _offset(g,r,p):
 return p.y-g.road_z(r,p.x) if r<5 else p.x-g.road_x(r-5,p.y)

static func _lane(g,r,t,side):
 # The margin stays inside the bridge parapets, utility poles and bus
 # shelters. Tight bends at the school stop have a wider walking margin.
 var width=3.18
 if r==7 and side>0.:width-=.38*(1.-smoothstep(4.5,7.,absf(t+21.5)))
 if r==7 and side<0.:
  width+=1.18*(1.-smoothstep(2.8,5.35,absf(t+24.)))
 return Vector2(t,g.road_z(r,t)+side*width) if r<5 else Vector2(g.road_x(r-5,t)+side*width,t)

func setup(g):
 gates.clear()
 homes.clear()
 jobs.clear()
 junctions.clear()
 trees.clear()
 stops.clear()
 reserved.clear()
 districts.clear()
 pickups.clear()
 probe.collision_mask=1
 probe.shape=BoxShape3D.new()
 probe.exclude=[g.floor_forms.get_rid()]
 for i in 5:
  for j in 5:junctions.append(g.junction(i,j))
 for row in g.gates.all:gates[_flat(row.plot.center)]=row
 var regional=[]
 for f in g.frontages:
  if f.kind=="house":
   homes[_flat(f.center)]=f
   if f.get("regional",false):
    regional.append(f)
 regional.sort_custom(func(a,b):return a.center.distance_squared_to(g.school.ENTRANCE)<b.center.distance_squared_to(g.school.ENTRANCE))
 for f in regional:
  var id=_area(f.walk[-1])
  if not districts.has(id):districts[id]=[]
  districts[id].append(f)
 # Several jobs in each district are tied to the shop's real sign and
 # footpath. Share out the vacancies once in stable lot order.
 for f in g.frontages:
  if f.kind!="shop":continue
  var ordered=regional.filter(func(site):return f.center.distance_squared_to(site.center)<160.*160.)
  ordered.sort_custom(func(a,b):return f.center.distance_squared_to(a.center)<f.center.distance_squared_to(b.center))
  var n=0
  for site in ordered:
   var key=_flat(site.center)
   if jobs.has(key):continue
   var desc=STORES.get(f.caption,["Market","Market assistant"])
   var to=f.entry+U.cross(f.forward)*[-2.65,-1.32,1.32,2.65][n]
   var lane=Array(f.walk)
   lane.reverse()
   lane.append(_flat(to))
   jobs[key]=[lane,Places.nearest(g,_flat(f.center))+" "+desc[0],desc[1],_flat(f.center-to)]
   n+=1
   if n==4:break
 var service=g.traffic_brain.service12
 for i in service.posts.size():
  var pole=_flat(service.posts[i])
  stops.append([pole,service.name_of(i),_road(g,pole)])
 var queues={}
 for f in regional:
  var start=f.walk[-1]
  pickups[start]=_pickup(g,start,queues)
 # Link a farmer to an actual tree on a nearby verge. Never spawn a
 # second grove or attach one more node to the existing instanced trees.
 var orchards=g.get_node("Outlying villages").get_meta("orchards")
 for kind in orchards:
  for v in orchards[kind]:
   var cell=_area(v)
   if not trees.has(cell):trees[cell]=[]
   trees[cell].append([v,kind])

func _local(g,h,slot):
 # Each counter and each end of a bund has a separate place to work.
 var index=[4,5,6,8,9,10,11,12,13,14,15,16,17].find(h.index)
 var role=posmod(index*7+slot*13,26)
 if role<8:
  var key=g.bazaar.ROW.keys()[role]
  var row=g.bazaar.ROW[key]
  var x=row[2]+1.24
  return [[Vector2(-64.,-7.8),Vector2(-64.,5.5),Vector2(x,5.5),Vector2(x,6.9)],row[0],SHOPS[role],Vector2.DOWN]
 if role<18:
  var north=role<13
  var beds=preload("res://paddy_beds.gd")
  var z=beds.work_z(north)
  var station=Vector2(beds.WORK_X[(role-8)%beds.WORK_X.size()],z)
  return [[Vector2(g.road(z)+3.18,z),station],"Kadavu north paddy" if north else "Kadavu south paddy","Field worker",Vector2.DOWN if north else Vector2.UP]
 if role<21:
  h.family[slot].post_station=role-18
  return Post.route(role-18)
 if role<24:
  var x=6.+(role-21)*1.52
  return [[Vector2(x,-14.15),Vector2(x,-17.22)],"Kadavu stores","Grocer",Vector2.UP]
 var z=4.5+(role-24)*1.5
 return [[Vector2(g.road(z)-3.18,z),Vector2(-4.62,z)],"Rajan’s chayakada","Tea shop helper",Vector2.LEFT]

func _pickup(g,start,queues):
 var name=Places.nearest(g,start)
 var r=_road(g,start)
 var winner=null
 var best=150.*150.
 for row in stops:
  var d=start.distance_squared_to(row[0])
  if d<best and row[2]==r:
   best=d
   winner=row

 # Away from the through service use a shared roadside pick-up, on
 # the home side of the lane, without routing across open water.
 var t=start[int(r>=5)]
 var target=roundf(t/80.)*80.
 if absf(target-t)<12.:target+=22.
 var side=signf(_offset(g,r,start))
 name+=" school pick-up"
 if winner:
  side=signf(_offset(g,r,winner[0]))
  target=winner[0][int(r>=5)]-1.65
  name=winner[1]+" stop"
 var key=Vector3(r,side,target)
 var rank=queues.get(key,0)
 queues[key]=rank+1
 var result=[]
 for k in 2:
  var stop=_lane(g,r,target-(rank*2+k)*.82,side)
  result.append([[stop],name,"Pupil",(Vector2.DOWN if r<5 else Vector2.RIGHT)*side])
 return result

# Bound the assignment work by sector. Determine who tends which trees
# in lot order, never in player visit order. A player starting in another
# town must see exactly the same workplace after a save and reload.
static func _area(p):
 return Vector2i((p/256.).round())

func _assignment(g,start,center,slot):
 var id=_area(start)
 var batch=districts[id]
 var key=Vector3(center.x,slot,center.y)
 while not jobs.has(key):
  var f=batch.pop_front()
  var here=_flat(f.center)
  for k in 2:
   if k==0 and jobs.has(here):continue
   var job=_grove(g,f.walk[-1],k,id)
   if job.is_empty():
    var r=_road(g,f.walk[-1])
    var t=f.walk[-1][int(r>=5)]+(31. if k==0 else -28.)
    var side=signf(_offset(g,r,f.walk[-1]))
    var p=_lane(g,r,t,side)
    job=[[p],Places.nearest(g,f.walk[-1])+" road","Road worker",Vector2.UP]
   jobs[Vector3(here.x,k,here.y)]=job
 return jobs[key]

func _grove(g,start,slot,id):
 var candidates=[]
 for row in trees.get(id,[]):
  if reserved.has(row[0]):continue
  var cost=start.distance_squared_to(row[0])
  if cost<121. or cost>16384.:continue
  if (row[1]=="palm")==(slot==0):cost*=.64
  candidates.append([cost,row])
 candidates.sort_custom(func(a,b):return a[0]<b[0])
 var state=g.get_world_3d().direct_space_state
 for item in candidates:
  var v=item[1][0]
  var r=_road(g,v)
  var side=_offset(g,r,v)
  if absf(side)>21.:continue
  var a=_lane(g,r,v[int(r>=5)],signf(side))
  var b=v.move_toward(a,1.03)
  var base=_point(g,a)
  var tip=_point(g,b)
  if absf(tip.y-base.y)>.34*a.distance_to(b):continue
  probe.transform.origin=(base+tip)*.5+U*.91
  probe.shape.size=(tip-base).abs()+Vector3(.62,1.44,.62)
  if not state.intersect_shape(probe,1).is_empty():continue
  reserved[v]=true
  var fruit=item[1][1]
  var job={"palm":"Coconut farmer","tree":"Fruit picker","banana":"Plantain grower"}[fruit]
  var place={"palm":"coconut grove","tree":"jackfruit grove","banana":"plantain patch"}[fruit]
  return [[a,b],Places.nearest(g,v)+" "+place,job,v-b]
 return []

func _line(g,trail,r,from,to,side):
 var axis=int(r>=5)
 var length=absf(to[axis]-from[axis])
 var count=maxi(1,ceili(length/1.85))
 for i in count+1:
  var t=lerpf(from[axis],to[axis],float(i)/count)
  trail.append(_lane(g,r,t,side))

func _join(g,trail,end):
 var start=trail.back()
 var r=_road(g,start)
 var s=_road(g,end)
 var side=signf(_offset(g,r,start))
 var target=signf(_offset(g,s,end))
 if r==s:
  _line(g,trail,r,start,end,side)
 elif (r<5)!=(s<5):
  var turn=junctions[(maxi(r,s)-5)*5+mini(r,s)]
  _line(g,trail,r,start,turn,side)
  _line(g,trail,s,turn,end,target)
 else:
  var best=INF
  var cross=0
  var a
  var b
  for i in 5:
   var p=junctions[i*5+r if r<5 else (r-5)*5+i]
   var q=junctions[i*5+s if r<5 else (s-5)*5+i]
   var d=start.distance_to(p)+p.distance_to(q)+q.distance_to(end)
   if d>=best:continue
   best=d
   cross=i+5 if r<5 else i
   a=p
   b=q
  _line(g,trail,r,start,a,side)
  _line(g,trail,cross,a,b,1.)
  _line(g,trail,s,b,end,target)

func route(g,h,kind:String,slot:int,platform=null)->Dictionary:
 slot=posmod(slot,2)
 var center=_flat(h.frame.origin)
 var f=homes[center]
 var gate=gates[center]
 var start=f.walk[-1]
 var dest
 if platform!=null:dest=[[_flat(platform)],"Bus stop","Shopper",Vector2.LEFT]
 elif kind=="school":
  dest=[[Vector2(-3.18,-42.3),_flat(g.school.ENTRANCE)],"Kadavu Primary School","Pupil",Vector2.LEFT]
 elif kind=="bus":dest=pickups[start][slot]
 elif kind=="work" and h.family[slot].has("sand_dest"):dest=h.family[slot].sand_dest
 elif h.family[slot].has("work_site"):
  # Work across the counter from the existing staff at these two stalls.
  var key=h.family[slot].work_site
  var row=g.bazaar.ROW[key]
  var x=row[2]-1.24
  dest=[[Vector2(-64.,-7.8),Vector2(-64.,5.5),Vector2(x,5.5),Vector2(x,6.9)],row[0],"Market assistant" if key=="produce" else "Tailor",Vector2.DOWN]
 elif not f.get("regional",false):dest=_local(g,h,slot)
 elif slot==0 and jobs.has(center):dest=jobs[center]
 else:dest=_assignment(g,start,center,slot)
 var trail=Array(f.walk)
 _join(g,trail,dest[0][0])
 trail.append_array(dest[0])
 var points=[h.frame*Vector3(0.,.35,2.565)]
 var regional=f.get("regional",false)
 var forward=f.forward
 var edge=f.center+forward*(3.195 if regional else 3.4)+U*(.595 if regional else .35)
 points.append(edge)
 var bottom=f.center+forward*(minf(gate.plot.d-.1,4.85) if regional else 4.34)
 points.append(_point(g,_flat(bottom)))
 points.append(_point(g,_flat(gate.plot.gate)))
 for v in trail:
  var from=_flat(points.back())
  var gap=.75 if from.x>41. and from.x<56. and from.y< -14. and from.y> -38. else 2.
  # The lane dips into the East Bank landing and immediately climbs
  # back to the house steps. A two-metre chord cuts through the slope.
  if absf(from.x-43.35)<.1 and absf(v.x-43.35)<.1 and minf(from.y,v.y)<16. and maxf(from.y,v.y)>11.:gap=.5
  var n=ceili(from.distance_to(v)/gap)
  for j in range(1,n+1):
   var point=_point(g,from.lerp(v,float(j)/n))
   if point.distance_to(points.back())>.025:points.append(point)
 if kind=="school":points[-1]=g.school.ENTRANCE
 var distances=PackedFloat32Array([0.])
 for i in range(1,points.size()):distances.append(distances[-1]+points[i-1].distance_to(points[i]))
 var face=dest[3]
 return {"points":points,"distances":distances,"length":distances[-1],"place":dest[1],"job":dest[2],"gate":gate,"facing":atan2(-face.x,-face.y)}
