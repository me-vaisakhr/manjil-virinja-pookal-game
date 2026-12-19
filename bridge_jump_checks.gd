extends SceneTree

# godot --headless --script res://bridge_jump_checks.gd -- --test
# Reproduce web physics timing. Starting a centimetre off the rail
# misses the persistent side contact reported after walking into it.
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass

 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  var dt=get_physics_process_delta_time()
  check(is_equal_approx(dt,1./30.),"bridge jumps run at web physics rate")
  for span in SPANS:
   for side in [-1.,1.]:
    for running in [false,true]:
     leave_vehicle(Vector3(CHANNEL_X,DECK+.02,span+side*2.39))
     yaw=0.
     for i in 27:on_foot(dt,Vector2(0.,-side),running)
     var pressed=actor.is_on_wall() and actor.is_on_floor()
     if not running:
      for i in 8:on_foot(dt,Vector2.ZERO,false)
     pos=actor.position
     update_prompt()
     var button=InputEventKey.new()
     button.keycode=KEY_SPACE
     button.pressed=true
     _unhandled_input(button)
     var launched=swimming.air>0. and prompt.begins_with("SPACE")
     var clearance=0.
     for i in 48:
      on_foot(dt,Vector2(0.,-side) if running else Vector2.ZERO,running)
      damage.effects.tick(self,dt)
      if absf(absf(actor.position.z-span)-3.73)<.13:
       clearance=actor.position.y-DECK
     var afloat=swimming.wet and swimming.blend>.9 and (actor.position.z-span)*side>8.
     check(pressed and launched and clearance>1.05 and afloat,"Space from railing at %s side %s, running %s"%[span,side,running])
  get_tree().quit(failures)

func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 Engine.physics_ticks_per_second=30
 call_deferred("run")

func run():root.add_child(Trial.new())
