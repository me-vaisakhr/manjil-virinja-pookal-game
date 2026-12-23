extends SceneTree
# Run on the final game pack with an isolated HOME. Exercise the actual
# streamed seat pivots, hidden substitute driver and articulated controls.
const Fleet=preload("res://fleet.gd")
const Inertia=preload("res://inertia.gd")
const Cab=preload("res://cab_driver.gd")
const DT=1./60.
var checks=0
var failures=0

func check(ok,what):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",what)

func baked(g):
 var counts={"taxi":1,"saloon":2,"matador":3,"bus":7,"privatebus":7,
  "lorry":1,"goods":1,"classic":1,"auto":1,"pinkauto":1}
 for key in counts:
  var sim=Inertia.new()
  var art=Fleet.mount(g,key)
  var neck=art.get_node("DriverHead")
  var rest=neck.position
  var face=neck.get_child(0)
  var original=face.transform
  # No warm-up. Even first-frame contact has to affect the visible crew.
  sim.jolt(art,Vector3.FORWARD,11.)
  var after=sim.condition(art)
  check(after.injury=="Dazed" and after.count==counts[key],key+" crew")
  check(is_equal_approx(after.remaining,Inertia.recovery_time(11.)),key+" duration")
  for i in 8:sim.update_vehicle(art,DT)
  check(neck.position.z>rest.z+.05,key+" driver flung forward")
  for o in sim.sample(art).occupants:
   check(o.head.position.z>o.chest.position.z+o.stem.z+.04,key+" seated passenger")
  for i in 12:sim.update_vehicle(art,DT)
  check(neck.position.z<rest.z-.01,key+" driver rebounds")
  for i in 48:sim.update_vehicle(art,DT)
  check(neck.position.z>rest.z+.04 and not face.transform.is_equal_approx(original),key+" hunch after rebound")
  for i in 360:sim.update_vehicle(art,DT)
  check(sim.condition(art).count==0 and neck.position.distance_to(rest)<.0001 and face.transform.is_equal_approx(original),key+" settles")
  art.free()

func live(g):
 for key in ["taxi","saloon","matador","bus","auto","lorry"]:
  var sim=g.inertia
  var art=Fleet.mount(g,key)
  var driver=Cab.new()
  driver.setup(g,key,art,"Mohan")
  var m=driver.m
  var anchor=m.hips.global_position
  var head=m.head.global_position
  sim.jolt(art,Vector3.FORWARD,11.)
  check(sim.condition(art).count==sim.sample(art).occupants.size(),key+" live driver counted once")
  var max_move=0.
  var max_blink=0.
  var planted=true
  var grip=true
  for i in 75:
   sim.update_vehicle(art,DT)
   driver.traffic(DT,0.,0.,true,false)
   planted=planted and m.hips.global_position.distance_to(anchor)<.001
   for side in 2:
    var hand=driver.grip_mesh[side]
    grip=grip and hand.global_position.distance_to(art.to_global(driver.grip_points[side]))<.001
   if i<14:
    max_move=maxf(max_move,m.head.global_position.z-head.z)
    max_blink=maxf(max_blink,m.face_anim.lids.get_blend_shape_value(0))
  check(max_move>.055 and max_blink>.9,key+" flinch and blink")
  check(planted and grip,key+" hips and wheel grips")
  check(m.head.rotation.x<-.16,key+" driver bows head")
  for i in 360:sim.update_vehicle(art,DT)
  driver.traffic(DT,0.,0.,false,false)
  check(absf(m.head.rotation.x)<.1 and sim.condition(art).injury=="",key+" returns to driving")
  driver.clear()
  sim.states.erase(art)
  art.free()

func riders(g):
 # The pedal cycle's local forward axis is reversed. Both riders must
 # nevertheless react toward their own bars and leave no lingering injury.
 for key in ["bike","scooter","bullet"]:
  var sim=Inertia.new()
  var art=Fleet.mount(g,key)
  var m=g.hero
  var rest=m.body.transform
  var head=m.head.transform
  var cycle=key=="bike"
  sim.update_vehicle(art,DT)
  sim.rider_pose(art,m,cycle)
  sim.jolt(art,Vector3.BACK if cycle else Vector3.FORWARD,11.)
  check(sim.condition(art).count==1,key+" registered commuter")
  for i in 8:sim.update_vehicle(art,DT)
  sim.rider_pose(art,m,cycle)
  check(m.body.rotation.x<rest.basis.get_euler().x-.08,key+" toward bars")
  m.body.transform=rest
  m.head.transform=head
  art.free()
 # After leaving a seat, its previous occupant is no longer a casualty.
 var jeep=Fleet.mount(g,"jeep")
 var sim=Inertia.new()
 sim.apply_live(jeep,g.hero)
 sim.jolt(jeep,Vector3.FORWARD,8.)
 check(sim.condition(jeep).count==1,"first tick live Jeep occupant")
 for i in 320:sim.update_vehicle(jeep,DT)
 sim.jolt(jeep,Vector3.FORWARD,8.)
 check(sim.condition(jeep).count==0,"departed occupant excluded")
 jeep.free()

func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.test=true
 baked(g)
 live(g)
 riders(g)
 var art=Fleet.mount(g,"saloon")
 var sim=Inertia.new()
 sim.jolt(art,Vector3.RIGHT,5.9)
 check(sim.condition(art).count==0,"minor contact")
 sim.jolt(art,Vector3.RIGHT,8.)
 check(sim.condition(art).injury=="Bruised","moderate side impact")
 for i in 8:sim.update_vehicle(art,DT)
 check(art.get_node("RiderHead").position.x<.26,"side contact pushes passengers sideways")
 var empty=Fleet.mount(g,"jeep")
 sim.jolt(empty,Vector3.RIGHT,16.)
 check(sim.condition(empty).count==0,"empty vehicle")
 art.free()
 empty.free()
 print("Cabin occupants ",checks,", failures ",failures)
 quit(1 if failures else 0)
