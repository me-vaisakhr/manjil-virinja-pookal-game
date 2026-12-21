extends SceneTree
func _initialize():check.call_deferred()
func check():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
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
 var total=0.
 g.show_map=true
 g.hud.queue_redraw()
 for frame in 4:await process_frame
 print("MAP ",g.hud.atlas.places.size()," labels")
 g.show_map=false
 g.hud.queue_redraw()
 for i in line.order.size():
  total+=fposmod(line.stops[line.order[i]]-line.stops[line.order[i-1]],line.path.get_baked_length())
 assert(absf(total-line.path.get_baked_length())<.1)
 for i in f.sites.size():
  var s=f.sites[i]
  assert(s.has_node("Laterite entrance"))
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
 quit()
