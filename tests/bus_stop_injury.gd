extends SceneTree

# Use an isolated save. Real Bullet contact, bus queue, helper and rain rigs.
const DT=1./30.
var failures=0
func _initialize():run.call_deferred()

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await physics_frame
 g.test=true
 g.arrival.cancel(g)
 g.day=1
 g.mins=720.
 g.board.clear()
 var s=g.incidents
 s.restore({})
 var r=g.passengers.calls[0]
 var m=r.m
 g.passengers.reset_one(r)
 m.root.show()
 var first=null
 for w in g.walker:
  if not first and not w.m.profile.child:
   first=w.m
   w.abode=false
   first.root.show()
   first.root.position=r.home+Vector3(1.35,0.,.87)
  else:w.m.root.hide()
 g.presence.rows.clear()
 var bike=g.riding.machines[1]
 g.mode="moto"
 g.riding.active=bike
 bike.art.global_transform=Transform3D(Basis(Vector3.UP,PI),r.home+Vector3.BACK*1.39)
 g.actor.position=bike.art.position
 g.hero.root.position=g.actor.position
 var canopy=g.umbrellas._build(m)
 g.umbrellas._step(m,1.,true,false)
 g.umbrellas.apply(g,m,DT)
 check(canopy.node.visible and not m.hands[1].visible,"waiting with a canopy")
 var raw={"other":m.root,"velocity":Vector3.FORWARD*4.8}
 s.committed(g,"bullet","bullet",bike.art,"Pedestrian",raw)
 check(raw.get("walker_hit",false) and s.aid.runs.size()==1,"motorcycle impact at the bus stop with a witness")
 var report=s.cases.open_cases.front()
 var held=true
 for i in 195:
  s.people.clear_pose()
  g.game_time+=DT
  g.passengers.wait_pose(r,DT)
  g.umbrellas.apply(g,m,DT)
  s.aid.tick(g,s,DT)
  s.people.tick(g,DT)
  s.recovery.tick(g,s.people,DT)
  if i>54:
   held=held and s.people.can_help(m.root) and not canopy.node.visible and m.hips.global_position.y-m.root.global_position.y<.34
 check(held and report.get("bystander",false),"still grounded and helpable 6.5 seconds later after bystander assistance")
 g.bus_wait=9.
 g.bus_speed=0.
 g.bus_door=1.
 g.stop_idx=r.start
 g.bus.position+=m.root.position-g.bus_art.to_global(Vector3(0.,0.,g.bus_entry(g.bus_art)))
 check(g.passengers.can_transfer() and not g.passengers.can_enter(r),"injured passenger cannot board an arriving bus")
 g.mode="foot"
 g.riding.active=null
 g.actor.global_position=m.root.global_position+Vector3.LEFT
 g.hero.root.global_position=g.actor.global_position
 check(s.people.help(g,m.root),"player can dismount and help")
 for i in 96:
  s.people.clear_pose()
  g.game_time+=DT
  s.people.tick(g,DT)
  s.recovery.tick(g,s.people,DT)
 check(not s.people.active(m.root) and g.passengers.can_enter(r),"released to board after standing")
 s.people.clear_pose()
 var data=s.recovery.snapshot()
 s.recovery.restore(data)
 var conditions=s.recovery
 for rain in [false,true]:
  g.pose(m,.5,0.)
  g.umbrellas._step(m,1.,rain,false)
  g.umbrellas.apply(g,m,DT)
  var free=m.hands[0 if rain else 1]
  var start=free.global_position
  var anchor=m.feet[0].global_position
  var grip=canopy.node.to_local(m.hands[1].global_position)
  var pose=canopy.node.transform
  conditions.tick(g,s.people,DT)
  var dx=start.distance_to(free.global_position)
  check(dx>.14 and anchor.distance_to(m.feet[0].global_position)<.001 and conditions.status(g,m.root).hours>0,"idle rib guard with planted feet after save restore, umbrella %s, wrist motion %.3f"%[rain,dx])
  if rain:check(canopy.node.visible and grip.distance_to(canopy.node.to_local(m.hands[1].global_position))<.001,"umbrella handle follows the gripping wrist")
  s.people.clear_pose()
  check(start.distance_to(free.global_position)<.001 and pose.is_equal_approx(canopy.node.transform),"no wrist or canopy drift")
 g.mins+=720.
 conditions.tick(g,s.people,DT)
 check(conditions.records.is_empty() and not m.has("recovery_pace") and not s.people.joints,"normal idle resumes after healing")
 print("Bus stop injury failures ",failures)
 quit(int(failures>0))
