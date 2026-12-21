extends SceneTree
func _initialize():run.call_deferred()

func roof(art):
 var mesh=art.get_meta("paint_parts")["Body/paint"].mesh
 var a=mesh.surface_get_arrays(0)
 var y=0.
 for i in a[Mesh.ARRAY_INDEX]:y=maxf(y,a[Mesh.ARRAY_VERTEX][i].y)
 return y

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 await process_frame
 g.set_physics_process(false)
 var group=g.traffic_brain.commuters
 print("COUNT ",group.size()," PAID ROOF ",roof(g.traffic[0].art))
 assert(group.size()==6 and roof(g.traffic[0].art)>1.2)
 var start=[]
 for c in group:
  start.append(c.body.position)
  if c.model=="taxi":
   print("PRIVATE ",roof(c.art),c.art.get_meta("paint_parts")["Body/paint"].get_meta("enamel_delta"))
   assert(roof(c.art)<1.15)
  else:assert(c.m.root.is_visible_in_tree() and not g.cast.has(c.m))
 for i in 450:g.traffic_tick(.033,g.actor.position,false,i>300)
 for i in group.size():
  var c=group[i]
  print(c.model," displacement ",start[i].distance_to(c.body.position)," speed ",c.vel)
  assert(start[i].distance_to(c.body.position)>1. and g.traffic_brain.by_body.has(c.body))
  if c.has("m"):assert(c.m.root.position.length()<2.)
 print("PASS")
 quit()
