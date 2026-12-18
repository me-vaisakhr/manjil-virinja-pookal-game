extends RefCounted
# A sampled centreline graph. Both roads meeting at a junction use the same
# vertex. The cost follows the bends, and the river can only be crossed on a
# real bridge. This is a driving suggestion, independent of the player's goals.
var network=AStar2D.new()
var sites=PackedVector2Array()
var route=PackedVector2Array()
var metres=0.
var offroad=0.
var station=PackedFloat32Array()
var turns=[]

func clear():
 route.clear()
 station.clear()
 turns.clear()
 metres=0.
 offroad=0.

func _add(p):
 var idx=sites.size()
 sites.append(p)
 network.add_point(idx,p)
 return idx

func _sample(g,axis,i,t):
 return Vector2(t,g.road_z(i,t)) if axis==0 else Vector2(g.road_x(i,t),t)

func _build(g):
 network.reserve_space(6500)
 for i in 5:
  for j in 5:_add(g.junction(i,j))
 for axis in 2:
  var edge=g.REGION_X if axis==0 else g.REGION_Z
  for i in 5:
   var previous=_add(_sample(g,axis,i,-edge))
   for j in 6:
    var last=_add(_sample(g,axis,i,edge)) if j==5 else (j*5+i if axis==0 else i*5+j)
    var start=sites[previous][axis]
    var finish=sites[last][axis]
    var steps=ceili((finish-start)/3.)
    for k in range(1,steps):
     var t=lerpf(start,finish,float(k)/steps)
     var next=_add(_sample(g,axis,i,t))
     network.connect_points(previous,next)
     previous=next
    network.connect_points(previous,last)
    previous=last

func _water(g,p):
 return p.x>g.bank_at(p.y,true) and p.x<g.bank_at(p.y,false) and not g.crossing_at(p.x,p.y)

# Prefer a start on the same bank even when a loop of river puts the other
# bank closer. The short dashed lead to the road is approximate, not a trail.
func _nearest(g,p):
 if _water(g,p):return -1
 var bank=p.x<28.75+g.reach_offset(p.y)
 # Let the native graph perform the common case. Only a point on the
 # wrong bank needs a constrained search on the GDScript side.
 var id=network.get_closest_point(p)
 var candidate=sites[id]
 if p.distance_squared_to(candidate)<=9. or (not g.crossing_at(candidate.x,candidate.y) and (candidate.x<28.75+g.reach_offset(candidate.y))==bank):return id
 var best=INF
 var closest=-1
 for i in sites.size():
  var spot=sites[i]
  var d=p.distance_squared_to(spot)
  if d>=best:continue
  if spot.distance_squared_to(p)>9.:
   if g.crossing_at(spot.x,spot.y):continue
   if (spot.x<28.75+g.reach_offset(spot.y))!=bank:continue
  closest=i
  best=d
 return closest

func plot(g,from,to):
 clear()
 if to==Vector2.INF or g.mode=="boat" or from.distance_to(to)<9.:return
 if not sites.size():_build(g)
 var a=_nearest(g,from)
 var b=_nearest(g,to)
 if a<0 or b<0 or a==b:return
 var path=network.get_id_path(a,b)
 if path.is_empty():return
 for i in path.size():
  route.append(sites[path[i]])
  if i>0:metres+=route[i-1].distance_to(route[i])
  station.append(metres)
  # Only the 25 shared intersections can be turns. Compare the incoming
  # and outgoing roads, so natural bends never trigger an instruction.
  if i>1 and path[i-1]<25:
   var incoming=route[i-2].direction_to(route[i-1])
   var outgoing=route[i-1].direction_to(route[i])
   if incoming.dot(outgoing)<.86:
    turns.append([station[i-1],"Left" if incoming.cross(outgoing)<0. else "Right"])
 offroad=from.distance_to(route[0])+to.distance_to(route[-1])
