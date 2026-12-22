extends SceneTree
const Rain=preload("res://rain_reaction.gd")
const Rider=preload("res://rider.gd")
const Ride=preload("res://riding_checks.gd")
const DT=1./60.
const ROAD=Vector3(42.,0.,-19.)
var failures=0
var n=0
var weather=Rain.new()
var g

func _initialize():run.call_deferred()
func check(ok,why):
 n+=1
 if not ok:
  failures+=1
  if failures<9:printerr("FAIL ",why)

func at(p):
 g.leave_vehicle(p)
 g.hero.root.position=p
 g.pose(g.hero,DT,0.)
 g.rain_cover.collect(g)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 at(ROAD)
 var m=g.hero
 var w=g.walker[0]
 w.m.root.position=ROAD+Vector3.RIGHT
 w.m.root.show()
 g.pose(w.m,DT,0.)
 # Simulate two back-to-back web physics ticks before one rendered frame.
 var stream=g.stream_terrain
 g.stream_terrain=true
 g.last_visual_frame=Engine.get_process_frames()
 g.raining=true
 g.cycle=-1.
 g.weather_amount=1.
 g.weather_reaction.age=1.
 g._physics_process(DT)
 g._physics_process(DT)
 var before=m.head.transform
 g._process(2.*DT)
 check(g.weather_reaction.exposed and m.head.transform!=before,"rain pose survives frame catch-up")
 check(is_equal_approx(g.weather_reaction.age,1.+2.*DT),"rain clock advances once")
 g.weather_reaction.clear_pose()
 check(m.head.transform==before,"normal physics pose restored")
 g.stream_terrain=stream
 at(ROAD)
 w.m.root.position=ROAD+Vector3.RIGHT
 w.m.root.show()
 g.pose(w.m,DT,0.)
 var head=m.head.transform
 var hand=m.hands[0].global_position
 var other=w.m.head.transform
 var normal=m.face_anim.lids.get_blend_shape_value(0)
 g.raining=true
 g.weather_amount=1.
 g.umbrellas.requested=false
 var close=0.
 var flinch=0.
 var palm=INF
 var crowd=0.
 var seed0=g.rng.state
 for i in 400:
  weather.tick(g,DT)
  close=maxf(close,m.face_anim.lids.get_blend_shape_value(0))
  flinch=maxf(flinch,absf(m.head.rotation.x-head.basis.get_euler().x))
  palm=minf(palm,m.hands[0].global_position.distance_to(m.head.to_global(Vector3(0.,.156,-.16))))
  crowd=maxf(crowd,w.m.head.rotation.distance_to(other.basis.get_euler()))
  weather.clear_pose()
  check(m.head.transform==head and m.hands[0].global_position.distance_to(hand)<.00001,"restore pose")
 print("Rain measurements  blink ",close,", flinch ",flinch,", wrist distance ",palm,", NPC response ",crowd)
 check(g.rng.state==seed0,"no random numbers consumed")
 check(close>.88 and flinch>.22 and palm<.122 and crowd>.11,"exposed actors")
 check(is_equal_approx(m.face_anim.lids.get_blend_shape_value(0),normal),"reset eyelids")
 check(weather.spray and weather.spray.visible,"directional rain")
 g.umbrellas.requested=true
 g.umbrellas.apply(g,m,1.)
 weather.tick(g,DT)
 check(not weather.spray.visible and m.head.transform==head,"umbrella")
 g.umbrellas.requested=false
 g.umbrellas.apply(g,m,1.)
 weather.clear_pose()
 at(Vector3(46.,.3,-27.))
 weather.tick(g,DT)
 check(not weather.spray.visible and Rain.sheltered(g.rain_cover,m.head.global_position),"post office")
 weather.clear_pose()
 at(ROAD)
 # Capture the pose after seating. Idle motion has advanced since the road test.
 for cabin in ["jeep","bus","ride","drive"]:
  g.mode=cabin
  var seated=m.head.transform
  weather.tick(g,DT)
  check(not weather.spray.visible and not weather.exposed and m.head.transform==seated,"dry cabin "+cabin)
  weather.clear_pose()
 at(ROAD)
 g.mode="bike"
 g.speed=6.
 var grip=m.hands[0].global_transform
 weather.tick(g,DT)
 check(weather.spray.visible and m.hands[0].global_transform==grip,"cycle grip")
 weather.clear_pose()
 var machine=g.riding.machines[0]
 at(machine.art.to_global(Rider.start(machine.kind,1.))+Vector3.UP*.025)
 g.update_prompt()
 g.interact()
 Ride.step(g,108)
 check(g.mode=="moto" and machine.state=="ride","mounted")
 if g.mode=="moto":
  g.riding.control(g,KEY_V)
  g.riding.camera(g,DT)
  machine.speed=9.
  g.rain_cover.collect(g)
  var wrist=m.hands[1].global_transform
  var rest=g.cam.transform
  weather.age=0.
  var nod=0.
  for i in 120:
   weather.tick(g,DT)
   check(m.hands[1].global_transform==wrist,"steering remains seated")
   check(weather.spray.visible and weather.beads and weather.beads.visible,"moving first person")
   nod=maxf(nod,g.cam.rotation.distance_to(rest.basis.get_euler()))
   weather.clear_pose()
  check(g.cam.transform==rest and nod>.0001 and nod<.03,"subtle first-person duck and full camera recovery")
  check(weather.air_velocity.dot(m.root.global_basis.z)>5.,"rain toward the face")
  g.travel_view=false
  g.riding.camera(g,DT)
  weather.tick(g,DT)
  check(not weather.beads.visible and weather.spray.visible,"third person")
  weather.clear_pose()
 at(ROAD)
 var boatman=g.shuttle.oarsman
 boatman.root.position=ROAD+Vector3.RIGHT
 boatman.root.show()
 var oar=boatman.hands[0].global_transform
 var dry=boatman.head.transform
 weather.tick(g,DT)
 check(boatman.head.transform!=dry and boatman.hands[0].global_transform==oar,"ferryman keeps rowing")
 weather.clear_pose()
 g.raining=false
 weather.tick(g,DT)
 check(not weather.spray.visible and weather.joints.is_empty(),"sunshine")
 print("Rain reaction checks ",n,", failures ",failures)
 quit(int(failures>0))
