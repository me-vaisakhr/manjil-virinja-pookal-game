extends Control
# The web input shares keyboard release, focus and IME handling with the
# blackboard. Both native and web return to the same confirmation screen.
const Ledger=preload("res://post_ledger.gd")
var game
var address
var browser
var callback
var initial=""
var closing=false

func begin(g,to,words):
 game=g
 address=to
 initial=words
 g.hud.get_parent().add_child(self)
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_STOP
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 game.hud.hide()
 if OS.has_feature("web"):
  browser=JavaScriptBridge.get_interface("KadavuSlate")
  if browser:
   callback=JavaScriptBridge.create_callback(_result)
   browser.open()
   browser.type(callback,initial,address.who,Ledger.LIMIT)
   return
 var tint=ColorRect.new()
 tint.color=Color("0a1b1ac9")
 add_child(tint)
 tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var center=CenterContainer.new()
 add_child(center)
 center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var panel=PanelContainer.new()
 center.add_child(panel)
 var style=StyleBoxFlat.new()
 style.bg_color=Color("efdfbb")
 style.set_corner_radius_all(7)
 style.set_content_margin_all(24)
 style.border_color=Color("963d30")
 style.border_width_top=8
 panel.add_theme_stylebox_override("panel",style)
 var col=VBoxContainer.new()
 panel.add_child(col)
 col.add_theme_constant_override("separation",16)
 var heading=Label.new()
 heading.text="KADAVU P.O.     /     To "+address.who
 heading.add_theme_color_override("font_color",Color("833e2b"))
 heading.add_theme_font_size_override("font_size",28)
 col.add_child(heading)
 var field=LineEdit.new()
 field.add_theme_font_override("font",g.hud.body)
 field.max_length=Ledger.LIMIT
 field.placeholder_text="Write a letter of up to %d characters"%Ledger.LIMIT
 field.text=initial
 field.caret_column=initial.length()
 field.custom_minimum_size=Vector2(minf(820.,size.x*.75),68.)
 field.add_theme_font_size_override("font_size",24)
 field.text_submitted.connect(func(words0):finish(true,words0))
 col.add_child(field)
 var row=HBoxContainer.new()
 col.add_child(row)
 for opt in ["Cancel","Review letter"]:
  var button=Button.new()
  button.text=opt
  button.add_theme_font_size_override("font_size",23)
  button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  button.custom_minimum_size.y=55.
  row.add_child(button)
  button.pressed.connect(func():finish(opt=="Review letter",field.text))
 field.grab_focus()

func _input(event):
 if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
  get_viewport().set_input_as_handled()
  finish(false,"")

func _result(args):
 finish(args[0],args[1])

func finish(ok,words):
 if closing:return
 closing=true
 if browser:browser.close()
 callback=null
 game.slate_editor=null
 game.hud.show()
 queue_free()
 if ok and Ledger.clean(words)!="":
  game.post.review(game,address,Ledger.clean(words))
 elif initial!="":
  game.post.review(game,address,initial)
 else:
  game.post.choose_address(game,0)
