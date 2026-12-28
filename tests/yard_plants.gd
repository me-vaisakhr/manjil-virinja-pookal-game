extends SceneTree
# Rebuild the original seeded home, including the compound walls, bike
# recovery slots and shared standpipes. No vehicle needs to move for this.
const Riding=preload("res://riding.gd")
const Well=preload("res://well21.gd")
const Water=preload("res://domestic_water.gd")
class Village extends "res://land.gd":
 var pos=Vector3.ZERO

var problems=0
func check(ok,why):
 if not ok:
  if problems<8:printerr("FAIL ",why)
  problems+=1

func _initialize():run.call_deferred()

func parked(v):
 if v.y>1.63:return false
 for key in ["scooter","bullet"]:
  var spec=Riding.SPECS[key]
  var local=Basis(Vector3.UP,-spec.yaw)*(v-spec.home)
  if absf(local.z)<spec.reach+.2 and absf(local.x)<.84:return true
 for p in [Vector2(-7.35,12.35),Vector2(-4.55,12.35),Vector2(-5.45,10.83)]:
  if absf(v.x-p.x)<1.22 and absf(v.z-p.y)<.67:return true
 for p in [Vector2(-4.43,8.6),Vector2(-4.44,6.9),Vector2(-4.3,12.9),Vector2(-4.1,14.6)]:
  if absf(v.x-p.x)<.65 and absf(v.z-p.y)<1.03:return true
 return false

func run():
 var g=Village.new()
 root.add_child(g)
 g.rng.seed=19840614
 g.environment()
 g.grade()
 await g.terrain()
 g.village()
 g.trees()
 check(g.rng.state==-7770838461514086403,"planting moved subsequent seeded locations")
 g.river_country()
 # The headless dummy renderer does not store MultiMesh transforms.
 # Retain the actual upload arrays for it and check GPU readback on GL.
 var uploads=[]
 for group in g.palm_cells.values():uploads.append_array(group.values())
 var first_stand=g.get_child_count()
 g.finish_palms()
 # The wind/collision survey stores the original world positions before
 # batching. Match every rendered palm, including cells west of the origin.
 var crowns=g.air_crowns.duplicate()
 for i in range(first_stand,g.get_child_count()):
  var stand=g.get_child(i)
  var batch=stand.multimesh
  var upload=uploads[i-first_stand]
  check(upload.size()==batch.instance_count,"palm batch lost a tree")
  for j in batch.instance_count:
   var local=upload[j].origin
   if DisplayServer.get_name()!="headless":
    check(batch.get_instance_transform(j).is_equal_approx(upload[j]),"palm transform changed on upload")
   check(maxf(absf(local.x),absf(local.z))<=10.001,"oversized palm batch")
   var world=stand.transform*local
   var index=crowns.find_custom(func(q):return Vector2(q.x-world.x,q.z-world.z).length_squared()<.000001)
   check(index!=-1,"palm displaced from its survey point")
   if index!=-1:crowns.remove_at(index)
 check(crowns.is_empty() and g.air_crowns.size()>50,"missing palm instances")
 preload("res://scenery.gd").new().build(g)
 var water=Water.new()
 water.setup(g)
 var before=g.get_child_count()
 g.gardens()
 var bed=g.get_node("Thetti")
 var plants=bed.multimesh
 check(plants.instance_count==g.ixora_sites.size() and plants.instance_count>5,"missing shared ixora stand")
 var mesh=plants.mesh
 var arrays=mesh.surface_get_arrays(0)
 var triangles=mesh.surface_get_array_index_len(0)/3
 check(mesh.get_surface_count()==1 and triangles<1800 and bed.visibility_range_end<=120.,"plant mesh budget")
 var greens=0
 var blooms=0
 var spread=0.
 var points=arrays[Mesh.ARRAY_VERTEX]
 for i in points.size():
  var color=arrays[Mesh.ARRAY_COLOR][i]
  var p=points[i]
  if color.g>color.r and p.y>.1:greens+=1
  if color.r>.7 and color.g<.56 and p.y>.48:blooms+=1
  spread=maxf(spread,Vector2(p.x,p.z).length())
 check(greens>600 and blooms>500,"missing leaves or flower heads")
 check(spread<.65,"crown exceeds reserved clearance")
 var near=0
 for p in g.ixora_sites:
  check(not g._parking_verge(p,spread),"ixora obscures a bike "+str(p))
  for obj in g.plot_blockers:
   var half=obj.shape.size*.5
   check(absf(p.x-obj.position.x)>half.x+spread or absf(p.z-obj.position.z)>half.z+spread,"shrub through "+str(obj.get_meta("property","yard structure")))
  if p.distance_to(Vector3(-8.95,0.,13.88))<.15:
   near+=1
   check(p.distance_to(Well.CENTER)>spread+Well.HALF,"well touching shrub")
   check(not preload("res://plots16.gd").on_lane(p.x,p.z,1.4+spread),"shrub covers footpath")
 check(near==1,"missing or repeated home ixora")
 # Check the actual grass and banana meshes too. At the old centre the
 # previous 1.64 m shrub extended almost through the Chetak footboard.
 var count=0
 var local_beds=0
 for i in g.get_child_count():
  var n=g.get_child(i)
  if not n is MeshInstance3D:continue
  if n.material_override!=g.grass_shader and i<before:continue
  if i>=before and n.material_override in [g.grass_shader,g.arbor_shader]:
   var span=n.mesh.get_aabb().size
   check(maxf(span.x,span.z)<23. and n.extra_cull_margin>=.5,"oversized planting or missing wind clearance")
   local_beds+=1
  for v in n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   var p=n.transform*v
   if p.x< -9. or p.x> -3. or p.z<5.5 or p.z>16.:continue
   count+=1
   check(not parked(p),"foliage over parked vehicle "+str(p))
 check(local_beds>5,"garden cannot be culled locally")
 check(count>0,"no nearby foliage checked")
 print("Yard planting problems ",problems,", ",plants.instance_count," shrubs, ",triangles," triangles shared, ",count," nearby vertices, spread ",spread)
 quit(int(problems>0))
