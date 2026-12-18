extends RefCounted
# Through workings for the original nine local vehicles. Each pair shares a
# stretch through Kadavu in the same direction, then branches at a junction.
# A driver can take a different job without ever turning round on the spot.
const RUNS=[
 [[1,2,3,2,3,1,1,1],[1,2,3,2,3,3,1,3]],
 [[3,2,1,2,1,3,3,3],[3,2,1,2,1,1,3,1]],
 [[2,1,2,3,3,3,3,1],[2,1,2,3,1,3,1,1]],
 [[2,3,2,1,1,1,1,3],[2,3,2,1,3,1,3,3]]
]
static func setup(g,routes_class):
 var routes=[]
 for lane in 4:
  var pair=[]
  for plan in RUNS[lane]:
   var corners=[]
   for i in range(0,plan.size(),2):corners.append(Vector2i(plan[i],plan[i+1]))
   var path=routes_class.make_path(g,corners)
   # Keep the existing school-side footpath and narrow bridge approaches.
   # Join these tangents to the main road outside the old turning aprons.
   for i in path.point_count:
    var p=path.get_point_position(i)
    if absf(p.x)>80. or absf(p.z)>80.:continue
    var s=1 if lane%2==0 else -1
    if lane<2:
     p.z=lerpf(g.path_z(p.x)-1.55*s,p.z,smoothstep(43.,76.,absf(p.x)))
    else:
     var t=p.z
     var outer=smoothstep(14.,25.,absf(t))*(1.-smoothstep(35.,43.,absf(t)))
     var width=1.94 if s<0 else 1.66
     if t<0.:
      outer=smoothstep(12.,22.,-t)*(1.-smoothstep(32.,44.,-t))
      width=2.18-.50*smoothstep(30.,41.,-t) if s<0 else 1.06+.53*smoothstep(30.,40.,-t)
     var middle=(g.road(t-6.)+g.road(t)+g.road(t+6.))/3.
     var x=lerpf(g.road(t)+1.66*s,middle+width*s,outer)
     p.x=lerpf(x,p.x,smoothstep(43.,76.,absf(t)))
    p.y=g.tyre_height(p.x,p.z)+.49
    path.set_point_position(i,p)
   path.set_meta("kadavu",true)
   pair.append(path)
  routes.append(pair)
 var slots=[0,0,0,0]
 for c in g.traffic:
  if c.lane>=4:continue
  var lane=c.lane
  var pair=routes[lane]
  c.path=pair[slots[lane]%2]
  slots[lane]+=1
  c.d=c.path.get_closest_offset(c.body.position)
  g.traffic_brain.reset(c)
  c.body.transform=g.traffic_brain.pose(c,c.d)
  c.collider.global_transform=c.body.global_transform
  c.line=pair
  c.region="Kadavu through service"
  c.road_speed=maxf(c.target,9.1 if c.kind=="lorry" else 10.6)

 # Feed the junction from the four district roads while the local fleet
 # is out of town. Coordinates are lane distances, never roadside spawns.
 var taken=[]
 for c in g.traffic:taken.append(Vector2(c.body.position.x,c.body.position.z))
 var state=g.rng.state
 var names=["Pavithran","Shaji","Khalid","George","Devan","Najeeb","Kuttan","Thomas"]
 var fleet=[1,5,0,3,4,6,1,5]
 for i in names.size():
  var lane=i%4
  var path=routes[lane][i/4]
  var center=g.junction(2,2)
  var km=path.get_closest_offset(Vector3(center.x,0.,center.y))
  var length=path.get_baked_length()
  for retry in 54:
   var d=fposmod(km-168.-41.*lane-306.*(i/4)-14.*retry,length)
   var p=path.sample_baked(d)
   if not routes_class._clear(Vector2(p.x,p.z),g.traffic_brain.junctions,taken):continue
   taken.append(Vector2(p.x,p.z))
   var extra=g.spawn_traffic(fleet[i],lane,path,d)
   extra.driver=names[i]
   extra.line=routes[lane]
   extra.region="Kadavu through service"
   extra.road_speed=routes_class.SPEED[fleet[i]]+.21*(i%3)
   break
 g.rng.state=state

static func links(services,path,bay):
 var choices=[]
 var v=path.sample_baked(bay.d)
 var a=path.sample_baked(bay.d+21.)
 var b=path.sample_baked(bay.d+25.)
 for other in services:
  if other==path:continue
  var start=other.get_closest_offset(v)
  if other.sample_baked(start+21.).distance_squared_to(a)>.0016:continue
  if other.sample_baked(start+25.).distance_squared_to(b)>.0016:continue
  var length=other.get_baked_length()
  var nearest=INF
  var idx=-1
  for k in services[other].size():
   var stop=services[other][k]
   var gap=fposmod(stop.d-start,length)
   if gap>65. and gap<nearest:
    nearest=gap
    idx=k
  if idx>=0:choices.append({"path":other,"idx":idx,"next":services[other][idx].title,"d":start})
 return choices
