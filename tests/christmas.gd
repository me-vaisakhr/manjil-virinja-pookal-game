extends SceneTree

func _initialize():
 verify.call_deferred()

func verify():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.mins=330.
 var f=g.feast
 assert(f.sounds.size()==4)
 var args=OS.get_cmdline_user_args()
 if args.has("--safe-gpu") and not args.has("--desktop-safe"):
  var head=g.hero.head
  var near=head.get_node("Portrait")
  var far=head.get_node("DistantPortrait")
  assert(near.visibility_range_end==12. and far.visibility_range_begin==12.)
  assert(far.mesh.surface_get_array_index_len(0)<near.mesh.surface_get_array_index_len(0)/10)
  print("PASS recovery switches distant portrait detail per camera")
 if args.has("--phone") or args.has("--safe-gpu"):
  assert(f.band.members.is_empty() and f.shadows==null)
  assert(f.prayers.people.count(null)==8 and f.prayers.leaders.count(null)==9)
  var before=g.cam.global_position
  var seed0=g.rng.state
  var roster=g.cast.size()
  # The approach warms just one actor per rendered frame, even with catch-up ticks.
  g.cam.global_position=f.church.to_global(Vector3(0,1.,96.))
  for frame in 4:
   await process_frame
   f.pose(f.clock)
   f.pose(f.clock)
   assert(17-f.prayers.people.count(null)-f.prayers.leaders.count(null)+f.band.members.size()==frame+1)
  assert(g.cast.size()==roster and g.rng.state==seed0)
  g.cam.global_position=before
  print("PASS deferred worship and carol actors, frame limit and RNG isolation")
 else:
  assert(f.band.members.size()==7 and f.prayers.people.size()==8 and f.prayers.leaders.size()==9)
 assert(f.free_to_visit())
 var labels=["Christmas carol","Pulkoodu","Temple","Mosque","Tea shop"]
 var distance=[22.,7.,12.,10.,0.]
 for j in range(5):
  var event=InputEventKey.new()
  event.keycode=KEY_F6
  event.pressed=true
  g._unhandled_input(event)
  assert(g.actions.size()==5)
  assert(g.actions[j][0].begins_with(labels[j]))
  g.choose(j)
  var site=[f.church,f.church,f.temple,f.mosque,null][j]
  if j==0:
   assert(f.band.members.size()==7 and f.shadow_data.size()==21)
   assert(f.prayers.leaders[0] and f.church.has_node("Lectern"))
  if j==3:assert(f.prayers.people.count(null)==0)
  var p=g.actor.global_position
  if site:assert(site.to_local(p).distance_to(Vector3(0,.06,distance[j]))<.001)
  else:assert(p.distance_to(g.START)<.001)
  for tick in range(4):
   # The terrain streamer advances only once per draw. A slow teleport
   # can otherwise consume all four physics ticks in the same frame.
   await process_frame
   await physics_frame
   g._physics_process(1./60.)
  assert(g.actor.global_position.distance_to(p)<.25)
  assert(g.cam.global_position.is_finite())
  assert(g.actor.test_move(g.actor.global_transform,Vector3.DOWN*.42))
  print("Visit ",labels[j],"  ",p,"  ",g.active)
  g.muted=false
  f.tick(.016)
  if j in [0,2,3]:assert(f.sounds[[0,1,2,3][j]].playing)
  g.muted=true
  f.tick(.016)
  for a in f.sounds:assert(not a.playing)
 g.tea=true
 assert(not f.free_to_visit())
 g.tea=false
 for t in [0.,4.,8.,10.,18.,20.,22.,28.,31.999,32.]:
  f.pose(t)
  assert(f.group.position.z>=9.19 and f.group.position.z<=18.01)
  assert(f.group.global_transform.is_finite())
  for m in f.band.members:assert(m.head.global_transform.is_finite())
 var qibla=-f.mosque.global_basis.z
 assert(qibla.dot(Vector3(-.927,0,-.375))>.999)
 print("PASS   Christmas, prayers, sound, travel, return, blocking and route")
 quit()
