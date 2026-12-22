extends SceneTree
# Exercise actual player and rider transfers using the terrain collision
# mesh and the production coach, without loading or saving any progress.
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  var brain=traffic_brain
  var line=brain.service12
  await south_platform(line)
  var ok=true
  var landings=0
  var matched=0
  var names={}
  var order=line.order
  for i in order:
   names[line.name_of(i)]=true
   stop_idx=i
   bus.global_transform=Transform3D(Basis(UP,line.yaw(i)),route[i])
   bus_body.global_transform=bus.global_transform
   bus_wait=9.
   bus_speed=0.
   bus_door=1.
   await get_tree().physics_frame
   if safe_landing(bus_art,bus_entry(bus_art),2.36)!=null:landings+=1
   else:print("No landing ",i)
   g_place(line.posts[i])
   if active=="Platform":matched+=1
   else:print("No post ",i," ",active," ",prompt)
   ok=ok and line.name_of(line.next_stop(self))!=""
  check(landings==order.size(),"Player can step down safely on all bus platforms")
  check(matched==order.size(),"Each signed platform has a reachable timetable")
  check(ok and names.size()==22,"Both terminals and twenty-two named places")
  var staff=0
  for rider in passengers.calls:
   if not rider.get("regional",false):continue
   g_place(Vector3(-15.,0.,10.))
   rider.m.root.show()
   stop_idx=rider.start
   bus.global_transform=Transform3D(Basis(UP,line.yaw(stop_idx)),route[stop_idx])
   bus_wait=7.5
   for i in 175:passengers.transport_bus(.05)
   check(rider.state=="ride",rider.who+" boards from the correct side")
   stop_idx=line.next_stop(self)
   passengers.transport_bus(.05)
   check(rider.state=="ride",rider.who+" stays aboard through intermediate stops")
   stop_idx=rider.alight
   bus.global_transform=Transform3D(Basis(UP,line.yaw(stop_idx)),route[stop_idx])
   bus_body.global_transform=bus.global_transform
   await get_tree().physics_frame
   for i in 392:passengers.transport_bus(.05)
   check(rider.state=="done" and rider.m.root.position.distance_to(rider.work)<.22 and rider.m.has("errand_prop"),rider.who+" walks to work and handles the paperwork")
   if rider.state=="done":staff+=1
  passengers.reset()
  g_place(line.posts[12])
  stop_idx=6
  bus.global_transform=Transform3D(Basis(UP,line.yaw(6)),route[6])
  brain.coach.d=line.stops[6]
  var t=mins
  update_prompt()
  interact()
  check(dialogue.contains(line.name_of(12)) and dialogue.contains("Bus to "+line.towards(12)),"Stop and destination on the departure board")
  choose(0)
  check(mins!=t and bus.position.distance_to(route[12])<43. and bus.position.distance_to(route[12])>10.,"Waiting advances village time and brings the bus into view")
  for i in 350:move_bus(.05)
  check(stop_idx==12,"Service drives into Kallumala")
  print("Bus line length ",line.path.get_baked_length()," platforms ",landings," posters ",matched," commuters ",staff," failures ",failures)
  get_tree().quit(failures)
 func south_platform(line):
  var site=courts.filter(func(c):return c.center.distance_to(house_sites[1])<.05).front()
  var seat=Platforms.bench(self,0)
  var queue=passengers.calls.filter(func(c):return c.start==0).front()
  var clear=true
  for point in [line.posts[0],line.posts[7],seat,queue.home,route[0],route[7]]:
   clear=clear and absf((point-site.gate).dot(site.right))>site.half+5.
  check(clear,"Home approach clear of both southern platforms, queue and stopped coach")
  check(walls.get_children().any(func(o):return o.shape is BoxShape3D and o.position.distance_to(seat+UP*.275)<.015 and o.shape.size.is_equal_approx(Vector3(.48,.55,2.6))),"Southern bench collision follows the new seat")
  var open=true
  var query=PhysicsShapeQueryParameters3D.new()
  query.shape=actor.get_child(0).shape
  query.collision_mask=1|2|4|16
  var world=get_world_3d().direct_space_state
  for lateral in [-.94,0.,.94]:
   for i in 19:
    var at=site.gate+site.front*(i*.18-.72)+site.right*lateral
    at.y=surface_height(at.x,at.z)
    query.transform=Transform3D(Basis.IDENTITY,at+UP*1.06)
    if not world.intersect_shape(query,1).is_empty():
     print("Blocked approach ",at)
     open=false
  check(open,"Player capsule crosses the full width of the home entrance to the road")
  g_place(seat+Vector3(.68,.04,-1.08))
  check(active=="Bench" and bench_location.distance_to(seat)<.02,"Southern bench remains usable away from timetable")
  for model in ["privatebus","bus"]:
   select_service(model)
   passengers.reset()
   queue.m.root.show()
   stop_idx=0
   bus.global_transform=traffic_brain.pose(traffic_brain.coach,line.stops[0])
   bus_body.global_transform=bus.global_transform
   bus_wait=9.
   bus_speed=0.
   bus_door=1.
   await get_tree().physics_frame
   g_place(Vector3(-15.,0.,10.))
   var land=safe_landing(bus_art,bus_entry(bus_art),2.36)
   check(land!=null and road_distance(land.x,land.z)>3. and bank_clearance(land.x,land.z,.32,.32)>0. and queue.home.distance_to(land)<.95,model+" south stop aligns the waiting rider and door on a clear dry verge")
   for i in 185:passengers.transport_bus(.05)
   check(queue.state=="ride",model+" passenger boards at relocated Kadavu South")
   passengers.reset()
 func g_place(q):
  leave_vehicle(q)
  update_prompt()
func _init():call_deferred("go")
func go():root.add_child(Trial.new())
