extends SceneTree
# Run against the web pack with isolated HOME. Exercise the shared village
# clock, real Jeep collision path, resident rigs and persisted game state.
var checks=0
var failures=0
const STEP=1./60.
const SLOT="user://road-recovery-check.json"
func check(ok,what):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",what)

func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.test=true
 g.day=4
 g.mins=620.
 g.board.clear()
 var system=g.incidents
 var rec=system.recovery
 var people=system.people
 rec.restore(null)
 check(rec.player(g).sprint and rec.records.is_empty(),"legacy save")
 g.mode="jeep"
 var art=g.jeep_art
 rec.hit_vehicle(g,art,4.)
 check(rec.player(g).hours==0,"minor scrape")
 var normal=-art.global_basis.z.normalized()
 system.committed(g,"jeep","jeep",art,"Obstacle",{"velocity":-14.*normal,
  "normal":normal,"point":art.to_global(Vector3(.45,.2,1.73))})
 check(rec.player(g).hours==72 and not rec.player(g).sprint,"severe impact")
 var early=rec.player(g).pace
 check(early<.7,"guarded pace")
 g.damage.repair(g,"jeep")
 system.cases.restore({})
 check(rec.player(g).hours==72,"repairs and closing a case do not heal")
 g.mode="foot"
 g.hero.root.show()
 g.pose(g.hero,STEP,.95)
 var hip=g.hero.hips.global_position
 var foot=g.hero.feet[0].global_position
 var hand=g.hero.hands[1].global_position
 var body=g.hero.body.transform
 rec.tick(g,people,STEP)
 check(g.hero.hips.global_position.distance_to(hip)<.001 and g.hero.feet[0].global_position.distance_to(foot)<.001,"pelvis and foot planted")
 check(g.hero.hands[1].global_position.distance_to(hand)>.1,"protective hand")
 people.clear_pose()
 check(g.hero.body.transform.is_equal_approx(body),"reversible pose")
 # Clothing updates may leave a small amount of scale on a hand.
 # Stress partial IK, then confirm no transform drift over 279 frames.
 var baseline=g.hero.hands[1].basis
 var stable=true
 var dt=1./30.
 for period in [4,5,7]:
  g.day=period
  var pace=g.WALK_PACE*rec.player(g).pace*clampf(g.hero.profile.height/178.,.65,1.)
  for i in 93:
   people.clear_pose()
   g.actor.position=Vector3(-48.5+i*dt*pace,0.,-13.35)
   g.actor.position.y=g.surface_height(g.actor.position.x,g.actor.position.z)
   g.pos=g.actor.position
   g.hero.root.position=g.pos
   g.hero.root.rotation.y=-PI*.5
   g.game_time+=dt
   g.pose(g.hero,dt,pace)
   g.finish_clothes(g.hero)
   g.hero.hands[1].basis=baseline.scaled(Vector3(1.00002,1.00001,1.00003))
   var before=g.hero.hands[1].transform
   rec.tick(g,people,dt)
   stable=stable and g.hero.hands[1].transform.is_finite()
   people.clear_pose()
   stable=stable and before.is_equal_approx(g.hero.hands[1].transform)
 check(stable,"guard pose preserves authored wrist transform through recovery")
 g.hero.hands[1].basis=baseline
 g.day=4
 rec.hit_walker(g,g.actor,13.)
 g.actor.position=Vector3(-48.,0.,6.)
 g.market_beat.tick(g,.05)
 var person=g.market_beat.people.porter
 rec.hit_walker(g,person.root,7.9)
 check(rec.status(g,person.root).hours==36,"porter identified")
 rec.assist(g,person.root)
 var reduced=rec.status(g,person.root).hours
 rec.assist(g,person.root)
 check(reduced==29 and rec.status(g,person.root).hours==reduced,"aid shortens recovery once")
 var c=g.traffic[3]
 g.inertia.jolt(c.art,Vector3.FORWARD,10.)
 rec.hit_vehicle(g,c.art,10.,c)
 check(c.get("recovery_pace",1.)<1. and rec.status(g,c.body).hours==36,"injured driver eases back into traffic")
 check(not g.traffic[1].has("recovery_pace"),"unrelated driver")
 g.save_game(SLOT)
 rec.restore(null)
 check(not c.has("recovery_pace"),"removed on restore")
 g.load_game(SLOT)
 rec.tick(g,people,STEP)
 check(rec.player(g).hours==72 and rec.status(g,c.body).hours==36,"actual game save/load")
 g.day+=1
 rec.tick(g,people,.5)
 check(rec.player(g).hours==48 and rec.player(g).pace>early,"sleep advances recovery")
 rec.hit_vehicle(g,c.art,6.,c)
 check(rec.player(g).hours==48,"onlookers unaffected")
 g.day+=1
 g.mins+=550.
 rec.tick(g,people,.5)
 check(rec.player(g).sprint and rec.player(g).pace>.9,"gradual return to running")
 check(not c.has("recovery_pace") and not c.art.has_meta(&"crew_strain"),"crew back to normal")
 var snapshot=rec.snapshot()
 g.day+=1
 rec.tick(g,people,STEP)
 check(rec.records.is_empty() and rec.player(g).pace==1.,"fully recovered")
 rec.restore({"player":{"grade":33,"start":100,"end":160},"x":{"grade":2,"start":{},"end":100},"y":{"grade":1,"start":700,"end":2000}})
 check(rec.records.is_empty(),"invalid saved injuries ignored")
 rec.restore(snapshot)
 rec.tick(g,people,STEP)
 check(rec.records.is_empty(),"stale records expire")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
 print("Road recovery ",checks," checks, ",failures," failures")
 quit(int(failures>0))
