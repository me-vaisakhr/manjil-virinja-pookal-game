extends SceneTree

const Rooms=preload("res://house_rooms.gd")
const Craft=preload("res://craft.gd")

func _initialize():run.call_deferred()

func run():
 var rooms=Rooms.new()
 var hall=Node3D.new()
 root.add_child(hall)
 var outer=rooms._leaf(hall,true)
 var proxy=rooms.distant_door(hall,Transform3D.IDENTITY)
 var inner=rooms._leaf(hall,false)
 assert(proxy.mesh==outer.mesh and inner.mesh!=outer.mesh)
 assert(inner.mesh==rooms._leaf(hall,false).mesh)
 for part in [outer,inner]:
  var mesh=part.mesh
  assert(mesh.get_surface_count()==1)
  var data=mesh.surface_get_arrays(0)
  var triangles=data[Mesh.ARRAY_INDEX].size()/3
  assert(triangles<=1400)
  var grips=[false,false]
  for p in data[Mesh.ARRAY_VERTEX]:
   assert(p.is_finite() and p.y>.0245 and p.y<1.983)
   if p.x>1.2 and p.y>.9 and p.y<1.19 and absf(p.z)>.11:
    grips[int(p.z>0.)]=true
  assert(grips==[true,true])
  print("One shared surface: ",triangles," triangles, two grips")
 for side in [-1.,1.]:
  var frame=Craft.new()
  Rooms.jamb(frame,Vector3.ZERO,0.,side)
  for p in frame.vertices:
   if p.y>.03 and p.y<1.94:assert(absf(p.x)>.654)
  var d={"leaf":inner,"block":Node3D.new(),"pivot":Transform3D.IDENTITY,"arc":side*PI*.5}
  for i in 51:
   d.fraction=i/50.
   Rooms.place(d)
   assert(d.leaf.transform.origin.is_zero_approx())
   assert(d.block.position.is_equal_approx(d.leaf.transform*Vector3(Rooms.WIDTH*.5,.99,0.)))
  assert(absf(d.block.position.x)<.01)
  d.block.free()
 hall.free()
 print("PASS Leaf clearance, mirrored swings, frame dimensions and mesh reuse")
 quit()
