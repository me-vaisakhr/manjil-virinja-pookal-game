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
  var p=g.actor.global_position
  if site:assert(site.to_local(p).distance_to(Vector3(0,.06,distance[j]))<.001)
  else:assert(p.distance_to(g.START)<.001)
  for tick in range(4):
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
