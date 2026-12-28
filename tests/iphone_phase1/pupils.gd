extends SceneTree
# Use a fresh save directory per run. Run both with and without --lab-pupils.
var failures=0
func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 l.safe=true
 l.phone=false
 l.preferences={"mode":"smooth","scale":60,"distance":32,"shadows":false,"adaptive":true,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 var active=OS.get_cmdline_user_args().has("--lab-pupils")
 var k=g.households
 g.day=1
 g.mins=943.915
 var a=k.pupils[7]
 var h=k.families[a.family]
 k._prepare(g,h)
 var task=k.Day.update(h,a,g.day,g.mins)
 check(not g.test and task=="Walking home","Ordinary dismissal schedule without test mode")
 var at=a.world
 var pupil=g.school.Cast._profile(a.pupil)
 var count=k.lab_pupil_count
 for distance in [16.,14.,9.,11.,14.,25.]:
  await process_frame
  g.actor.position=at+Vector3.RIGHT*distance
  g.pos=g.actor.position
  g.cam.position=g.actor.position+Vector3.UP
  k.visible.clear()
  k.clock+=.061
  k._update(g,h,a,false)
  if distance==25.:
   check(not a.m and k.lab_pupil_count==count,"Departure releases model")
   break
  var lite=active and distance>12.
  check(a.m!=null and a.m.has("lab_pupil")==lite,"Expected detail at %.1f m"%distance)
  if not a.m:break
  check(a.m.root.position.is_equal_approx(at) and a.m.profile.seed==pupil.seed and a.m.profile.height==pupil.height and a.m.bag.visible,"Position, identity and schoolbag persist")
  if distance==16.:
   g.journal.target={"kind":"resident","node":a.m.root,"subject":a}
   check(g.presence.registry.collect(g).any(func(row):return row.root==a.m.root and row.child and row.mobile),"Walker registered for traffic and collision avoidance")
   if lite:
    var triangles=0
    for part in a.m.root.find_children("*","MeshInstance3D",true,false):
     triangles+=part.mesh.surface_get_array_index_len(0)/3
    check(triangles>0 and triangles<1500 and not k.cast.templates.has(100+a.variant),"Light walker has %d triangles and no detailed template"%triangles)
    var swing=a.m.legs[0].rotation.x
    k.lab_pupils.pose(a,k.clock+.11,.11)
    check(absf(a.m.legs[0].rotation.x-swing)>.001,"Walking animation advances")
  check(g.journal.target.node==a.m.root,"Follow marker kept across swap")
  if distance==9.:check(a.m.has("head") and a.m.has("hands"),"Full rig before interaction")
 g.journal.target={}
 check(k.lab_pupil_builds==(2 if active else 0),"Hysteresis and opt-in")
 g.free()
 quit(failures)
