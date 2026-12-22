extends SceneTree
var g
var failures=0
func _initialize():run.call_deferred()
func check(ok,text):
 if ok:return
 if failures<12:printerr("FAIL ",text)
 failures+=1

func key():
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=KEY_SPACE
 g._unhandled_input(e)

func rest():
 g.active="Bed"
 g.local_action()
 check(g.actions.size()==2,"confirmation menu")
 g.choose(0)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var b=g.bedtime
 g.check_old_position=false
 g.leave_vehicle(b.STAND)
 g.update_life(.05)
 g.hero.root.position=g.pos
 g.update_camera(1.)
 g.mins=1280.
 g.day=4
 g.fish=1
 g.stamina=20.
 var outfit=g.hero.profile.duplicate(true)
 var shoes=g.hero.feet[0].mesh
 var fov=g.cam.fov
 var pause=g.jeep.freeze
 g.active="Bed"
 g.local_action()
 g.choose(1)
 check(not b.active and g.day==4,"cancel before bed")
 rest()
 check(b.active,"bedtime begins")
 var low=false
 var sat=false
 var wake=false
 for i in 560:
  if not b.active:break
  g._physics_process(1./60.)
  var m=g.hero
  check(m.root.global_transform.is_finite() and g.cam.global_transform.is_finite(),"valid transforms")
  if b.elapsed>.34 and b.elapsed<8.72:
   check(m.root.visible,"hero visible")
   check(g.hero.profile==outfit,"same clothes")
   var ray=PhysicsRayQueryParameters3D.create(g.cam.position,m.head.global_position,1|32)
   check(g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"unblocked camera "+str(i))
  if i==113:sat=m.head.global_position.y<1.99 and m.head.global_position.y>1.45
  if i==253:low=m.head.global_position.distance_to(Vector3(-13.22,1.2,26.11))<.33
  if i==438:wake=m.head.global_position.y>1.46
  if i%60==0:await process_frame
 check(sat and low and wake,"sit, head on pillow, rise")
 check(not b.active and g.day==5 and g.mins==395. and g.fish==0 and g.stamina==100.,"one day reset")
 check(g.in_house and g.actor.position==b.STAND and g.hero.feet[0].mesh==shoes and g.jeep.freeze==pause and g.cam.fov==fov,"restore camera, footwear and physics")
 g._physics_process(.016)
 check(g.actor.position.distance_to(b.STAND)<.04,"clear of cot and door")
 g.mins=1295.
 rest()
 g._physics_process(.7)
 key()
 check(not b.active and g.day==6 and g.hero.feet[0].mesh==shoes,"early skip")
 g.mins=118.
 rest()
 g._physics_process(1.)
 g._physics_process(4.)
 key()
 check(g.day==6 and not b.active and g.mins==395.,"post-midnight skip")
 g.set_meta(&"route_motion",false)
 rest()
 check(not b.active and g.day==7,"reduced movement")
 print("Player sleep checks, failures ",failures)
 quit(1 if failures else 0)
