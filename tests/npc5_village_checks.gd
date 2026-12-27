extends SceneTree
# Check still and moving wardrobe models, monsoon gear and shared actors
# under the normal village systems. Requires the --test game argument.
class Trial extends "res://game.gd":
 func save_game(path=SAVE):
  if path!=SAVE:super.save_game(path)
 func load_game(path=SAVE):
  if path!=SAVE:super.load_game(path)
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  preload("res://wardrobe_checks.gd").run(self)
  preload("res://umbrella_checks.gd").run(self)
  preload("res://village15_checks.gd").run(self)
  print("H5 Village checks, failures ",failures)
  get_tree().quit(int(failures>0))
func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 call_deferred("run")
func run():root.add_child(Trial.new())
