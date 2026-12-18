extends RefCounted
const Drive=preload("res://road_dynamics.gd")
const Tyres=preload("res://wheel_contact.gd")
const Planner=preload("res://atlas_route.gd")

# Run with movable obstacles isolated as in wheel_contact_checks. All fixed
# scenery, banks and piers stay solid. Use actual engine, ground and tyres.
static func run(g):
 var paths=Planner.new()
 var ok=true
 var longest=0.
 var total=0
 var previous=g.mode
 g.mode="foot"
 for a in g.districts:
  for b in g.districts:
   if a==b:continue
   paths.plot(g,a[1],b[1])
   if paths.route.is_empty() or paths.offroad>8.:ok=false
   longest=maxf(longest,paths.metres)
   total+=1
 g.mode=previous
 g.check(ok and total==56 and longest>2100.,"all 56 town pairs reachable by road")
 var length=0.
 var clearance=true
 for i in 5:
  for vertical in [true,false]:
   var edge=int(g.REGION_Z if vertical else g.REGION_X)
   var prev=null
   for j in range(-edge+3,edge-2,2):
    var p=Vector2(g.road_x(i,j),j) if vertical else Vector2(j,g.road_z(i,j))
    if prev!=null:length+=prev.distance_to(p)
    prev=p
    if not is_finite(g.tyre_height(p.x,p.y)):clearance=false
 g.check(clearance and length>18500.,"connected regional roads cover both sides of the river")
 print("ROAD LENGTH (m) ",length," longest town route ",longest)
 var world=g.get_world_3d().direct_space_state
 var max_error=0.
 for v in [Vector2(-845.,919.),Vector2(-678.,-886.),Vector2(638.,797.),Vector2(842.,-915.),Vector2(112.,116.),Vector2(-69.,-114.)]:
  var y=g.tyre_height(v.x,v.y)
  var origin=Vector3(v.x,y,v.y)
  var hit=world.intersect_ray(PhysicsRayQueryParameters3D.create(origin+Vector3.UP*.19,origin-Vector3.UP*.19,1))
  max_error=maxf(max_error,absf(hit.position.y-y) if hit else INF)
 g.check(max_error<.004,"terrain triangles match vehicle samples beyond old limits")
 for key in ["saloon","bus"]:
  var parent=Node3D.new()
  g.add_child(parent)
  var art=g.Fleet.mount(parent,key)
  if key=="bus":
   art.rotation.y=PI
   art.position.z=-.815
  var d=Drive.new()
  var t=Tyres.new()
  for z in g.SPANS:
   if z==-11.:continue
   for k in [-1.,1.]:
    d.setup(key)
    parent.transform=Transform3D(Basis(Vector3.UP,PI*.5*k*(-1. if key=="bus" else 1.)),Vector3(28.75-k*23.,0.,z-k*1.61))
    t.setup(g,key,parent,art)
    var crossed=false
    var error=0.
    for i in 1000:
     d.update(1./60.,1.,0.,false,false,t.grade,t.grip)
     t.advance(1./60.,d)
     if t.blocked!="":break
     var x=parent.position.x
     if absf(x-28.75)<1.:
      crossed=true
      error=maxf(error,absf(parent.position.y-t.ride-g.DECK))
     if (x-28.75)*k>=21.:break
    var arrived=(parent.position.x-28.75)*k>=21. and t.blocked==""
    if not arrived or error>.15:print("bridge issue ",parent.position," ",t.blocked," ",error)
    g.check(crossed and arrived and error<.15,"%s %s crossing at %d"%[key,"eastbound" if k>0 else "westbound",z])
    t.clear()
  parent.free()
