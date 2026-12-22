extends SceneTree
# Run with --headless --script res://tests/chalk_editor.gd -- --stream-terrain
# Use the viewport's actual input pipeline, including LineEdit and the
# village's unhandled shortcuts. Never overwrite the player's save.
const Rooms=preload("res://campus_rooms.gd")
const FILE="user://chalk-editor-test.json"
var g
var errors=0

func _initialize():run.call_deferred()

func verify(ok,label):
 if not ok:
  errors+=1
  push_error(label)
 return ok

func press(k,control=false):
 for down in [true,false]:
  var e=InputEventKey.new()
  e.pressed=down
  e.keycode=k
  e.ctrl_pressed=control
  root.push_input(e,true)

func button(p,down,id=-1):
 var e
 if id<0:
  e=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
  e.global_position=p
 else:
  e=InputEventScreenTouch.new()
  e.index=id
 e.pressed=down
 e.position=p
 root.push_input(e,true)

func drag(p,id=-1):
 var e
 if id<0:
  e=InputEventMouseMotion.new()
  e.button_mask=MOUSE_BUTTON_MASK_LEFT
  e.global_position=p
 else:
  e=InputEventScreenDrag.new()
  e.index=id
 e.position=p
 root.push_input(e,true)

func tap(p,id=-1):
 button(p,true,id)
 button(p,false,id)

func tool(name,id=-1):
 tap(g.slate_editor.controls[name].get_center(),id)

func go(p):
 g.leave_vehicle(p)
 g.hero.root.position=p
 g.slates.tick(g)
 g.update_prompt()

func opened(i):
 var ed=g.slate_editor
 if not verify(ed!=null,"Board did not open in room %s (%s)"%[i,g.prompt]):return false
 verify(ed.room==i and ed.sheet==g.slates.boards[i],"Wrong room %s"%i)
 verify(not g.hud.visible and ed.visible and ed.paper.has_area(),"HUD or layout %s"%i)
 for r in ed.controls.values():verify(Rect2(Vector2.ZERO,ed.size).encloses(r),"Offscreen tool %s on %s"%[r,ed.size])
 return true

func locked():
 var now=g.mins
 var at=g.actor.position
 var yaw=g.yaw
 for k in [KEY_M,KEY_P,KEY_H,KEY_SPACE,KEY_E]:press(k)
 g._physics_process(.03)
 verify(g.actor.position==at and g.mins==now and g.yaw==yaw,"Simulation moved while editing")
 verify(not (g.frozen or g.show_map or g.help) and g.dialogue=="" and g.slate_editor!=null,"Gameplay key leaked through")

func released():
 verify(g.slate_editor==null and g.hud.visible and not g.frozen,"Exit did not return to gameplay")
 press(KEY_M)
 verify(g.show_map,"Cannot open the map after editing")
 press(KEY_M)
 verify(not g.show_map,"Map shortcut did not toggle")

func tools(i):
 var ed=g.slate_editor
 var board=ed.sheet
 var p=ed.paper.get_center()
 var start=p-Vector2(140,22)
 var end=p+Vector2(125,37)
 var id=-1 if i%2==0 else 1
 var other=3 if id<0 else -1
 var colour=i%4
 tool(colour,id)
 button(start,true,id)
 drag(p,id)
 # A second contact must not cut off, recolour or replace this stroke.
 tap(ed.controls["Clear"].get_center(),other)
 drag(end,id)
 button(end,false,id)
 if not verify(board.marks.size()==1,"Stroke count in %s: %s"%[i,board.marks]):return
 var first=board.marks[0].duplicate(true)
 verify(first[0]=="draw" and first[1]==colour and first[2].size()==6,"Chalk path %s"%[first])
 tool("Rub",other)
 button(p,true,other)
 drag(end,other)
 button(end,false,other)
 verify(board.marks.size()==2 and board.marks.back()[0]=="rub" and board.marks.back()[2].size()==4,"Duster failed %s"%i)
 tool("Clear",id)
 verify(board.marks.back()==["clear"],"Clear failed %s"%i)
 tool("Undo",other)
 verify(board.marks.back()[0]=="rub","Undo Clear failed %s"%i)
 press(KEY_Z,true)
 verify(board.marks==[first],"Ctrl+Z failed %s"%i)
 tool("Type",id)
 tap(p,id)
 if not verify(ed.typing and ed.line!=null,"Did not begin typing"):return
 ed.line.text="Discard me"
 press(KEY_ESCAPE)
 verify(ed.line==null and not ed.typing and g.slate_editor==ed and board.marks==[first],"Escape did not cancel only this line")
 await process_frame
 for words in ["Room %d"%i,"പുഴ ഒഴുകുന്നു"]:
  tap(p,other)
  if not verify(ed.typing and ed.line!=null and ed.line.max_length==80,"Text field not ready"):return
  ed.line.insert_text_at_caret(words)
  press(KEY_ENTER)
  verify(not ed.typing and board.marks.back()[0]=="t:"+words,"Missing line in room %s: %s"%[i,words])
  await process_frame
 verify(board.marks.size()==3,"Unexpected marks %s"%i)

