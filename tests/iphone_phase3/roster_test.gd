# Run with a fresh profile and the Phase 3 pack including --lab-roster.
extends SceneTree
const Hours=preload("res://school_hours.gd")
const DT=1./24.

func _initialize():run.call_deferred()

func _visible(s):
 var ids=[]
 for i in s.people.people.size():
  if s.people.people[i].root.visible:ids.append(i)
 return ids

func run():
 root.size=Vector2i(725,331)
 var g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.safe=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 var s=g.school
 s.web_runtime=true
 # Keep any weekday pupils still walking to the exit.
 g.mins=Hours.DISMISSAL+4.
 s._plan_roster(g)
 var ok=s.lab_roster and s.lab_campus and s.roster.size()==s.Cast.N
 g.mins=949.
 g.weather_amount=0.
 g.raining=false
 g.speed=0.
 g.pos=s.CAMPUS+Vector3.BACK*52.
 s.tick(g,DT)
 ok=ok and s.people.lab_builds==0
 g.pos=s.CAMPUS+Vector3.BACK*50.
 for i in 13:
  await process_frame
  s.tick(g,DT)
  s.tick(g,DT)
  ok=ok and s.people.lab_builds==i+1 and _visible(s).is_empty()
 ok=ok and s.ready and not s.nearby
 g.pos=s.TOUCHLINE
 s.tick(g,DT)
 var team=s.lineup.duplicate()
 team.append(s.FIRST)
 team.sort()
 print("At games ",_visible(s)," wanted ",team)
 ok=ok and _visible(s)==team and s.stage=="Games"
 var identities={}
 for i in team:
  var m=s.people.people[i]
  identities[i]=m.root
  ok=ok and m.profile.seed==s.Cast._profile(i).seed and m.root.name=="School · "+s.Cast.NAMES[i]
 s.join(g,"Football",true)
 s.tick(g,DT)
 ok=ok and s.playing and s.watching and _visible(s)==team
 s.leave(g,"Test finished")
 s._regroup(g)
 g.weather_amount=1.
 g.raining=true
 s.tick(g,DT)
 ok=ok and s.shelter and _visible(s)==team
 g.pos=Vector3.ZERO
 s.tick(g,DT)
 ok=ok and not s.nearby and _visible(s).is_empty()
 # Re-entering must reuse all private pose rigs, even after a rotation.
 g.pos=s.COURT
 s.tick(g,DT)
 ok=ok and s.people.lab_builds==13 and _visible(s)==team
 g.mins=Hours.LAST_GAME+12.
 s.tick(g,DT)
 ok=ok and _visible(s).is_empty()
 # A weekday before dismissal still requires the entire class.
 g.day+=1
 g.mins=590.
 g.weather_amount=0.
 g.raining=false
 for i in 32:
  await process_frame
  s.tick(g,DT)
 ok=ok and s.ready and s.stage=="Lessons" and s.people.lab_builds==45
 for i in team:ok=ok and identities[i]==s.people.people[i].root
 print("At lessons ",_visible(s).size()," present, ",s.people.lab_builds," loaded")
 ok=ok and _visible(s).size()==45
 g.free()
 if ok:print("PASS school approach, register, weather, exit, return, dismissal and next-day classes")
 else:push_error("School roster checks failed")
 quit(0 if ok else 1)
