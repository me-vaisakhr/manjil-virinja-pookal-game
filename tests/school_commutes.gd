extends SceneTree
const Hours=preload("res://school_hours.gd")

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var s=g.school
 g.leave_vehicle(s.ENTRANCE)
 var checks=0
 var handoffs={}
 var homes=g.households
 # Approach the school long enough for the nearest household routes to stream.
 for i in 36:homes.tick(g,.04)
 assert(homes.pupils.size()==Hours.ROLL)
 for day in [1,6,7]:
  g.day=day
  g.raining=day==7
  g.weather_amount=.9 if g.raining else 0.
  var start=525 if Hours.weekday(day) else 900
  var total=0
  for i in Hours.ROLL:
   if Hours.attends(day,i):total+=1
  assert(total==(40 if day==1 else 12))
  for interval in [[start-1,start+16],[929,942],[1039,1052]]:
   for j in (interval[1]-interval[0])*10:
    g.mins=interval[0]+j*.1
    s.tick(g,.04)
    if day==1:homes.tick(g,.04)
    for i in Hours.ROLL:
     var arrive=Hours.arrival(day,i)
     var leave=Hours.dismissal(day,i)
     var expected=Hours.attends(day,i) and g.mins>=arrive and g.mins<leave
     assert(s.on_campus(i)==expected,"Pupil %d at %d, %.2f"%([i,day,g.mins]))
     if expected and minf(g.mins-arrive,leave-g.mins)<.1:
      assert(s.walkers[i].p.distance_to(s.ENTRANCE)<1.5,"Missing gate handoff")
     if day==1:
      var kid=homes.pupils[i]
      if expected:assert(kid.m==null,"Child in school and on road")
      elif (arrive-g.mins>=0. and arrive-g.mins<.15) or (g.mins-leave>=0. and g.mins-leave<.15):
       assert(kid.m and kid.m.root.visible and kid.m.bag.visible,"Missing child on the road at "+str(g.mins))
       assert(kid.m.root.position.distance_to(s.ENTRANCE)<1.6)
       assert(kid.who==s.Cast.NAMES[i])
       var pupil=s.people.people[i]
       assert(kid.m.profile.seed==pupil.profile.seed and kid.m.profile.height==pupil.profile.height)
       handoffs[Vector2i(i,int(g.mins>=leave))]=true
     checks+=1
   # Approaching during a school run must reconstruct the same walkers.
   var target=(interval[0]+interval[1])*.5
   g.leave_vehicle(Vector3.ZERO)
   g.mins=target
   s.tick(g,.04)
   for i in Hours.ROLL:assert(not s.on_campus(i))
   g.leave_vehicle(s.ENTRANCE)
   s.tick(g,.04)
   for i in Hours.ROLL:
    assert(s.on_campus(i)==(Hours.attends(day,i) and target>=Hours.arrival(day,i) and target<Hours.dismissal(day,i)))
 assert(handoffs.size()==Hours.ROLL*2)
 print("PASS ",handoffs.size()," gate crossings with one pupil rig, matching name, profile and sanji")
 print("PASS ",checks," school gate checks across lessons, weekend games, rain, dismissal and streaming")
 quit()
