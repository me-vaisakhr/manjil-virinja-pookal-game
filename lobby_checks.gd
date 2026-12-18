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
 assert(lobby.story.disabled and lobby.story.focus_mode==Control.FOCUS_NONE)
 assert(lobby.story.get_child(0).text=="Coming soon")
 for e in [InputEventMouseButton.new(),InputEventScreenTouch.new()]:
  if e is InputEventMouseButton:e.button_index=MOUSE_BUTTON_LEFT
  e.position=lobby.story.get_global_rect().get_center()
  e.pressed=true
  lobby._input(e)
  assert(not lobby.busy and lobby.selected==0)
 var down=InputEventAction.new()
 down.action="ui_down"
 down.pressed=true
 lobby._input(down)
 assert(lobby.selected==1)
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
 assert(lobby.busy and not lobby.story.visible)
 assert(lobby.gallery.textures.size()==4 and not lobby.gallery.textures.has(null))
 lobby.motion=true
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
