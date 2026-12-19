extends SceneTree
# godot --headless --fixed-fps 60 --script parking_checks.gd -- --test
# Use the village's cambered parking spot, chassis, boarding and save logic.
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass

 func wait_ticks(count):
  for i in count:
   update_jeep_hold(get_physics_process_delta_time())
   await get_tree().physics_frame

 func run_checks():
  set_physics_process(false)
  await wait_ticks(2)
  for hz in [30,60]:
   Engine.physics_ticks_per_second=hz
   var dt=1./hz
   leave_vehicle(Vector3(-5,.11,5))
   reset_car()
   await wait_ticks(3*hz)
   check(tires.all(func(w):return w.is_in_contact()) and absf(jeep.basis.y.y)<.999,"All four tyres settled on camber at %d Hz"%hz)
   mode="jeep"
   set_jeep_parked(false)
   jeep.linear_velocity=jeep.basis.z*.28
   park_jeep()
   check(mode=="foot" and not engine_on and not board.is_empty(),"Step out at low speed")
   for i in 6*hz:
    update_jeep_hold(dt)
    if not board.is_empty():boarding_pose(dt)
    engine_visuals(dt)
    await get_tree().physics_frame
   check(board.is_empty() and open_side==0,"Exit animation and door complete")
   var pose0=jeep.transform
   var drift=0.
   var turn=0.
   for i in 30*hz:
    if i==5*hz:jeep.freeze=true
    if i<5*hz or i>=6*hz:update_jeep_hold(dt)
    await get_tree().physics_frame
    drift=maxf(drift,jeep.position.distance_to(pose0.origin))
    turn=maxf(turn,jeep.basis.z.angle_to(pose0.basis.z))
   check(drift<.001 and turn<.001,"Parked for 30 s at %d Hz, drift %.6f m, turn %.5f degrees"%[hz,drift,rad_to_deg(turn)])
   var saved=roadside.snapshot(self)
   var start=jeep.position
   set_jeep_parked(false)
   jeep.position=Vector3(-94,1,-11)
   roadside.read_save(self,{"parked_jeep":saved},"")
   await wait_ticks(3*hz)
   check(jeep.position.distance_to(start)<.01 and jeep.axis_lock_linear_x,"Reload in place with parking brake on, %s to %s"%[start,jeep.position])
   mode="jeep"
   motor.start()
   for i in 2*hz:
    update_jeep_hold(dt)
    motor_tick(dt,Vector2.ZERO,false,false)
    await get_tree().physics_frame
   check(motor.running and jeep.position.distance_to(start)<.01,"Hold through ignition and idle")
   # Pull forward to leave room behind the bumper for the reverse run.
   var forward=jeep.basis.z
   for i in int(hz*.75):
    update_jeep_hold(dt)
    motor_tick(dt,Vector2.DOWN,false,false)
    await get_tree().physics_frame
   check(not jeep.axis_lock_linear_x and forward.dot(jeep.position-start)>.5,"Release under forward power")
   for i in hz:
    motor_tick(dt,Vector2.ZERO,true,false)
    await get_tree().physics_frame
    if jeep.linear_velocity.length()<.4:break
   check(jeep.linear_velocity.length()<.72,"Brake to parking speed")
   set_jeep_parked(true)
   await wait_ticks(2*hz)
   start=jeep.position
   for i in hz:
    update_jeep_hold(dt)
    motor_tick(dt,Vector2.UP,false,false)
    await get_tree().physics_frame
   check(not jeep.axis_lock_linear_x and motor.gear==-1 and forward.dot(start-jeep.position)>.25,"Release under reverse power")
  get_tree().quit(failures)

func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 call_deferred("test")
func test():root.add_child(Trial.new())
