extends Control

const Slate=preload("res://chalk_board.gd")
const PAPER=Color("fff5d9")
const GOLD=Color("ffcf79")
const FOREST=Color("143932")
const TOOLS=["Chalk","Type","Rub","Undo","Clear"]
var game
var room
var sheet
var before=[]
var erased=[]
var tool="Chalk"
var ink=0
var paper=Rect2()
var controls={}
var pointer=-2
var current=[]
var used=0
var place=Vector2.ZERO
var typing=false
var line:LineEdit
var browser
var callback
var previous_mouse
var full=false
var closing=false

func begin(g,index,board):
 game=g
 room=index
 sheet=board
 before=sheet.marks.duplicate(true)
 _count()
 mouse_filter=Control.MOUSE_FILTER_STOP
 g.hud.get_parent().add_child(self)
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 previous_mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 if OS.has_feature("web"):
  browser=JavaScriptBridge.get_interface("KadavuSlate")
  if browser:
   callback=JavaScriptBridge.create_callback(_web_input)
   browser.open()
 g.hud.hide()
 resized.connect(_layout)
 _layout()

func _layout():
 var scale_by=minf((size.x-112.)/sheet.size.x,(size.y-312.)/sheet.size.y)
 var extent=sheet.size*scale_by
 paper=Rect2((size-extent)*.5,extent)
 controls.clear()
 var y=paper.end.y+37.
 var row=Vector2(size.x*.5-600.,y)
 for j in 4:controls[j]=Rect2(row+Vector2(j*83.,0.),Vector2(78.,85.))
 row.x+=357.
 for name0 in TOOLS:
  controls[name0]=Rect2(row,Vector2(157.,85.))
  row.x+=169.
 controls["Done"]=Rect2(paper.end.x-185.,paper.position.y-121.,185.,84.)
 if line:line.position=(size-line.size)*.5
 queue_redraw()

func _round(rect,colour,radius):
 var style=StyleBoxFlat.new()
 style.bg_color=colour
 style.set_corner_radius_all(radius)
 draw_style_box(style,rect)

func _label(rect,title,pt,colour,alignment=HORIZONTAL_ALIGNMENT_CENTER):
 var font=ThemeDB.fallback_font
 var y=rect.get_center().y+.5*(font.get_ascent(pt)-font.get_descent(pt))
 draw_string(font,Vector2(rect.position.x,y),title,alignment,rect.size.x,pt,colour)

