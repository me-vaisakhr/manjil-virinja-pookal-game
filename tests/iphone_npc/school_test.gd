# Run from a fresh save with the Phase 3 All flags, with or without --lab-school.
extends SceneTree
const Hours=preload("res://school_hours.gd")
const DT=1./24.
var ok=true

func _initialize():run.call_deferred()

func check(condition,message):
 if not condition:
  ok=false
  push_error(message)

func visible_ids(s):
 var ids=[]
 for i in s.people.people.size():
  if s.people.people[i].root.visible:ids.append(i)
 return ids

func check_team(s,team):
 check(visible_ids(s)==team,"Wrong visible roster in "+s.stage)
 for i in team:
  var m=s.people.people[i]
  check(m.profile.seed==s.Cast._profile(i).seed,"Wrong school identity %d"%i)
  check(m.head.has_node("Portrait"),"Missing face attachment %d"%i)
  if i<s.FIRST:check(s.on_campus(i),"Lost school handoff %d"%i)

func check_detail(g,s,i):
 var cast=s.people
 var job=cast.phone_school
 var person=cast.people[i]
 var anchor=person.root
 var bag=person.bag
 var body=person.body
 var state=g.rng.state
 var cast_count=g.cast.size()
 var templates=g.households.cast.templates.duplicate()
 var camera=g.cam.global_position
 var start=g.pos
 # With other actors hidden, a flyby should cancel a partially built rig.
 for id in s.Cast.N:
  if id!=i:cast.hide_person(id)
 g.cam.global_position=Vector3.ZERO
 g.pos=anchor.global_position
 await process_frame
 job.update(g,cast)
 check(job.pending.get("id")==i and job.parts==1,"No pending job on approach")
 g.pos=Vector3.ZERO
 await process_frame
 job.update(g,cast)
 check(job.pending.is_empty() and job.upgrades==0,"Stale detail job on departure")
 # Camera proximity alone can trigger an upgrade. Two physics ticks in
 # one frame must never create two stages.
 g.cam.global_position=anchor.global_position+Vector3.UP
 for frame in 5:
  await process_frame
  job.update(g,cast)
  job.update(g,cast)
  check(job.parts==frame+2,"Incorrect number of steps on draw %d"%frame)
  if frame<4:check(cast.people[i].body==body and body.visible,"Early detail swap")
 var detail=cast.people[i]
 check(detail.has("anatomy") and job.upgrades==1 and cast.lab_light==12,"Detail unavailable")
 check(detail.root==anchor and not body.visible and detail.body.visible,"New root or two bodies")
 check(detail.bag==bag and bag.get_parent()==detail.body,"Bag missing after upgrade")
 cast.show_person(i,anchor.position,0.,"run",s.clock,1.,1)
 check(detail.team==1 and detail.bodice.material_override==cast.shirts[1],"Lost team dye")
 g.cam.global_position+=Vector3.RIGHT*7.
 await process_frame
 job.update(g,cast)
 check(cast.people[i]==detail,"Premature distance retirement")
 g.cam.global_position=Vector3.ZERO
 detail.recovery_pace=.8
 await process_frame
 job.update(g,cast)
 check(cast.people[i]==detail,"Retired during recovery")
 detail.erase("recovery_pace")
 await process_frame
 job.update(g,cast)
 check(cast.people[i]==person and body.visible and bag.get_parent()==body,"Failed return to light model")
 check(job.compact.is_empty() and cast.lab_light==13,"Leaked detailed actor")
 await process_frame
 check(not is_instance_valid(detail.body),"Retired body left behind")
 check(g.rng.state==state and g.cast.size()==cast_count and templates==g.households.cast.templates,"Detail job changed village cast or RNG")
 g.cam.global_position=camera
 g.pos=start
 s.tick(g,DT)

