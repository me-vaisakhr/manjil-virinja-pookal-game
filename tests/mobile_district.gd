extends SceneTree
# godot --headless --script res://tests/mobile_district.gd -- --phone
func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 var life=g.district_life
 assert(life.records.size()>150)
 assert(life.deferred_bodies and life.pool.is_empty() and life.present.is_empty())
 var state=g.rng.state
 var cast_size=g.cast.size()
 var walker_count=g.walker.size()
 var ids={}
 var visits=0
 g.mins=940.
 for i in range(1,g.districts.size()):
  var point=g.districts[i][1]
  g.actor.position=Vector3(point.x,g.surface_height(point.x,point.y),point.y)
  for frame in 16:
   await process_frame
   var before=life.pool.size()+life.present.size()
   for tick in 3:life.tick(g,.016)
   assert(life.pool.size()+life.present.size()<=before+1)
   var slots={}
   for w in life.present:
    assert(not slots.has(w.slot))
    slots[w.slot]=true
    assert(w.m.profile.child==w.child)
    assert(w.m.woman==(life.Looks.CAST[w.style][2]==1))
    assert(w.shade and w.m.root.visible)
    ids[w.m.root.get_instance_id()]=true
  assert(life.present.size()>=6)
  visits+=life.present.size()
  g.actor.position=Vector3(2400.,0.,2400.)
  life.tick(g,.016)
  assert(life.present.is_empty() and g.cast.size()==cast_size and g.walker.size()==walker_count)
  assert(life.pool.size()==ids.size() and ids.size()<=life.ADULT_LIMIT*2+2)
 assert(g.rng.state==state)
 assert(visits>ids.size())
 print("PASS district startup, one rig per frame, matching and reuse ",visits," visits with ",ids.size()," rigs")
 quit()
