extends SceneTree

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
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
  if row.well:assert(row.pail.position.y<.15 and row.line.scale.y>1.45)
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
