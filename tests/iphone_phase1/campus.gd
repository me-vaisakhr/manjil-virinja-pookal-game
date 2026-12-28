# Run headless against the lab PCK with -- --safe-gpu --iphone-start --lab-campus.
# Force only the Web scheduling branch. Keep the actual cast, timetable and
# one-allocation-per-frame limit, which are bypassed by g.test.
extends SceneTree

var failures=0
var stages=0

func _initialize():run.call_deferred()

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func progress(_label,_fraction):
 stages+=1
 await process_frame

func run():
 var g=load("res://village.tscn").instantiate()
 var s=g.school
 var l=g.distance_lod
 l.web=true
 l.phone=false
 l.safe=true
 l.preferences={"mode":"smooth","scale":60,"distance":32,"shadows":false,"adaptive":true,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 s.web_runtime=true
 check(s.lab_campus and not g.test and g.mins==940.,"Fresh B/D at school dismissal")
 var spawn=g.pos
 g.speed=0.
 for frame in 48:
  await process_frame
  s.tick(g,1./24.)
 check(s.people.people.is_empty(),"Idle at Rajan does not prepare hidden school rigs")
 g.pos=Vector3(-2.19,0.,-2.89)
 g.speed=4.7
 s.tick(g,1./24.)
 check(s.people.people.is_empty(),"Recorded sprint past the auto stays outside the school prefetch")
 g.pos=spawn
 g.speed=0.
 s.lab_campus=false
 s.tick(g,1./24.)
 check(s.people.people.size()==1,"A/C retains the first school allocation at spawn")
 s.lab_campus=true
 await process_frame
 s.tick(g,1./24.)
 check(s.people.people.size()==1,"Returning to the tea shop pauses unfinished prefetch")
 g.speed=11.1
 s.tick(g,1./24.)
 s.tick(g,1./24.)
 check(s.people.people.size()==2,"Vehicles get more lead, limited to one school rig per frame")
 g.speed=4.7
 g.pos=s.CAMPUS+Vector3.BACK*56.
 g.mins=120.
 await process_frame
 s.tick(g,1./24.)
 check(s.people.people.size()==2,"Closed campus stays dormant")
 g.mins=940.
 g.pos=s.CAMPUS+Vector3.BACK*57.49
 for frame in 41:
  await process_frame
  s.tick(g,1./24.)
  g.pos.z-=g.speed/24.
 check(not s.ready and s.people.people.size()==43,"Approach builds one actor per rendered frame")
 g.pos=s.ENTRANCE
 g.startup_progress=progress
 await s.resume_nearby(g)
 g.startup_progress=Callable()
 check(s.ready and s.nearby and stages==2 and s.people.people.size()==45,"Campus save fills only missing actors and resumes the timetable")
 check(s.on_campus(s.lineup[0]),"After-school players are present")
 g.pos=spawn
 s.tick(g,1./24.)
 check(not s.nearby and not s.on_campus(s.lineup[0]),"Leaving campus releases the active school cast from view")
 g.free()
 quit(failures)
