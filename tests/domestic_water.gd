extends SceneTree

func _initialize():run.call_deferred()

func home(g):
 var w=g.well
 var court=g.courts.filter(func(c):return c.center==g.house_sites[1])[0]
 var point=w.base.position
 var d=point-court.center
 var depth=d.dot(court.front)
 assert(depth-w.HALF>3.49 and depth+w.HALF<court.d-.23)
 assert(absf(d.dot(court.right))-w.HALF>court.half+.34)
 # Test the entire frame against the real solid walls, including the
 # player well which is independent of the neighbours' water fixtures.
 var q=PhysicsShapeQueryParameters3D.new()
 q.shape=BoxShape3D.new()
 q.shape.size=Vector3(1.49,2.66,1.49)
 q.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*1.36)
 q.collision_mask=1
 for hit in g.get_world_3d().direct_space_state.intersect_shape(q):
  var piece=hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
  assert(piece==w.block,"Well frame overlaps "+str(piece.position))
 assert(g.clear_old_position(point)==g.new_markers.Well+Vector3.UP*.04)
 g.pos=point+court.front*1.28+Vector3.BACK*1.13
 g.actor.position=g.pos
 g.update_prompt()
 assert(g.active!="Well" and not w.reachable(g.pos))
 # Walk from the open gate, passing the veranda steps on the garden side.
 var end=g.new_markers.Well
 g.actor.position=Vector3(end.x,.43,court.gate.z)
 for frame in 130:
  if g.actor.position.z<=end.z+.03:break
  g.actor.velocity=Vector3(0,-1.7,-2.)
  g.actor.move_and_slide()
 g.pos=g.actor.position
 g.update_prompt()
 assert(g.pos.distance_to(end)<.08 and g.active=="Well","Gate walk stopped at %s (%s)"%[g.pos,g.active])
 g.interact()
 assert(w.busy)
 for frame in 360:
  if not w.busy:break
  w.step(g,1./60.)
  assert(not w.blocks(g.actor.position))
 assert(g.flags.get("water",false))
 g.pos=Vector3(-7.63,.35,19.65)
 g.actor.position=g.pos
 g.update_prompt()
 assert(g.active=="Flowers","Well shadows the hibiscus")
 g.interact()
 print("PASS home well, wall clearance, approach, bucket and hibiscus")

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 home(g)
 var water=g.yard_water
 var wells=0
 var taps=0
 var seen={}
 var obstructions=0
 var query=PhysicsShapeQueryParameters3D.new()
 query.collision_mask=1|2|4|16
 query.shape=g.actor.get_child(0).shape
 query.exclude=[g.actor.get_rid()]
 var peak_taps=0
 var check_fixture=PhysicsShapeQueryParameters3D.new()
 check_fixture.collision_mask=1
 check_fixture.exclude=[g.actor.get_rid()]
 for row in water.sites+water.regional:
  var i=row.house
  assert(not seen.has(i))
  var outer=i>=1000
  if outer:
   var lot=g.frontages[i-1000]
   assert(lot.kind=="house" and lot.regional and not row.well and row.court.center==lot.center)
  else:assert(g.VILLAGE_PLAN[i].size()==4)
  seen[i]=true
  if row.well:wells+=1
  else:taps+=1
  var point=row.point
  var court=row.court
  var depth=(point-court.center).dot(court.front)
  var side=(point-court.center).dot(court.right)
  var rad=row.block.shape.size.x*.5
  assert(depth-rad>(3.23 if outer else 3.4) and depth+rad<court.d-.15 and absf(side)-rad>court.half+.34)
  var pos=point+(row.frame.basis.z if outer else row.base.global_basis.z)*(rad+.45)
  pos.y=g.surface_height(pos.x,pos.z)+.04
  # On a slope the rounded bottom touches the high side before the
  # capsule centre reaches the sampled terrain level.
  g.actor.position=pos+Vector3.UP*.6
  # This survey teleports between distant plots with game physics paused.
  # The web streamer can need a second frame at a chunk boundary. Probe
  # without moving, then run the same collision and slope checks below.
  if g.stream_terrain:
   g.pos=g.actor.position
   for tick in 3:
    await g.survey.stream(g)
    await physics_frame
    if g.actor.move_and_collide(Vector3.DOWN*1.1,true):break
  var floor_hit=g.actor.move_and_collide(Vector3.DOWN*1.1)
  if not floor_hit or floor_hit.get_collider()!=g.floor_forms or floor_hit.get_normal().y<cos(g.actor.floor_max_angle):
   print("Bad floor at house ",i," ",pos," ",floor_hit.get_normal() if floor_hit else null)
   obstructions+=1
   continue
  pos=g.actor.position+Vector3.UP*.015
  query.transform=Transform3D(Basis.IDENTITY,pos+Vector3.UP*.868)
  g.actor.position=pos
  g.pos=pos
  for hit in g.get_world_3d().direct_space_state.intersect_shape(query):
   var piece=hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
   print("Approach blocked at house ",i,": ", hit.collider," shape ",hit.shape, " ",piece.shape," at ",piece.position, " wall? ",hit.collider==g.walls," floor? ",hit.collider==g.floor_forms," pos ",pos)
   obstructions+=1
  check_fixture.shape=row.block.shape
  check_fixture.transform=row.block.global_transform
  for hit in g.get_world_3d().direct_space_state.intersect_shape(check_fixture):
   if hit.collider==g.floor_forms:continue
   var body=hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
   if body==row.block:continue
   print("Supply blocked at house ",i," by ",body.get_meta("property","other"), " ",body.position," supply ",point)
   obstructions+=1
  g.update_prompt()
  if g.active!="YardWater":
   print("Missed interaction: ",i," ",g.active," ",g.prompt," pos ",pos)
   obstructions+=1
   continue
  if outer:
   var n=water.nearby.find(row)-water.sites.size()
   peak_taps=maxi(peak_taps,water.field.visible_instance_count)
   assert(n>=0 and n<water.field.visible_instance_count)
   if DisplayServer.get_name()!="headless":assert(water.field.get_instance_transform(n).is_equal_approx(row.frame))
  g.stamina=43.
  g.interact()
  for j in 30:water.tick(g,1./30.)
  assert(water.active==row and row.tile.visible)
  if outer:assert(water.pour.visible and water.pour.global_transform.is_equal_approx(row.frame))
  if row.well:
   assert(row.pail.position.y<.15 and row.line.scale.y>1.45)
   assert(row.pail.position.y+.245<water.LEVEL)
   assert(row.line.position.distance_to(row.pail.transform*(Vector3.UP*water.KNOT))<.0001)
   assert((row.line.transform*Vector3.UP).distance_to(water.HUB-Vector3.BACK*water.R)<.0001)
  else:assert(row.stream.visible)
  g.pos=court.gate
  water.tick(g,.05)
  assert(not water.active and g.stamina==43. and not water.prompt(g))
  g.pos=pos
  water.use(g)
  for j in 100:water.tick(g,1./30.)
  assert(not water.active and g.stamina==55.)
  if outer:assert(not water.pour.visible)
  if row.well:assert(row.pail.position.y>.8 and row.tile.visible)
  else:assert(not row.stream.visible and row.tile.position.y>.45)
 print(wells," wells, ",taps," taps, ",obstructions," overlaps. Peak taps in regional batch: ",peak_taps)
 var expected=g.frontages.filter(func(f):return f.kind=="house" and f.get("regional",false)).size()
 assert(expected>150 and expected==water.regional.size() and peak_taps<expected)
 assert(wells>0 and taps>0 and seen.size()==13+expected and obstructions==0)
 print("PASS village water fixtures, approaches, interruption and energy")
 quit()
