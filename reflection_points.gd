extends RefCounted
# Indices are row-major in the 8 by 8 panorama atlas. Radius in metres
# controls parallax depth. A smaller radius fits the narrow shop street.
static func sites(g):
 var points=[]
 for z in [2.5,12.,24.,39.,61.,-24.,-41.,-69.]:
  points.append(Vector3(g.road(z),z,11. if absf(z)<32. else 19.))
 for x in [-14.,-34.,-64.,13.,46.,64.,91.]:
  points.append(Vector3(x,g.path_z(x),14.))
 for j in 5:
  for i in 5:
   var c=g.junction(i,j)
   points.append(Vector3(c.x,c.y,17.))
 for z in g.SPANS:points.append(Vector3(g.CHANNEL_X,z,25.))
 for z in [9.,33.,57.,-29.,-61.,110.,-101.]:
  var x=lerpf(g.bank_at(z,true),g.bank_at(z,false),.44)
  points.append(Vector3(x,z,17.))
 for z in [-548.,-185.,182.,556.]:
  for i in [1,2,3]:points.append(Vector3(g.road_x(i,z),z,32.))
 return points
