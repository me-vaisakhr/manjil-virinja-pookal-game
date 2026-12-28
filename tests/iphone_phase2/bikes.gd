extends SceneTree
# Run with the Phase 2 pack. Real fleet resources, pigments and pivots,
# with a small traffic fixture for deterministic zoom and distance changes.
const Fleet=preload("res://fleet.gd")
const Paint=preload("res://enamel.gd")
const Bikes=preload("res://lab_bikes.gd")
var failures=0

func check(ok,label):
 if not ok:
  push_error(label)
  failures+=1

func triangles(parts):
 var count=0
 for part in parts:
  count+=part.mesh.surface_get_array_index_len(0)/3
 return count

func bounds(parts):
 var box=AABB()
 for part in parts:
  var bb=part.global_transform*part.get_aabb()
  box=box.merge(bb) if box.has_volume() else bb
 return box

func _initialize():run.call_deferred()
func run():
 var world=Node3D.new()
 root.add_child(world)
 var camera=Camera3D.new()
 world.add_child(camera)
 camera.fov=61.
 var actor=Node3D.new()
 world.add_child(actor)
 var g={"cam":camera,"actor":actor,"traffic_brain":{"commuters":[]}}
 var bikes=Bikes.new()
 var parked=Fleet.mount(world,"bullet")
 var stock=parked.get_meta("paint_parts")["Body/paint"].mesh
 for kind in ["bullet","scooter"]:
  var body=Node3D.new()
  world.add_child(body)
  var art=Fleet.mount(body,kind)
  var c={"model":kind,"body":body,"art":art,"front":art.get_node("FrontWheel"),
   "rear":art.get_node("RearWheel"),"fork":art.get_node("Fork"),"collider":StaticBody3D.new()}
  body.add_child(c.collider)
  c.hub=c.front.position
  g.traffic_brain.commuters.append(c)
  var parts=art.get_meta("paint_parts")
  Paint.apply(art,kind,{"body":Color("993f27"),"seat":Color("401717")})
  var main=parts["Body/paint"].mesh
  var axle=c.front
  var collider=c.collider
  body.position=Vector3(0,0,42.)
  bikes.tick(g)
  check(not bikes.models.has(art),"Avoid preparing an out-of-range commuter")
  body.position.z=12.
  bikes.tick(g)
  var state=bikes.models[art]
  var full=triangles(state.original)
  var simple=triangles(state.simple)
  print(kind," ",full," -> ",simple," triangles, ",state.original.size()," -> ",state.simple.size()," surfaces")
  check(simple>0 and simple*20<full and state.simple.size()==4,"At least 95% fewer triangles")
  var stock_bounds=bounds(state.original)
  var far_bounds=bounds(state.simple)
  check(stock_bounds.position.distance_to(far_bounds.position)<.03 and stock_bounds.end.distance_to(far_bounds.end)<.03,"Approximate factory silhouette within three centimetres")
  check(absf(far_bounds.position.y)<.003,"Tyres meet the road")
  check(bikes.active==1 and state.original.all(func(n):return n.layers==0) and state.simple.all(func(n):return n.is_visible_in_tree()),"One distant model, no duplicate surfaces")
  var wheel=state.simple[0]
  var fork=state.simple[3]
  var identity=wheel.mesh
  var pose=wheel.global_basis
  var steering=fork.global_basis
  axle.rotation.x=1.23
  c.fork.rotation.y=.27
  bikes.tick(g)
  check(wheel.get_parent()==axle and wheel.global_basis!=pose and fork.global_basis!=steering,"Steering and rolling pivots remain live")
  check(c.collider==collider and collider.get_parent()==body and c.front==axle,"Collision and identity")
  body.position.z=2.51
  bikes.tick(g)
  check(state.far,"No oscillation on approach")
  camera.fov=32.
  bikes.tick(g)
  check(not state.far,"Close-up lens restores detail")
  camera.fov=61.
  bikes.tick(g)
  check(not state.far,"No oscillation on retreat")
  body.position.z=4.
  bikes.tick(g)
  check(state.far and wheel.mesh==identity,"Reuse model on re-entry")
  actor.position.z=3.
  bikes.tick(g)
  check(not state.far and state.original.all(func(n):return n.layers==1) and state.simple.all(func(n):return not n.visible),"All original parts on player approach")
  check(main==parts["Body/paint"].mesh,"Retain original painted geometry")
  actor.position.z=0.
  bikes.tick(g)
  Paint.apply(art,kind,{"body":Color("187222")})
  bikes.tick(g)
  var changed=bikes.models[art]
  check(changed.simple[0]!=wheel and not wheel.visible and wheel.is_queued_for_deletion(),"Invalidate stale livery")
  var colors=changed.simple[2].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var matched=false
  for color in colors:
   # Vertex colors are packed to 8 bits and may round down one step.
   if absi(color.r8-24)<=1 and absi(color.g8-114)<=1 and absi(color.b8-34)<=1:matched=true
  check(matched,"Carry through actual new enamel color")
  body.position.z=1.
  bikes.tick(g)
  check(bikes.active==0 and not changed.far and parts["Body/paint"].layers==1,"Full camera detail")
  body.hide()
  bikes.tick(g)
 check(parked.get_meta("paint_parts")["Body/paint"].mesh==stock and not bikes.models.has(parked),"Parked and player vehicles untouched")
 world.free()
 if not failures:print("PASS commuter detail, model reuse, steering, rotation, camera, livery and collision")
 quit(failures)
