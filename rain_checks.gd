extends RefCounted
const Cover=preload("res://rain_cover.gd")
const Fleet=preload("res://fleet.gd")

# Evaluate the actual packed planes sent to the rain shader in world space.
static func dry(mask,p):
 var point=Vector4(p.x,p.y,p.z,1.)
 for i in mask.count:
  var inside=true
  for j in 3:
   if absf(mask.planes[3*i+j].dot(point))>1.:inside=false
  if inside:return true
 return false

static func run(g):
 # Fitting 100+ lights and many folded umbrellas in one tick used to
 # coincide with the first draw of the rain. Check the preloaded parts.
 var ready=true
 for car in g.traffic:
  ready=ready and car.front.has_meta("glass") and car.rear.has_meta("glass") and car.front.has_node("LowBeam")
 for i in range(1,5):ready=ready and g.cast[i].has("umbrella")
 g.check(ready,"First shower reuses prepared traffic lamps and worker umbrellas")
 var mask=Cover.new()
 var driver=true
 var passenger=true
 var exterior=true
 for model in Cover.CABIN:
  var art=Fleet.mount(g,model)
  var rider=g.JEEP_SEAT
  if model in ["bus","privatebus"]:rider=g.BUS_SEAT
  for c in g.traffic:
   if c.model==model:
    rider=c.seat
    break
  for i in 5:
   art.transform=Transform3D(Basis.from_euler(Vector3(.085,1.13*i,-.045)),Vector3(-592.+i*3.,4.,169.+i))
   var driver_head=art.get_node("DriverHead").position if model!="jeep" else g.JEEP_SEAT+Vector3.UP*.69
   mask.count=0
   mask.included.clear()
   mask.vehicle(art,art.global_position)
   driver=driver and dry(mask,art.to_global(driver_head+Vector3.UP*.16)) and dry(mask,art.to_global(driver_head-Vector3.UP*.27))
   passenger=passenger and dry(mask,art.to_global(rider)) and dry(mask,art.to_global(rider+Vector3.UP*.77))
   var hull=Cover.CABIN[model]
   exterior=exterior and not dry(mask,art.to_global(Vector3(hull.x+.24,rider.y,rider.z))) and not dry(mask,art.to_global(Vector3(0.,hull.w+.2,rider.z)))
  art.free()
 g.check(driver and passenger,"11 sloped and turning cabins shelter driver and passenger from floor to eyes")
 g.check(exterior,"showers stay visible beyond vehicle windows and above each roof")
 var old=g.actor.position
 var sheltered=true
 for room in g.rooms:
  g.actor.position=room.center
  mask.collect(g)
  for z in [-2.5,0.,2.9]:
   sheltered=sheltered and dry(mask,room.center+room.rot*Vector3(1.,2.,z))
 g.actor.position=Vector3(-11.,1.,23.)
 mask.collect(g)
 sheltered=sheltered and dry(mask,g.actor.position)
 g.actor.position=old
 g.check(sheltered and g.rain.draw_pass_1.material==g.rain_cover.material,"home, shop verandas and public interiors mask the active rain material")
 mask.count=0
 mask.included.clear()
 for key in ["bullet","scooter","bike","canoe"]:
  var exposed=Fleet.mount(g,key)
  mask.vehicle(exposed,exposed.global_position)
  exposed.free()
 g.check(mask.count==0,"two-wheelers and open canoes remain exposed to rain")
