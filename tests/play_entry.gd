extends SceneTree

# Use the actual title-screen action. Village-only tests skip the time
# between the final progress callback and release of the lobby overlay.
func _initialize():run.call_deferred()

func run():
 var screen=load("res://lobby.tscn").instantiate()
 root.add_child(screen)
 current_scene=screen
 var menu=screen.get_node("Lobby")
 await process_frame
 menu.selected=0
 menu.activate()
 var deadline=Time.get_ticks_msec()+100000
 while current_scene==screen and Time.get_ticks_msec()<deadline:
  await process_frame
 if current_scene==screen:
  printerr("FAIL Play action timed out at ",menu.status)
  quit(1)
  return
 var g=current_scene
 g.test=true
 for i in 4:await physics_frame
 var ok=g.arrival.active and not g.startup_progress.is_valid() and not paused
 print("Play handoff, active ",g.arrival.active," wide ",g.arrival.wide," camera ",g.cam.position)
 var event=InputEventKey.new()
 event.keycode=KEY_SPACE
 event.pressed=true
 g._unhandled_input(event)
 ok=ok and not g.arrival.active and g.cam.fov==61. and g.mode=="foot"
 print("Play entry ", "OK" if ok else "FAIL")
 g.set_physics_process(false)
 g.queue_free()
 for i in 3:await process_frame
 quit(0 if ok else 1)