func _draw():
 if not sheet:return
 draw_rect(Rect2(Vector2.ZERO,size),Color(.018,.05,.047,.93))
 var head=paper.position-Vector2(0,119)
 _label(Rect2(head,Vector2(paper.size.x-198.,43.)),sheet.title,36,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
 var tip={"Chalk":"Draw on the board with your finger or mouse.","Type":"Tap where the line should start, then type.","Rub":"Drag the duster over the chalk."}[tool]
 if full:tip="Board full. Undo a mark or clear the board."
 _label(Rect2(head+Vector2(0.,49.),Vector2(paper.size.x-190.,37.)),tip,25,Color("b8d1bf"),HORIZONTAL_ALIGNMENT_LEFT)
 _round(paper.grow(22.),Color("643622"),9)
 _round(paper.grow(18.),Color("bc8050"),6)
 _round(paper.grow(11.),Color("80402a"),3)
 _round(paper.grow(5.),Color("321d14"),2)
 for key in controls:
  var r=controls[key]
  if key is int:
   if key==ink and tool!="Rub":
    draw_circle(r.get_center(),37.,PAPER,false,3.,true)
   draw_circle(r.get_center(),28.,Slate.CHALK[key],true,-1.,true)
   continue
  var active=key==tool or key=="Done"
  _round(r,GOLD if active else FOREST,22)
  _label(r,key,30,FOREST if active else PAPER)
 draw_set_transform(paper.position,0.,paper.size/sheet.size)
 sheet.paint(self)
 draw_set_transform(Vector2.ZERO)
 if line:
  draw_rect(Rect2(Vector2.ZERO,size),Color(0.,0.,0.,.73))
  _label(Rect2(line.position-Vector2(0,72),Vector2(line.size.x,60)),"Enter to write    ·    Esc to cancel",32,PAPER)

func _count():
 used=0
 for mark in sheet.marks:
  if mark[0]!="clear":used+=mark[2].size()/2
 full=sheet.marks.size()>=Slate.MAX_MARKS or used>=Slate.MAX_POINTS

func _tool(key):
 if key is int:
  ink=key
  if tool=="Rub":tool="Chalk"
 elif key=="Undo":
  if not sheet.marks.is_empty():
   var removed=sheet.marks.pop_back()
   if removed[0]=="clear" and not erased.is_empty():sheet.marks=erased.pop_back()
  _count()
 elif key=="Clear":
  if sheet.marks.is_empty() or sheet.marks.back()[0]!="clear":
   # Keep Undo available, even at the stroke limit.
   erased.append(sheet.marks)
   if erased.size()>8:erased.pop_front()
   sheet.marks=[["clear"]]
   _count()
 elif key=="Done":
  finish()
  return
 else:tool=key
 queue_redraw()

func _local(p):
 return ((p-paper.position)/paper.size*sheet.size).clamp(Vector2.ZERO,sheet.size).round()

func _down(p,id):
 if pointer!=-2 or typing or closing:return
 for key in controls:
  if controls[key].has_point(p):
   _tool(key)
   return
 if not paper.has_point(p) or full:return
 var q=_local(p)
 if tool=="Type":
  place=q
  typing=true
  if browser:
   browser.type(callback,"")
  else:
   line=LineEdit.new()
   line.max_length=80
   line.size=Vector2(minf(960.,size.x*.8),94.)
   line.position=(size-line.size)*.5
   line.placeholder_text="Write a line of chalk"
   line.add_theme_font_size_override("font_size",38)
   line.text_submitted.connect(func(words):_accept(true,words))
   line.context_menu_enabled=false
   add_child(line)
   line.grab_focus()
   queue_redraw()
  return
 pointer=id
 current=[int(q.x),int(q.y)]
 sheet.marks.append(["rub" if tool=="Rub" else "draw",ink,current])
 used+=1
 queue_redraw()

func _web_input(args):
 if typing and not closing:_accept(args[0],args[1])

func _accept(ok,words):
 if line:
  line.queue_free()
  line=null
 typing=false
 var value=str(words).replace("\n"," ").strip_edges().left(80)
 if ok and value!="":
  sheet.marks.append(["t:"+value,ink,[int(place.x),int(place.y)]])
  _count()
 queue_redraw()

func _drag(p,id):
 if pointer!=id or current.is_empty() or used>=Slate.MAX_POINTS:return
 var q=_local(p)
 if q.distance_squared_to(Vector2(current[-2],current[-1]))<(24. if tool=="Rub" else 3.):return
 current.append(int(q.x))
 current.append(int(q.y))
 used+=1
 queue_redraw()

func _up(id):
 if pointer!=id:return
 pointer=-2
 current=[]
 _count()
 queue_redraw()

func _gui_input(e):
 if closing or typing:return
 if e is InputEventScreenTouch:
  if e.pressed:_down(e.position,e.index)
  else:_up(e.index)
 elif e is InputEventScreenDrag:_drag(e.position,e.index)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
  if e.pressed:_down(e.position,-1)
  else:_up(-1)
 elif e is InputEventMouseMotion:_drag(e.position,-1)
 accept_event()

func _input(e):
 if not e is InputEventKey or not e.pressed or e.echo:return
 if e.keycode==KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  if typing:_accept(false,"")
  else:finish()
 elif not typing and e.keycode==KEY_Z and (e.ctrl_pressed or e.meta_pressed):
  get_viewport().set_input_as_handled()
  _tool("Undo")

func finish():
 if closing:return
 closing=true
 if browser:browser.close()
 callback=null
 Input.mouse_mode=previous_mouse
 game.hud.show()
 game.hud.queue_redraw()
 game.slate_editor=null
 if before!=sheet.marks:
  sheet.written=game.day if not sheet.marks.is_empty() else -1
  sheet.wiped=0.
  sheet.marks=sheet.snapshot().get("marks",[])
  sheet.refresh()
  game.school.board_disturbed(room)
  game.save_game()
 queue_free()
