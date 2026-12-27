# godot --headless --script tests/river_batches.gd
# The same check also runs on the web pack with -- --stream-terrain --phone.
extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 var rows=g.survey.rows
 var strips=0
 for k in 2:
  var row=0
  while row<rows.size()-1:
   var node=g.get_node_or_null("RiverBed_%d_%d"%[k,row])
   if not node or node.material_override!=g.river_life.bed or node.get_aabb().size.z>131.:
    return fail("Missing, unbounded or incorrectly shaded strip at %d, %d"%[k,row])
   var data=node.mesh.surface_get_arrays(0)
   var v=data[Mesh.ARRAY_VERTEX]
   var indices=data[Mesh.ARRAY_INDEX]
   if v.is_empty() or v.size()%16 or indices.size()!=v.size()/4*6:
    return fail("Incomplete river row")
   # Every visible panel still follows the exact collision lattice and
   # diagonal, even where adjacent strips repeat the shared edge.
   var offset=0
   for j in range(row,row+v.size()/16):
    for i in 4:
     var a=g.survey.section(k,j,i)
     var q=g.survey.section(k,j+1,i)
     var c=g.survey.section(k,j+1,i+1)
     var d=g.survey.section(k,j,i+1)
     var expected=[a,c,q,a,d,c] if k==0 else [a,c,d,a,q,c]
     for p in expected:
      if not p.is_equal_approx(v[indices[offset]]):
       return fail("River mesh leaves its collision surface at %d, %d"%[k,j])
      offset+=1
   row+=v.size()/16
   strips+=1
 for side in [-1,1]:
  var shrubs=g.get_node_or_null("RiverShrubs_%d"%side)
  var marker=g.get_node_or_null("RiverLimit_%d"%side)
  if not shrubs or not marker or shrubs.get_aabb().size.z>135. or marker.get_aabb().size.z>2.:
   return fail("River shrubs and end markers must have separate local bounds")
 for port in g.PORTS:
  if absf(port[0])<70.:continue
  var shelter=g.get_node_or_null("RiverShelter_%d"%int(port[0]))
  if not shelter or shelter.get_aabb().size.z>6.:
   return fail("Missing or unbounded landing at %s"%port[2])
 print("PASS ",strips," river strips share the collision lattice and material, with local shrubs, markers and shelters")
 quit()

func fail(message):
 printerr(message)
 quit(1)
