extends SceneTree
func _initialize():check.call_deferred()
func check():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 for model in ["bus","privatebus"]:
  for slope in [-.14,.14]:
   var drive=preload("res://road_dynamics.gd").new()
   drive.setup(model)
   for frame in 300:drive.update(1./60.,0.,0.,false,false,slope,1.)
   assert(drive.speed==0. and drive.lateral==0.)
   for frame in 180:drive.update(1./60.,1.,0.,false,false,0.,1.)
   assert(drive.speed>.3)
 print("PASS bus hill hold and release")
 var f=g.feast
 var before=g.mins
 g.mins=1204
 g.update_life(.016)
 var school=false
 for node in g.get_children():
  if node is MeshInstance3D and node.material_override==g.plaster and Vector2(node.position.x,node.position.z).distance_to(Vector2(-11,-36))<.1:
   school=true
 if g.has_method("finish_terrain") and FileAccess.file_exists("res://shared_game.gd"):
  assert(g.plaster is StandardMaterial3D and g.plaster.vertex_color_use_as_albedo)
  assert(g.plaster.albedo_texture.get_width()==256 and not g.plaster.emission_enabled)
 assert(school)
 g.mins=before
 print("PASS school material at 20:04 ",g.plaster.get_class())
 var line=g.traffic_brain.service12
 assert(f.sites.size()==9 and line.order.size()==27)
 for id in line.posts.size():
  var lateral=absf((line.posts[id]-g.route[id]).dot(Vector3.UP.cross(line.forward(id))))
  assert(lateral>1.48,"stop board intrudes into lane "+str(id))
 print("PASS board clearance ",line.posts.size())
 var painted=0
 for label in g.find_children("*","Label3D",true,false):
  if not label.has_meta("paint_width"):continue
  var width=label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x*label.pixel_size
  assert(width>0. and width<=label.get_meta("paint_width")+.001)
  painted+=1
 assert(painted>=27*4+18)
 print("PASS ",painted," painted labels fit")
 var total=0.
 g.show_map=true
 g.hud.queue_redraw()
 for frame in 4:await process_frame
 print("MAP ",g.hud.atlas.places.size()," labels")
 for name0 in ["Grocery","Chayakada","Home","School","Post office","West Bazaar"]:
  assert(g.hud.atlas.places.any(func(item):return item[2]==name0),name0)
 print("PASS village map destinations")
 g.show_map=false
 g.hud.queue_redraw()
 var atlas=g.hud.atlas
 atlas.choose(Vector2(f.temple.position.x,f.temple.position.z),"Kallumala Krishna Temple")
 atlas.navigator.refresh(atlas,false)
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert(atlas.navigator.remaining>0. and atlas.navigator.visible_hint)
 atlas.clear_pin()
 for i in line.order.size():
  total+=fposmod(line.stops[line.order[i]]-line.stops[line.order[i-1]],line.path.get_baked_length())
 assert(absf(total-line.path.get_baked_length())<.1)
 for i in f.sites.size():
  var s=f.sites[i]
  assert(s.has_node("Laterite entrance"))
  if i%3==1:
   var gate=s.to_global(Vector3(1.05,1.18,25.))
   var prayer=s.to_global(Vector3(1.05,1.18,1.75))
   var ray=PhysicsRayQueryParameters3D.create(gate,prayer)
   var obstruction0=g.get_world_3d().direct_space_state.intersect_ray(ray)
   assert(obstruction0.is_empty(),str(obstruction0))
   var stop=g.holy_sites.plots[i].road
   for front in g.frontages:
    var lot=Vector2(front.center.x,front.center.z)
    assert(lot.distance_to(Geometry2D.get_closest_point_to_segment(lot,stop,Vector2(gate.x,gate.z)))>7.)
   print("PASS clear temple approach ",i)
  var boundary=0
  for box in s.get_node("Walls").get_children():
   if absf(box.position.z-25.)<.01:
    assert(absf(box.position.x)-box.shape.size.x*.5>1.5)
    boundary+=1
  assert(boundary==4)
  assert(s.position.distance_to(line.posts[18+i])<45.)
  var center=s.to_global(Vector3(0,0,15.))
  var p=Vector2(center.x,center.z)
  var obstruction=preload("res://separation.gd").obstacle(g,g.jeep,p,Vector2.RIGHT,Vector2(.91,1.83),p,Vector2.RIGHT)
  assert(obstruction=="Pedestrian courtyard")
  g.mins=330
  f.visit(s,8.)
  await physics_frame
  g.update_prompt()
  print("VISIT ",i," ",g.prompt)
  assert(g.active=="Court")
  g.flags.erase("kuri_day")
  var view=g.cam.global_transform
  g.interact()
  assert(f.scene_time==0.)
  for dt in [1.,3.,4.,1.5]:
   g._physics_process(dt)
   assert(g.cam.global_transform.is_finite())
  if i%3==1:assert(f.player_figure.kuri.is_visible_in_tree())
  var e=InputEventKey.new()
  e.keycode=KEY_ESCAPE
  e.pressed=true
  g._unhandled_input(e)
  assert(f.scene_time<0. and g.cam.global_transform.is_equal_approx(view))
  assert(not g.flags.has("kuri_day"))
  g.interact()
  g._physics_process(11.1)
  assert(g.flags.has("kuri_day")== (i%3==1))
  if i%3==1:
   assert(g.hero.kuri.visible)
   g.day+=1
   f.tick(.1)
   assert(not g.hero.kuri.visible)
   g.day-=1
  assert(f.scene_time<0.)
  for minute in range(280,388):
   g.mins=minute
   f.tick(.1)
  g.mins=1320
  f.tick(2.)
  assert(s.get_meta("opened")==0 and not f.prayers.leaders[i].root.visible)
  g.interact()
  assert(f.scene_time<0.)
 print("PASS prayer scenes, timed visits and Route 12")
 g.mins=960
 g.update_life(.016)
 for room in g.rooms:
  var u=2.81 if room.kind in ["CHAYA","STORES"] else 0.
  var entrance=room.center+room.rot*Vector3(u,0,6.15)
  entrance.y=g.surface_height(entrance.x,entrance.z)+.08
  g.in_house=false
  g.leave_vehicle(entrance)
  g.pos=entrance
  if g.stream_terrain:await g.survey.stream(g)
  await physics_frame
  await physics_frame
  g.yaw=atan2(room.rot.z.x,room.rot.z.z)
  for frame in 230:
   g.on_foot(1./60.,Vector2(0,1),false)
   if g.room_for(g.actor.position)==room.kind:break
  print("WALK ",room.kind," ",room.rot.inverse()*(g.actor.position-room.center))
  assert(g.room_for(g.actor.position)==room.kind,room.kind)
 print("PASS public doorways")
 g.yaw=0.
 g.leave_vehicle(Vector3(-4.8,.18,23.))
 g.pos=g.actor.position
 if g.stream_terrain:await g.survey.stream(g)
 await physics_frame
 await physics_frame
 for frame in 210:g.on_foot(1./60.,Vector2(-1,0),false)
 g.pos=g.actor.position
 print("HOME veranda ",g.pos)
 assert(g.pos.x< -8.35 and g.pos.x> -9.55)
 g.update_prompt()
 print("HOME prompt ",g.active)
 g.interact()
 g.update_life(.55)
 await physics_frame
 await physics_frame
 assert(g.swing and g.door_block.disabled)
 for frame in 93:g.on_foot(1./60.,Vector2(-1,0),false)
 g.update_life(.01)
 assert(g.in_house and g.actor.position.y>.3)
 print("PASS home gate, steps and door")
 g.in_house=false
 g.trails.book={}
 for pair in [[0,1],[3,2]]:
  var balance=g.cash
  g.trails.accept(g,pair[0],pair[1])
  for stop in 3:
   g.trails.book=JSON.parse_string(JSON.stringify(g.trails.book))
   assert(g.trails.book.tiffin.stop==stop)
   g.leave_vehicle(g.trails.target(g))
   g.update_goal()
   g.update_prompt()
   print("Tiffin ",g.task," ",g.active," ",g.objective)
   assert(g.active=="Tiffin" and g.task.begins_with("TIFFIN RUN"))
   if stop==2:g.trails.book.tiffin.elapsed=90. if pair[0]==0 else 91.
   g.interact()
  g.trails.handoff(g)
  g.trails.accept(g,0,1)
  assert(not g.trails.book.has("tiffin") and g.cash==balance+(18 if pair[0]==0 else 12))
  g.day+=1
 assert(g.trails.book.runs==2 and g.trails.book.best_run==90.)
 print("PASS tiffin routes, restore, bonus boundary and daily payout")
 quit()