func limit():
 var ed=g.slate_editor
 var sheet=ed.sheet
 var p=ed.paper.get_center()
 for i in sheet.MAX_MARKS+1:tap(p)
 verify(ed.full and sheet.marks.size()==sheet.MAX_MARKS,"Stroke cap")
 var saved=sheet.marks.duplicate(true)
 tool("Clear")
 verify(not ed.full,"Clear should release capacity")
 tool("Undo")
 verify(sheet.marks==saved and ed.full,"Undo lost the full board")
 tool("Clear")
 tap(p)
 verify(sheet.marks.back()[0]=="draw","Writing after Clear")

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.mins=678.
 g.day=1
 g.shops.tick(g)
 g.switches.sync(g)
 g.flags.erase("math")
 g.slates.restore({})
 await physics_frame
 if not verify(g.slates.boards.size()==7,"Expected five classes, office and staff room"):quit(1);return
 var saved={}
 for i in [0,1,2,3,4,6,5]:
  var office=i==g.slates.OFFICE
  if office:go(Vector3(-13.15,.78,-36.))
  elif i==g.slates.STAFF:
   go(Rooms.staff_door())
   verify(g.active!="Chalk","Staff board reachable from the doorway")
   go(Vector3(Rooms.STAFF_X,Rooms.FLOOR,-32.2))
  else:
   go(Rooms.aisle(i,0))
   verify(g.active!="Chalk","Class board too far from player %s"%i)
   go(Rooms.teacher(i))
  var b=g.slates.boards[i]
  print(i," ",b.title," ",g.pos," ",g.active," ",g.prompt)
  verify(b.viewport!=null and b.face.visible and b.marks.is_empty(),"Board not mounted or another room's marks in %s"%i)
  if office:verify(g.active=="Blackboard","School office quiz unavailable")
  else:verify(g.active=="Chalk" and g.slates.index==i,"Chalk unavailable in room %s"%i)
  press(KEY_E)
  if office:
   verify(g.dialogue.contains("7 × 8") and g.actions.size()==3,"Office should also offer free writing")
   press(KEY_3)
  if not opened(i):quit(1);return
  locked()
  await tools(i)
  if i%2==0:press(KEY_ESCAPE)
  else:tool("Done",1)
  await process_frame
  released()
  saved[str(i)]=b.snapshot().duplicate(true)
  verify(saved[str(i)].get("day",-1)==1 and g.slates.snapshot()==saved,"Cross-room mix after room %s"%i)
 var cash=g.cash
 press(KEY_E)
 press(KEY_1)
 verify(not g.flags.has("math") and g.cash==cash,"Incorrect answer paid out")
 press(KEY_E)
 press(KEY_2)
 verify(g.flags.has("math") and g.cash==cash+1,"Correct answer should pay once")
 press(KEY_E)
 if not opened(5):quit(1);return
 press(KEY_ESCAPE)
 await process_frame
 verify(g.cash==cash+1 and g.slates.snapshot()==saved,"Reopening paid again or changed content")
 g.save_game(FILE)
 g.slates.restore({})
 verify(g.slates.snapshot().is_empty(),"Reset failed")
 g.load_game(FILE)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
 verify(g.slates.snapshot()==saved,"Save and restore changed room marks")
 go(Rooms.teacher(0))
 verify(g.slates.boards[0].viewport!=null and g.slates.snapshot()==saved,"Walking back lost the marks")
 g.slates.boards[0].wiped=.5
 g.update_prompt()
 verify(g.active=="Closed","Can interrupt the teacher's cleaning")
 g.slates.boards[0].wiped=0.
 g.update_prompt()
 press(KEY_E)
 if not opened(0):quit(1);return
 limit()
 tool("Done")
 await process_frame
 verify(g.slates.boards[0].marks.size()==2 and g.slates.boards[0].marks[0]==["clear"],"Clear was not compacted")
 print("Chalk editor integration failures ",errors)
 quit(mini(errors,1))
