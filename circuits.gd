extends RefCounted
# The region uses the same driver, collision and passenger logic as Kadavu.
# Nodes are road indices (north/south, east/west), not world coordinates.
# Opposite directions have their own lane, measured normal to each bend.
const OFFSET=1.68
const CUT=6.4
const SPACING=1.25
const ROUTES=[
 ["Around the hill roads",[Vector2i(0,0),Vector2i(4,0),Vector2i(4,4),Vector2i(0,4)],[2,0,8,5],.073],
 ["From the market to Vettukad",[Vector2i(1,1),Vector2i(1,3),Vector2i(3,3),Vector2i(3,1)],[4,3,0,6],.115],
 ["Via the Kallumala road",[Vector2i(0,0),Vector2i(0,1),Vector2i(2,1),Vector2i(2,0)],[8,3],.18],
 ["Via Kurisumukku",[Vector2i(3,0),Vector2i(3,2),Vector2i(4,2),Vector2i(4,0)],[5,1],.064],
 ["Across the southern bridge",[Vector2i(2,3),Vector2i(2,4),Vector2i(4,4),Vector2i(4,3)],[3,2],.235],
 ["Past the fields at Elamkulam",[Vector2i(0,2),Vector2i(0,4),Vector2i(1,4),Vector2i(1,2)],[6,0],.36]]
const NAMES=["Kumar","Abdul","Thomachan","Suresh","Rajeev","Antony","Raghavan","Gopal","Ratheesh","Babu","Kunjumon","Nazar","Krishnan","Varghese","Soman","Manu"]
# Start a service close to each market and mill. These longer, asymmetric
# itineraries overlap, including through trips east/west and north/south
# through the village. A driver, car and curve persist over the entire trip.
# First value is the district used for initial departure. The following
# values are orthogonal turns, followed by the fleet for the service.
const RUNS=[
 [1, [0,0, 0,2, 1,2, 1,1, 3,1, 3,0], [5,3,4], "Hill produce via Puthenchantha"],
 [2, [1,2, 1,0, 3,0, 3,1, 0,1, 0,2], [0,8,2], "Mukkavala market road"],
 [3, [0,3, 3,3, 3,4, 1,4, 1,2, 0,2], [4,5,3], "Kayalpuram to the rice mill"],
 [4, [1,4, 1,3, 4,3, 4,2, 3,2, 3,4], [2,1,0], "Elamkulam via Vettukad"],
 [5, [3,3, 3,0, 4,0, 4,2, 2,2, 2,3], [3,0,4], "Vettukad via Kadavu bridge"],
 [6, [4,2, 4,4, 2,4, 2,3, 3,3, 3,2], [1,5,6], "Kurisumukku to the paddy ferry"],
 [7, [3,0, 3,2, 1,2, 1,1, 2,1, 2,0], [0,4,3], "Mukkavala via Kadavu"],
 [3, [0,3, 0,4, 2,4, 2,1, 1,1, 1,3], [4,0,3], "Coir yard via the school road"]]
const DRIVERS=["Isaac","Dileep","Koya","Rafi","Nandakumar","Sankaran","Binu","Anil","Vijayan","Mustafa","Ramesh","Prasad","Raju","Pappan","Moideen","Girish","Dasan","Saleem","Balan","Benny","Rajan","Sathyan","Devassy","Haridas"]
const SPEED=[11.8,8.4,9.5,12.2,8.3,10.6,9.1,8.2,9.3]

func build(g,progress=Callable()):
 for i in 5:
  for j in 5:
   if i!=2 or j!=2:g.traffic_brain.junctions.append(g.junction(i,j))
 var count=0
 var occupied=[]
 for idx in ROUTES.size():
  if progress.is_valid() and idx%2==0:await progress.call("Tracing the hill roads",.57+.01*idx)
  var route=ROUTES[idx]
  var path=make_path(g,route[1])
  var length=path.get_baked_length()
  var drivers=route[2]
  for k in drivers.size():
   var model=drivers[k]
   var distance=length*(route[3]+float(k)/drivers.size())
   # Keep fresh spawns away from junction conflict zones and other vehicles.
   for candidate in 64:
    var place=path.sample_baked(distance)
    if _clear(Vector2(place.x,place.z),g.traffic_brain.junctions,occupied):
     occupied.append(Vector2(place.x,place.z))
     break
    distance=fposmod(distance+8.,length)
   var c=g.spawn_traffic(model,idx+4,path,distance)
   c.loop=true
   c.driver=NAMES[count]
   c.region=route[0]
   c.target=SPEED[model]+.25*(count%3)
   count+=1

 # Other village routines must not change just because an extra driver
 # starts work. Keep random choices local to the additional services.
 var state=g.rng.state
 for i in RUNS.size():
  if progress.is_valid() and i%2==0:await progress.call("Dispatching local drivers",.63+.012*i)
  var def=RUNS[i]
  var turns=[]
  for j in range(0,def[1].size(),2):turns.append(Vector2i(def[1][j],def[1][j+1]))
  var path=make_path(g,turns)
  var length=path.get_baked_length()
  var n=def[2].size()
  for k in n:
   var model=def[2][k]
   var distance=47.+length*k/n
   if i==7:distance+=118.
   for attempt in 110:
    var at=path.sample_baked(distance)
    var pos=Vector2(at.x,at.z)
    if _clear(pos,g.traffic_brain.junctions,occupied) and (absf(pos.x)>114. or absf(pos.y)>108.):
     occupied.append(pos)
     break
    distance=fposmod(distance+11.,length)
   var c=g.spawn_traffic(model,4+ROUTES.size()+i,path,distance)
   c.loop=true
   c.driver=DRIVERS[i*3+k]
   c.region=def[3]
   c.target=SPEED[model]-.15*(i%4)+.36*k
   c.itinerary=i
 g.rng.state=state
 preload("res://road_services.gd").setup(g,get_script())

