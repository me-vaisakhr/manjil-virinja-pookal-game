extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var title = load("res://lobby.tscn").instantiate()
 root.add_child(title)
 current_scene = title
 var lobby = title.get_node("Lobby")
 print("Testing lobby and save detection")
 await process_frame
 print("SAVE ",OS.get_user_data_dir()," returning ",lobby.returning)
 assert(lobby.returning==FileAccess.file_exists("user://monsoon223.json"))
 lobby.selected=1
 lobby.activate()
 assert(lobby.help_open)
 lobby.activate()
 assert(not lobby.help_open and lobby.selected==1)
 lobby.selected=2
 lobby.activate()
 assert(not lobby.motion)
 lobby.selected=0
 lobby.activate()
 lobby.activate()
 assert(lobby.busy)
 var prev=-1.
 var frames=0
 for i in 1000:
  await process_frame
  if current_scene != title:break
  assert(lobby.progress>=prev)
  if lobby.progress>prev:
   prev=lobby.progress
   print(lobby.status," ",prev)
   frames+=1
  if not lobby.busy:break
 if current_scene == title or frames<20:
  print("FAILED START")
  quit(1)
  return
 await physics_frame
 assert(current_scene.ready_to_play and current_scene.can_process())
 assert(current_scene.hud and current_scene.actor)
 print("PASSED ",frames," distinct progress updates, game ready")
 current_scene.test = true
 quit()
