extends SceneTree
class W extends "res://country.gd":
 var mode="drive"
func _initialize():
 var g=W.new()
 g.grade()
 var a=preload("res://atlas_route.gd").new()
 var total=0
 var river=0
 var longest=0.
 var distance=0.
 var max_dev=0.
 for i in g.districts.size():
  for j in g.districts.size():
   if i==j:continue
   var origin=g.districts[i][1]
   var dest=g.districts[j][1]
   a.plot(g,origin,dest)
   assert(a.route.size()>0)
   assert(a.offroad<.05)
   assert(a.metres>origin.distance_to(dest)-.01)
   var real_cross=false
   for point in a.route:
    var d=g.road_distance(point.x,point.y)
    max_dev=maxf(max_dev,d)
    assert(d<.1)
    if g.crossing_at(point.x,point.y):real_cross=true
    assert(not a._water(g,point))
   if (origin.x<28.75)!=(dest.x<28.75):
    assert(real_cross)
    river+=1
   longest=maxf(longest,a.metres)
   distance+=a.metres
   total+=1
 print(total," directed connections with ",river," cross-river routes. ",a.sites.size()," vertices, ",round(distance)," m summed, ",round(longest)," m longest. Max centreline error ",max_dev," m.")
 g.mode="boat"
 a.plot(g,Vector2(0,22),Vector2(367,783))
 assert(a.route.is_empty())
 g.mode="bike"
 a.plot(g,Vector2(0,22),Vector2(28,12))
 assert(a.route.is_empty())
 a.plot(g,Vector2(98.,729.),Vector2(2.,-25.))
 assert(a.offroad>=5.)
 g.free()
 quit()
