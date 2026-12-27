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
  if node is MeshInstance3D and node.material_override==g.architecture and Vector2(node.position.x,node.position.z).distance_to(Vector2(-11,-36))<.1:
   school=true
 if g.has_method("finish_terrain") and FileAccess.file_exists("res://shared_game.gd"):
  assert(g.plaster is StandardMaterial3D and g.plaster.vertex_color_use_as_albedo)
  assert(g.plaster.albedo_texture.get_width()==256 and not g.plaster.emission_enabled)
 assert(school)
 g.mins=before
 print("PASS school material at 20:04 ",g.architecture.get_class())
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
 assert(painted>=line.posts.size()*2+18)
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
 var original=g.hero.profile.duplicate(true)
 var origin=g.pos
 for style in [0,1,3,2]:
  var look=original.duplicate(true)
  look.footwear=style
  g.apply_appearance(look)
  var equipped=[g.hero.feet[0].mesh,g.hero.feet[1].mesh]
  for court in f.sites:
   for entry in [Vector3(0,0,24.8),Vector3(-7.6,0,19.)]:
    g.pos=court.to_global(entry)
    f._footwear()
    assert(g.hero.profile.footwear==style)
    if style!=2:
     assert(f.pair.visible and f.pair.get_parent()==court and f.pair.get_child_count()==2)
     for j in 2:assert(g.hero.feet[j].mesh!=equipped[j])
    else:assert(f.barefoot_site==null)
    g.pos=court.to_global(entry+(Vector3.BACK if entry.x==0 else Vector3.LEFT))
    f._footwear()
    assert(not is_instance_valid(f.pair) or not f.pair.visible)
    for j in 2:assert(g.hero.feet[j].mesh==equipped[j])
 g.pos=origin
 g.apply_appearance(original)
 print("PASS player footwear at both gates, all styles and nine sites")
 for i in f.sites.size():
  var s=f.sites[i]
  assert(s.has_node("Laterite entrance"))
  # A direct arrival must be fully staffed before the first frame.
  f.visit(s,8.)
  assert(f.prayers.leaders[i] and f.prayers.leaders[i].site_id==i)
  if i%3==0:
   assert(s.has_node("Lectern"))
   var father=f.prayers.leaders[i]
   var parish_time=g.mins
   for u in [1.,4.5,8.,13.,17.,22.,23.8]:
    g.mins=302.+u*896./149./24.
    f.prayers.duty(father,u,.016)
    if u==8.:assert(father.root.position.x<-.8 and not father.beads.visible)
    if u==17.:assert(father.root.position.z>-1.2 and father.beads.visible)
    if u in [1.,8.,17.,23.8]:
     assert(absf(father.feet[0].global_position.y-father.feet[1].global_position.y)<.005)
   assert(father.root.position.distance_to(father.at)<.01)
   g.mins=parish_time
   print("PASS parish round and planted feet ",i)
  if i%3==1:
   var was_raining=g.raining
   g.mins=318
   for wet in [false,true,false]:
    g.raining=wet
    f.pose(f.clock+.02)
    assert(s.get_node("ExposedWicks").visible==(not wet))
    assert(s.get_node("Lamplight").visible and s.get_node("LampBloom").visible)
   g.mins=600
   f.pose(f.clock+.02)
   assert(not s.get_node("ExposedWicks").visible)
   g.raining=was_raining
   print("PASS temple rain ",i)
   var priest=f.prayers.leaders[i]
   for phase in [4.,8.,14.,22.,25.,32.,39.]:
    g.mins=302.+phase*(28./3.)/40.
    f.prayers.duty(priest,phase,.016)
    assert(priest.root.visible and priest.tray.visible and not priest.lamp.visible)
    assert(priest.hands[1].global_transform.is_finite())
    if phase==8.:
     assert(priest.root.position.is_equal_approx(f.prayers.PREP))
     assert(priest.flowers.filter(func(petal):return petal.visible).size()==3)
    if phase==25.:
     assert(priest.root.position.is_equal_approx(f.prayers.OFFER))
     for j in 5:assert(priest.flowers[j].position.is_equal_approx(f.prayers._offering(j)))
    if phase==32.:assert(priest.root.position.is_equal_approx(f.prayers.STEPS))
   g.mins=331.
   f.prayers.duty(priest,1.,.016)
   assert(priest.lamp.visible and not priest.tray.visible)
   g.mins=720.
   f.prayers.duty(priest,1.,.016)
   assert(not priest.root.visible and not priest.flowers[0].visible)
   print("PASS flower preparation, offering, blessing and lamp service ",i)
   if i==1:
    var visitors=f.prayers
    var old_seed=visitors.seed0
    visitors.seed0=42
    for j in [2,3,4]:
     var person=visitors.people[j]
     var reached=false
     var departed=false
     var previous=INF
     for sample in 2400:
      g.mins=310.+sample*.1
      visitors.visit(person,s,i,j,f.clock,.4)
      if not person.root.visible:continue
      var z=person.root.position.z
      if not reached:
       assert(z>=person.at.z-.001 and z<=previous+.001)
       reached=absf(z-person.at.z)<.001
      else:
       assert(z>=previous-.001,"Visitor backtracked toward lamp")
       if z>10.:
        departed=true
        break
      previous=z
     assert(reached and departed)
    visitors.seed0=old_seed
    print("PASS temple visitor walks including scooter rider")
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
  g.rain_cover.collect(g)
  var mask=g.rain_cover
  var check_rain=preload("res://rain_checks.gd")
  assert(mask.material==g.rain.draw_pass_1.material)
  assert(check_rain.dry(mask,s.to_global(Vector3(.7,1.65,2.4))))
  assert(not check_rain.dry(mask,s.to_global(Vector3(0,1.65,9.))))
  if i%3==1:
   for side in [-1,1]:
    assert(check_rain.dry(mask,s.to_global(Vector3(side*2.91,3.,4.74))))
    assert(check_rain.dry(mask,s.to_global(Vector3(side*4.739,1.5,3.3))))
   assert(not check_rain.dry(mask,s.to_global(Vector3(0,1.8,5.47))))
   assert(not check_rain.dry(mask,s.to_global(Vector3(0,5.4,2.4))))
  for house in g.holy_sites.plots[i].homes:
   var porch=Vector3(house.at.x,1.6,house.at.y)+Vector3.BACK.rotated(Vector3.UP,house.turn)*3.2
   assert(check_rain.dry(mask,s.to_global(porch)))
  print("PASS indoor rain cover ",i)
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
  if original.footwear!=2:assert(f.barefoot_site==s and g.hero.feet[0].mesh==f.bare[0])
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
 print("PASS prayer scenes, timed visits and Kallumala – Vettukad")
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
 var walked=0
 for i in f.sites.size():
  var site=f.sites[i]
  var plot=g.holy_sites.plots[i]
  for h in plot.homes:
   var forward=(site.global_basis*Basis(Vector3.UP,h.turn)).z
   var start=Vector3(h.end.x,g.surface_height(h.end.x,h.end.y)+.07,h.end.y)
   assert(g.road_distance(start.x,start.z)<3.66)
   g.leave_vehicle(start)
   g.pos=start
   if g.stream_terrain:await g.survey.stream(g)
   await physics_frame
   await physics_frame
   g.yaw=atan2(forward.x,forward.z)
   for frame in 2100:
    if frame%90==0:
     g.pos=g.actor.position
     if g.stream_terrain:await g.survey.stream(g)
     await physics_frame
    g.on_foot(1./60.,Vector2(0,1),false)
    if (g.actor.position-start).dot(-forward)>h.start.distance_to(h.end)+.18:break
   var p0=site.to_local(g.actor.position)
   print("VERANDA ",i," ",h.at," ",p0)
   assert(p0.y>.30 and p0.y<.45 and Vector2(p0.x,p0.z).distance_to(h.at)<3.3)
   walked+=1
 assert(walked==12)
 print("PASS road to veranda walks ",walked)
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
