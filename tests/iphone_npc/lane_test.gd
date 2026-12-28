# Fresh save, iPhone CUT flags and --lab-lane. Drive the household clock
# separately so camera, player and passers-by can move independently.
extends SceneTree
const School=preload("res://school_cast.gd")
var g
var homes
var lane
var ok=true

func _initialize():run.call_deferred()

func check(condition,message):
 if not condition:
  ok=false
  push_error(message)

func update_walker(h,a):
 homes.clock+=1./24.
 homes.visible.clear()
 homes._update(g,h,a,false)

func draw(stages):
 await process_frame
 var before=lane.parts
 lane.tick(g)
 lane.tick(g)
 check(lane.parts==before+stages,"Wrong number of detail steps in a draw")
 check(lane.compact.size()<=2,"More than two detailed walkers")

func exercise():
 var a=homes.pupils[23]
 var h=homes.families[a.family]
 var proxy=homes.lab_pupils
 check(not proxy.walker(homes.pupils[4],"Walking home"),"Bus rider entered lane")
 check(not proxy.walker(h.family[0],"Walking home") and not proxy.walker(a,"Studying"),"Non-walker entered lane")
 check(proxy.walker(a,"Walking to school"),"Morning walk excluded")
 homes._prepare(g,h)
 g.mins=homes.Day.Hours.dismissal(g.day,a.pupil)+.5
 homes.Day.update(h,a,g.day,g.mins)
 var origin=a.world
 var far=origin+Vector3.RIGHT*9.
 g.pos=far
 g.actor.position=far
 g.cam.global_position=far
 var templates=homes.cast.templates.duplicate()
 var rigs=homes.lab_rig_builds
 await process_frame
 update_walker(h,a)
 check(a.m and a.m.has("lab_pupil"),"Missing distant walker")
 if not ok:return
 g.journal.target.node=a.m.root
 g.cam.global_position=origin+Vector3.RIGHT*4.
 await process_frame
 update_walker(h,a)
 check(lane.active.has(a.pupil) and a.m.has("school_light"),"Camera approach missed jointed walker")
 if not ok:return
 var anchor=a.m.root
 var body=a.m.body
 var bag=a.m.bag
 var actual=School._profile(a.pupil)
 var p=a.m.profile
 check(p.seed==actual.seed and p.height==actual.height and p.age==actual.age,"Wrong pupil identity")
 check(p.skin==School._profile(a.variant).skin and bag.mesh==g.school.people.bags[a.variant%5],"Wrong style or bag")
 check(g.journal.target.node==anchor and anchor.visible,"Lost tracked walker")
 await draw(0)
 g.cam.global_position=origin+Vector3.UP
 await draw(1)
 check(lane.pending.get("id")==a.pupil and body.visible,"Missing camera-only upgrade")
 if not ok:return
 var partial=lane.pending.m.root
 homes._release(a)
 check(not a.m and not lane.people[a.pupil] and lane.active.is_empty() and lane.pending.is_empty(),"Released walker still queued")
 await draw(0)
 check(not is_instance_valid(partial) and not is_instance_valid(anchor) and lane.lab_light==0,"Leaked cancelled rig")

 # Approach on foot, start a conversation while compact, then back away.
 g.cam.global_position=far
 g.pos=origin+Vector3.RIGHT
 g.actor.position=g.pos
 update_walker(h,a)
 anchor=a.m.root
 body=a.m.body
 bag=a.m.bag
 g.journal.target.node=anchor
 homes.Talk.speak(g,h,a)
 update_walker(h,a)
 var reaction=a.m.family_reaction
 var state=g.rng.state
 for i in 5:
  await draw(1)
  update_walker(h,a)
  check(body.visible==(i<4),"Premature or missing detail swap")
 check(a.m.has("anatomy") and a.m.root==anchor and a.m.bag==bag and bag.get_parent()==a.m.body,"Lost body or bag on upgrade")
 g.pos=origin+Vector3.RIGHT*6.
 g.actor.position=g.pos
 await draw(0)
 update_walker(h,a)
 check(a.m.body==body and body.visible and bag.get_parent()==body,"Failed to retire to compact walker")
 check(a.greet>0. and is_same(a.m.family_reaction,reaction) and a.m.root==g.journal.target.node,"Conversation interrupted")

 # Three close pupils compete for two slots. Only two should start.
 g.pos=origin
 g.actor.position=g.pos
 for id in [22,14]:
  var other=homes.pupils[id]
  lane.prepare(g,other,proxy.profile(other))
  other.m.root.position=origin+Vector3.RIGHT*(1. if id==22 else 2.)
 for i in 10:await draw(1)
 await draw(0)
 check(lane.compact.size()==2 and lane.pending.is_empty() and lane.lab_light==1,"Detail budget exceeded or underfilled")
 for id in [23,22,14]:homes._release(homes.pupils[id])
 check(lane.compact.is_empty() and lane.active.is_empty() and lane.lab_light==0,"Leaked lane slots")
 check(g.rng.state==state and homes.cast.templates==templates and homes.lab_rig_builds==rigs,"Lane changed RNG or built household templates")

func run():
 root.size=Vector2i(725,331)
 g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.safe=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 if g.lab_trace:g.lab_trace.set_physics_process(false)
 homes=g.households
 lane=homes.lane
 check(lane!=null,"Missing lane experiment")
 if ok:await exercise()
 print("Lane walker test passed=",ok)
 g.free()
 quit(0 if ok else 1)
