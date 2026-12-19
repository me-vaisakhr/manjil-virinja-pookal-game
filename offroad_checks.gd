extends SceneTree
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  var dt=get_physics_process_delta_time()
  for point in [Vector2(46.,-19.),Vector2(45.,-19.5),Vector2(44.,-19.25),Vector2(43.,-19.),Vector2(46.,-18.3),Vector2(48.,-18.6)]:
   reset_car()
   jeep.global_transform=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(point.x,surface_height(point.x,point.y)+.72,point.y))
   jeep.sleeping=false
   jeep.brake=45.
   mode="jeep"
   motor.running=true
   motor.rpm=825.
   for i in 32:await get_tree().physics_frame
   var p=jeep.position
   var low=false
   var wet=point.x==45. or point.x==48.
   for i in 60:
    motor_tick(dt,Vector2.UP,false,wet)
    presence.stop_jeep(self,dt)
    wading.tick(self,dt)
    low=low or (motor.low_range and tires.all(func(w):return w.use_as_traction))
    await get_tree().physics_frame
   var rise=jeep.position.y-p.y
   var travelled=jeep.position.x-p.x
   check(low and motor.gear==-1 and rise>.04 and travelled>.6 and not wading.stalled,"Reverse uphill at %s, wet %s, climbed %.2f m over %.2f m"%[point,wet,rise,travelled])
  reset_car()
  jeep.position=Vector3(road(32.),.7,32.)
  motor_tick(dt,Vector2.ZERO,true,false)
  check(not motor.four_wheel_drive and not motor.low_range and tires.filter(func(w):return w.use_as_traction).size()==2,"Returns to rear drive on tarmac")
  get_tree().quit(failures)
func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 Engine.physics_ticks_per_second=30
 call_deferred("test")
func test():root.add_child(Trial.new())
