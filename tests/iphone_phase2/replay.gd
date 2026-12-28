# Test the browser-only gate under a native draw clock. Use fresh profiles.
extends SceneTree
class Sink:
 var last={}
 func sample(payload):last=JSON.parse_string(payload)
func _initialize():run.call_deferred()

func run():
 root.size=Vector2i(725,331)
 var args=OS.get_cmdline_user_args()
 var walking=args.has("--lab-walk")
 var g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 l.phone=false
 l.safe=true
 l.preferences={"mode":"smooth","scale":60,"distance":32,"shadows":false,"adaptive":true,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.school.web_runtime=true
 var sink=Sink.new()
 var lab=g.lab_trace
 lab.output=sink
 if walking:
  lab.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
  lab.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
  assert(lab.walk=="waiting")
 var world=args.has("--lab-world")
 var ok=not g.test and g.mins==940. and g.traffic.size()==58 and (g.lab_stock!=null)==world and (g.lab_scenery!=null)==world
 var at=g.actor.position
 var steps=0
 var distance=0.
 var high=0
 var vehicles=0
 var skipped=0
 var prev=-1
 var stop=17. if walking else (61. if args.has("--extended") else 35.)
 var checked=false
 while g.game_time<stop and steps<1950:
  await physics_frame
  steps+=1
  l.select_meshes(g)
  high=maxi(high,g.households.lab_pupil_count)
  distance=maxf(distance,g.actor.position.distance_to(at))
  if g.lab_bikes:vehicles=maxi(vehicles,g.lab_bikes.active)
  skipped=maxi(skipped,g.contact_light.animals.birds.lab_skipped)
  lab.capture(steps*33000)
  if g.game_time>=29.1 and not checked:
   checked=true
   var workload=[0,0]
   var planes=g.cam.get_frustum()
   for node in g.find_children("*","GeometryInstance3D",true,false):
    if not node is MeshInstance3D and not node is MultiMeshInstance3D:continue
    if not node.is_visible_in_tree() or not (node.layers & g.cam.cull_mask):continue
    if node is MultiMeshInstance3D and not node.multimesh:continue
    var mesh=node.mesh if node is MeshInstance3D else node.multimesh.mesh
    if not mesh is ArrayMesh:continue
    var bounds=node.global_transform*(node.custom_aabb if node.custom_aabb.has_volume() else node.get_aabb())
    var d=g.cam.global_position.distance_to(bounds.get_center())
    if d<node.visibility_range_begin or (node.visibility_range_end>0. and d>=node.visibility_range_end):continue
    if planes.any(func(plane):return plane.distance_to(bounds.get_support(-plane.normal))>0.):continue
    var n=1
    if node is MultiMeshInstance3D:
     n=node.multimesh.visible_instance_count if node.multimesh.visible_instance_count>=0 else node.multimesh.instance_count
    for j in mesh.get_surface_count():
     var size=mesh.surface_get_array_index_len(j)
     if size==0:size=mesh.surface_get_array_len(j)
     workload[0]+=int(size*n/3)
     workload[1]+=1
   print("Candidate geometry before occlusion at ",g.game_time," triangles/surfaces ",workload)
  if floori(g.game_time)!=prev:
   prev=floori(g.game_time)
   if prev in [4,10,15,19,28,29,30,32,34]:print("sample ",g.game_time," ",sink.last)
 ok=ok and g.game_time>=stop and g.school.people.people.is_empty() and high>0 and lab.save_ok and lab.saves>=1
 ok=ok and lab.held.is_empty() and (lab.walk=="done" and distance>3. if walking else lab.walk=="off" and distance<.1)
 ok=ok and (skipped>0)==args.has("--lab-animation") and (l.Enamel.lab_staged>0)==args.has("--lab-paint")
 if not walking and args.has("--lab-bikes"):ok=ok and vehicles>0
 if world:
  ok=ok and g.lab_scenery.lab_total>g.lab_scenery.lab_active and g.lab_scenery.lab_active>0
  ok=ok and g.lab_stock.displays.size()==8
  var display=g.lab_stock.displays[0]
  var before=display.parts[0]
  var shown=before[0].visible
  g.cam.global_position=display.at
  g.lab_stock.tick(g)
  ok=ok and before[0].mesh==before[1] and before[0].visible==shown
  g.cam.global_position+=Vector3.RIGHT*4.
  g.lab_stock.tick(g)
  ok=ok and before[0].mesh==before[2] and before[0].visible==shown
  var counts=[0,0]
  for item in g.lab_stock.displays:
   for part in item.parts:
    for i in 2:counts[i]+=part[i+1].surface_get_array_index_len(0)/3
  print("Display triangles ",counts," batches ",g.lab_scenery.lab_active,"/",g.lab_scenery.lab_total)
  ok=ok and counts[0]>counts[1] and counts[1]>0
 print("end ",g.game_time," ",g.actor.position," walk ",lab.walk," distance ",distance," max pupils ",high," bikes ",vehicles," skipped ",skipped," staged ",l.Enamel.lab_staged," total ",l.Enamel.lab_repaints)
 g.free()
 if ok:print("PASS full village, D school behavior, streaming, rendering switches, movement, autosave")
 quit(0 if ok else 1)
