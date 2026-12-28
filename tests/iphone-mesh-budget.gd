# Headless probe. Run the same packed game twice, with and without --iphone-start.
# godot --headless --main-pack PATH.pck --script "$PWD/tests/iphone-mesh-budget.gd" -- --stream-terrain --phone --safe-gpu --iphone-start
# Counts byte arrays from unique scene ArrayMeshes, including hidden meshes.
# Excludes material textures, MultiMesh transforms, blend shapes, LOD indices,
# unused cached resources, driver overhead and transient allocation peaks.
extends SceneTree

var seen={}
var raw_bytes=0
var vertices=0
var triangles=0
var packed=0

func probe(node):
 var mesh=null
 if node is MeshInstance3D:mesh=node.mesh
 elif node is MultiMeshInstance3D and node.multimesh:mesh=node.multimesh.mesh
 if mesh is ArrayMesh and not seen.has(mesh):
  seen[mesh]=true
  for surface in mesh._get_surfaces():
   vertices+=surface.vertex_count
   triangles+=int(surface.get("index_count",0)/3)
   if surface.format & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES:packed+=1
   for key in ["vertex_data","attribute_data","skin_data","index_data"]:
    if surface.has(key):raw_bytes+=surface[key].size()
 for child in node.get_children():probe(child)

func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.phone=true
 g.distance_lod.safe=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 probe(g)
 print(JSON.stringify({
  "iphone":OS.get_cmdline_user_args().has("--iphone-start"),
  "mesh_bytes":raw_bytes,"vertices":vertices,"triangles":triangles,
  "distinct_meshes":seen.size(),"compressed_surfaces":packed,
  "courts":g.courts.size(),"court_layout":hash(g.courts),"walls":g.walls.get_child_count(),
  "traffic":g.traffic.size(),"cast":g.cast.size(),"walkers":g.walker.size(),
  "spawn":str(g.pos),"rng":str(g.rng.state)
 }))
 quit(0 if raw_bytes>0 and not g.courts.is_empty() else 1)