static func _clear(p:Vector2,junctions,occupied)->bool:
 for j in junctions:
  if j.distance_squared_to(p)<25.*25.:return false
 for q in occupied:
  if q.distance_squared_to(p)<50.*50.:return false
 return true

static func _lane(g,along_x:bool,street:int,s:float,dir:float,margin:float)->Vector2:
 if along_x:
  var dz=g.road_z(street,s+.5)-g.road_z(street,s-.5)
  return Vector2(s,g.road_z(street,s))+Vector2(dz,-1.).normalized()*(dir*margin)
 var dx=g.road_x(street,s+.5)-g.road_x(street,s-.5)
 return Vector2(g.road_x(street,s),s)+Vector2(1.,-dx).normalized()*(dir*margin)

static func _point(g,path:Curve3D,p:Vector2):
 path.add_point(Vector3(p.x,g.tyre_height(p.x,p.y)+.49,p.y))

static var baked=null
static func make_path(g,stops)->Curve3D:
 var path=Curve3D.new()
 path.bake_interval=.48
 if baked==null:
  baked={}
  if FileAccess.file_exists("res://lanes.bin"):
   var file=FileAccess.open("res://lanes.bin",FileAccess.READ)
   if file:baked=file.get_var()
 var points=baked.get(str(stops))
 if points!=null:
  for point in points:path.add_point(point)
  return path
 var legs=[]
 var cuts=[]
 # Adapt to the skew of each junction. With fixed-distance cuts, a
 # heavily oblique junction turns into a hairpin across the opposite lane.
 for k in stops.size():
  var index=stops[k]
  var crossing=g.junction(index.x,index.y)
  var vectors=[]
  for toward in [index-stops[k-1],stops[(k+1)%stops.size()]-index]:
   if toward.y==0:
    vectors.append(Vector2(1.,g.road_z(index.y,crossing.x+.5)-g.road_z(index.y,crossing.x-.5))*signf(toward.x))
   else:
    vectors.append(Vector2(g.road_x(index.x,crossing.y+.5)-g.road_x(index.x,crossing.y-.5),1.)*signf(toward.y))
  var lead=clampf(CUT*tan(absf(vectors[0].angle_to(vectors[1]))*.5),4.3,11.)
  cuts.append(Vector2(lead/vectors[0].length(),lead/vectors[1].length()))
 for k in stops.size():
  var a=stops[k]
  var b=stops[(k+1)%stops.size()]
  var start=g.junction(a.x,a.y)
  var finish=g.junction(b.x,b.y)
  var along_x=a.y==b.y
  var street=a.y if along_x else a.x
  # At a T-shaped turn into an oncoming stream the front corner of
  # the long bonnet sweeps beyond the tyre track. Enter the corner on a
  # wider line, then merge gradually once both axles have straightened.
  var near=0.58 if a.x==2 or a.y==2 else 0.
  var far=0.58 if b.x==2 or b.y==2 else 0.
  # The village bridge turn carries saloons and rickshaws only.
  # A full lorry approach would sweep through the postman's verge.
  if b==Vector2i(2,2) and along_x:far=.19
  var u=start.x if along_x else start.y
  var v=finish.x if along_x else finish.y
  var dir=signf(v-u)
  u+=cuts[k].y*dir
  v-=cuts[(k+1)%stops.size()].x*dir
  var steps=ceili(absf(v-u)/SPACING)
  var lane=PackedVector2Array()
  for j in steps+1:
   var s=lerpf(u,v,float(j)/steps)
   var margin=OFFSET+near*(1.-smoothstep(1.,14.,absf(s-u)))+far*(1.-smoothstep(1.,14.,absf(s-v)))
   lane.append(_lane(g,along_x,street,s,dir,margin))
  legs.append(lane)
 for k in legs.size():
  var current=legs[k]
  var next=legs[(k+1)%legs.size()]
  for p in current:_point(g,path,p)
  # Match actual tangents at each approach, not an axis-aligned quarter
  # circle. The inside (left) turn is tighter than the right turn.
  var a=current[-1]
  var b=next[0]
  var f=(a-current[-2]).normalized()
  var h=(next[1]-b).normalized()
  var angle=absf(f.angle_to(h))
  var gain=4.*tan(angle*.25)/(3.*tan(angle*.5))
  var c=a+f*((b-a).cross(h)/f.cross(h))*gain
  var d=b-h*(f.cross(b-a)/f.cross(h))*gain
  for j in range(1,32):
   _point(g,path,a.bezier_interpolate(c,d,b,float(j)/32.))
 # Explicit join also allows the traffic solver to use modulo distance.
 path.add_point(path.get_point_position(0))
 return path
