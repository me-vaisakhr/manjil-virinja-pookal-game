extends RefCounted
# Survey the routes in the built game. The dimensions below match the
# player's capsule and a tray carried through the room at hip height.
static func _open(g,a,b):
 for shape in g.walls.get_children():
  if not (shape is CollisionShape3D and shape.shape is BoxShape3D) or shape.disabled:continue
  var half=shape.shape.size*.5
  var p=shape.position
  # Ignore plinths below the finished floor.
  if p.y+half.y<a.y+.052 or p.y-half.y>a.y+1.72:continue
  if absf(p.x-a.x)>half.x+absf(b.x-a.x)+.33 or absf(p.z-a.z)>half.z+absf(b.z-a.z)+.33:continue
  for j in 21:
   var e=(a.lerp(b,j/20.)-p).abs()-half
   if Vector2(maxf(0.,e.x),maxf(0.,e.z)).length_squared()<.32*.32:
    print("Blocked shop aisle ",a," to ",b," at ",p)
    return false
 return true

static func run(g):
 var q=g.cafe_layout
 var clear=true
 var contacts=true
 var items=[{},{}]
 var r=q.customer_route
 for j in range(5,r.size()):
  clear=clear and _open(g,r[j-1],r[j])
 for seat in q.seats:
  clear=clear and _open(g,seat.approach,seat.sideApproach) and _open(g,seat.sideApproach,seat.serve)
  var dinner=Basis(Vector3.UP,-seat.yaw)*(seat.plate-seat.pos)
  contacts=contacts and dinner.distance_to(Vector3(0,.76,-.43))<.0001
  for pt in [seat.seatTop,seat.plate]:
   var ray=PhysicsRayQueryParameters3D.create(pt+Vector3.UP*.05,pt-Vector3.UP*.05,1)
   var result=g.get_world_3d().direct_space_state.intersect_ray(ray)
   contacts=contacts and not result.is_empty() and absf(result.position.y-pt.y)<.001
 for item in q.displays:
  items[int(item.inside)][item.id]=item.node
  var access=item.approach
  clear=clear and _open(g,access,access)
 var approach=Vector3(q.kitchen.x,q.kitchen.y,r[4].z)
 clear=clear and _open(g,r[4],approach) and _open(g,approach,q.kitchen)
 g.check(contacts and q.seats.size()==6,"All six chayakada benches and tabletops make physical contact at the seated and serving heights")
 g.check(clear,"Room, entrance, kitchen, snack displays and all serving aisles clear a standing player")
 var stocked=true
 for group in items:
  for id in ["banana","biscuit","murukku","unda"]:
   stocked=stocked and group.has(id) and group[id].get_child_count()>1
 g.check(stocked,"Glass snack jars and hanging fruit are present on both sides of the shop")