func run():
 root.size=Vector2i(725,331)
 var args=OS.get_cmdline_user_args()
 var light=args.has("--iphone-start") and args.has("--lab-school") and args.has("--lab-roster")
 var g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.safe=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 if g.lab_trace:g.lab_trace.set_physics_process(false)
 var s=g.school
 s.web_runtime=true
 g.mins=Hours.DISMISSAL+4.
 s._plan_roster(g)
 check(s.lab_roster and s.lab_campus and s.roster.size()==s.Cast.N,"Missing dismissal transfers")
 g.mins=949.
 g.weather_amount=0.
 g.raining=false
 g.speed=4.7
 g.pos=Vector3(-2.8,.45,-10.2)
 s.tick(g,DT)
 check(s.people.lab_builds==0,"School warmed before the approach")
 var templates=g.households.cast.templates.duplicate()
 var cast_count=g.cast.size()
 # Cross the recorded prefetch boundary, still outside the 48 m active area.
 for frame in 13:
  await process_frame
  g.pos=Vector3(-2.8,.45,-10.8).lerp(Vector3(-2.4,.45,-13.5),frame/12.)
  g.actor.position=g.pos
  var state=g.rng.state
  s.tick(g,DT)
  s.tick(g,DT)
  check(s.people.lab_builds==frame+1,"Expected one new school slot per draw at %d"%frame)
  check(s.people.lab_light==(frame+1 if light else 0),"Wrong lightweight count")
  check(g.rng.state==state and g.cast.size()==cast_count,"Warm changed village RNG or cast")
  check(visible_ids(s).is_empty(),"Visible school actor during prefetch")
  if light:check(g.households.cast.templates==templates,"Cold household template built on approach")
 check(s.ready and not s.nearby,"Roster did not finish before activation")
 var team=[s.FIRST]
 for j in 12:team.append(Hours.player(g.day,j))
 team.sort()
 for i in s.Cast.N:
  var m=s.people.people[i]
  check(m.has("unloaded")== (i not in team),"Wrong loaded slot %d"%i)
  check(m.get("school_light",false)==(light and i in team),"Wrong model type %d"%i)
 print("School approach ",s.people.lab_builds," slots, ",s.people.lab_light," light, new templates ",g.households.cast.templates.size()-templates.size())
 g.speed=0.
 g.pos=s.TOUCHLINE
 g.actor.position=g.pos
 s.tick(g,DT)
 check(s.stage=="Games" and s.sim!=null,"School game did not start")
 check_team(s,team)
 if light:
  await check_detail(g,s,team[0])
  check_team(s,team)
 s.join(g,"Football",true)
 s.tick(g,DT)
 check(s.playing and s.watching,"Could not watch the match")
 var key=InputEventKey.new()
 key.keycode=KEY_ENTER
 key.pressed=true
 s.key(g,key)
 s.tick(g,DT)
 check(s.playing and not s.watching,"Could not join the match")
 for j in 6:check(s.people.people[s.lineup[j]].team==int(j>=3),"Wrong football team")
 check_team(s,team)
 s.leave(g,"Test finished")
 s._regroup(g)
 g.weather_amount=1.
 g.raining=true
 s.tick(g,DT)
 check(s.shelter,"School failed to take shelter")
 check_team(s,team)
 g.pos=Vector3.ZERO
 s.tick(g,DT)
 check(not s.nearby and visible_ids(s).is_empty(),"School remained active after exit")
 g.pos=s.COURT
 g.actor.position=g.pos
 s.tick(g,DT)
 check(s.people.lab_builds==13,"Duplicate roster slots on return")
 check_team(s,team)
 g.mins=Hours.LAST_GAME+12.
 s.tick(g,DT)
 check(visible_ids(s).is_empty(),"People still visible after dismissal")
 g.day+=1
 while not Hours.weekday(g.day):g.day+=1
 g.mins=590.
 g.weather_amount=0.
 g.raining=false
 for frame in 64:
  await process_frame
  s.tick(g,DT)
  if s.ready and s.stage=="Lessons":break
 check(s.ready and s.people.lab_builds==s.Cast.N and s.stage=="Lessons","Missing weekday lessons")
 check_team(s,range(s.Cast.N))
 print("School test light=",light," lessons=",visible_ids(s).size()," passed=",ok)
 g.free()
 quit(0 if ok else 1)
