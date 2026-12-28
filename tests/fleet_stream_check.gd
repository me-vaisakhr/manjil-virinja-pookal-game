extends SceneTree
# Use a fresh HOME and the mobile web PCK. Observe a real spawn, then move the
# camera around the same cars, keeping the simulation clock fixed.
# --headless --main-pack game.pck --script tests/fleet_stream_check.gd -- --stream-terrain --safe-gpu --iphone-start
const Fleet=preload("res://fleet.gd")
const Freight=preload("res://freight.gd")
var failures=0

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func size_of(mesh):
 var total=0
 for surface in mesh._get_surfaces():
  for key in ["vertex_data","attribute_data","skin_data","index_data"]:
   if surface.has(key):total+=surface[key].size()
 return total

# Count only the private paint surfaces on the traffic roster, including
# hidden ones. The shared source meshes exist in both configurations.
func report(g):
 var full=0
 var skins=0
 var body_bytes=0
 var skin_bytes=0
 for item in g.distance_lod.entries:
  var local=false
  for part in item.parts:
   if is_instance_valid(part) and part.has_meta("enamel_delta"):
    body_bytes+=size_of(part.mesh)
    local=true
  if local:full+=1
  var key="far_"+item.car.model
  var stock=Fleet.read_model(key)[0][3]
  if item.shell.mesh!=stock and item.shell.mesh!=stock.get_meta("unladen",stock):
   skins+=1
   skin_bytes+=size_of(item.shell.mesh)
 var data={"cars":g.traffic.size(),"commuters":g.traffic_brain.commuters.size(),"full":full,"skins":skins,"body_bytes":body_bytes,"skin_bytes":skin_bytes}
 print("PAINT ",JSON.stringify(data))
 return data

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.phone=false
 lod.safe=true
 lod.preferences={"mode":"smooth","distance":32,"shadows":false,"scale":60,"adaptive":true}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.test=true
 var start=report(g)
 if "--measure-only" in OS.get_cmdline_user_args():
  quit()
  return
 check(start.cars>=57 and start.commuters==6 and start.full<start.skins and start.full==lod.full_count,"All traffic remains, full paint matches selected cars at spawn")
 var c=g.traffic[0]
 var art=c.art
 var shell=art.get_node("DistanceShell")
 var body=art.get_node("Body/paint")
 var stock=Fleet.read_model("far_"+c.model)[0][3]
 var base=body.get_meta("factory_mesh",body.mesh)
 var origin=art.global_position
 var collider=c.collider
 var route=c.path
 var distance=c.d
 var driver=c.driver
 var scheme=art.get_meta("stream_paint")
 g.cam.global_position=origin+Vector3.RIGHT*90.
 lod.select_meshes(g)
 check(body.mesh==base and shell.mesh==stock and art.get_meta("stream_paint")==scheme,"Distant car uses shared meshes, retaining its colours")
 g.cam.global_position=origin+Vector3.RIGHT*27.
 lod.select_meshes(g)
 var mid=weakref(shell.mesh)
 check(body.mesh==base and shell.mesh!=stock and shell.visible,"Visible traffic uses painted distance shells")
 g.cam.global_position=origin
 lod.select_meshes(g)
 var near=weakref(body.mesh)
 var colors=body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
 check(near.get_ref()!=base and shell.mesh==mid.get_ref() and not shell.visible,"Promotion reuses the painted shell")
 g.cam.global_position=origin+Vector3.RIGHT*18.
 lod.select_meshes(g)
 check(near.get_ref()==body.mesh and shell.visible,"Short reversals keep both finishes")
 g.cam.global_position=origin+Vector3.RIGHT*27.
 lod.select_meshes(g)
 check(near.get_ref()==null and body.mesh==base and shell.mesh==mid.get_ref(),"Leaving releases near geometry without repainting the shell")
 g.cam.global_position=origin+Vector3.RIGHT*90.
 lod.select_meshes(g)
 check(mid.get_ref()==null and shell.mesh==stock,"Leaving the street releases the shell")
 var stable=true
 for n in 10:
  g.cam.global_position=origin
  lod.select_meshes(g)
  stable=stable and colors==body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  g.cam.global_position=origin+Vector3.RIGHT*90.
  lod.select_meshes(g)
  stable=stable and shell.mesh==stock and body.mesh==base
 check(stable and art==c.art and c.collider==collider and c.path==route and c.d==distance and c.driver==driver,"Ten returns keep identical paint, route, driver, collider and geometry ownership")
 g.livery.restore({c.model:{"body":"a33a2c","roof":"ecad22","wear":.4}})
 var saved=art.get_meta("stream_paint")
 check(saved.get("body")==Color("a33a2c") and body.mesh==base and shell.mesh==stock,"Garage restore records the offscreen palette without private mesh allocations")
 g.board={"art":art}
 lod.select_meshes(g)
 check(body.mesh!=base and not shell.visible and body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]!=colors,"Boarding immediately uses the new paint")
 g.board={}
 g.ride=c
 lod.select_meshes(g)
 check(body.mesh!=base and not shell.visible,"A current ride retains detail at any camera distance")
 g.ride=null
 c.borrowed=true
 lod.select_meshes(g)
 check(body.mesh!=base and not shell.visible,"A borrowed car keeps its private finish")
 c.borrowed=false
 g.cam.global_position=origin+Vector3.RIGHT*27.
 g.hailed=c
 lod.select_meshes(g)
 check(body.mesh!=base and not shell.visible,"A nearby hailed vehicle remains detailed")
 g.hailed=null
 g.livery.restore({})
 check(body.mesh==base and shell.mesh==stock,"Factory reset restores shared paint")
 var truck=g.traffic.filter(func(car):return car.model=="lorry")[0]
 var original_bed=truck.art.get_meta("bare_bed",false)
 Freight.bed(truck.art,truck.model,true)
 var payload_ok=true
 for d in [0.,27.,90.,0.]:
  g.cam.global_position=truck.art.global_position+Vector3.RIGHT*d
  lod.select_meshes(g)
  for path in ["Body/paint","DistanceShell"]:
   payload_ok=payload_ok and truck.art.get_node(path).mesh.has_meta("bare")
 check(payload_ok,"Releasing and restoring lorry paint keeps the original cargo hidden")
 Freight.bed(truck.art,truck.model,false)
 var truck_near=weakref(truck.art.get_node("Body/paint").mesh)
 var truck_shell=weakref(truck.art.get_node("DistanceShell").mesh)
 g.cam.global_position=truck.art.global_position+Vector3.RIGHT*90.
 lod.select_meshes(g)
 check(truck_near.get_ref()==null and truck_shell.get_ref()==null,"A changed cargo cannot pin obsolete painted meshes")
 Freight.bed(truck.art,truck.model,original_bed)
 # Drive the actual simulation while the camera is many streets away.
 g.cam.global_position=Vector3(1800.,10.,1800.)
 var before={}
 for car in g.traffic:before[car.body]=car.body.position
 for n in 45:
  g.move_bus(1./30.,true)
  g.traffic_tick(1./30.,g.actor.position,false,false)
  lod.select_meshes(g)
 var moving=0
 for car in g.traffic:
  if before[car.body].distance_to(car.body.position)>.2 and car.art.get_meta("paint_tier")==0:
   moving+=1
 check(moving>0,"Traffic continues while out of range (%d cars moved)"%moving)
 quit(failures)
