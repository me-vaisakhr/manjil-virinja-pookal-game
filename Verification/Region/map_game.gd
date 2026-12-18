extends SceneTree
class Trial extends "res://game.gd":
 func load_game(_path=SAVE):pass
 func save_game(_path=SAVE):pass
func _init():
 call_deferred("go")
func press(g,key):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=key
 g._unhandled_input(e)
func click(g,at,button=MOUSE_BUTTON_LEFT):
 for clicked in [true,false]:
  var e=InputEventMouseButton.new()
  e.pressed=clicked
  e.button_index=button
  e.position=at
  g._unhandled_input(e)
func go():
 var g=Trial.new()
 root.add_child(g)
 g.set_physics_process(false)
 g.jeep.freeze=true
 g.muted=true
 var h=g.hud
 var a=h.atlas
 print("hud ready ",h.size)
 press(g,KEY_M)
 for i in 4:
  h.queue_redraw()
  await process_frame
 print("Map open ",g.show_map," ",a.size," ",a.places.size())
 assert(g.show_map and a.places.size()==8)
 click(g,a.row(5).get_center())
 assert(a.pin_name=="Vettukad")
 var button=a.get_global_transform_with_canvas()
 click(g,a.clear_box().get_center())
 assert(a.pin==Vector2.INF)
 click(g,button*a.places[1][0].get_center())
 assert(a.pin_name==a.places[1][2])
 click(g,button*(a.size*.41),MOUSE_BUTTON_RIGHT)
 assert(a.pin_name=="")
 click(g,button*(a.size*.41))
 assert(a.pin_name=="Map pin")
 print("Map point ",a.pin)
 click(g,button*(a.size*.41),MOUSE_BUTTON_WHEEL_UP)
 assert(a.zoom>1.)
 click(g,a.tab(0).get_center())
 assert(a.zoom==1.)
 click(g,a.row(5).get_center())
 assert(a.route.metres>150.)
 for key in [KEY_SPACE,KEY_V,KEY_TAB,KEY_MINUS,KEY_EQUAL,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ESCAPE]:
  press(g,key)
  h.queue_redraw()
  await process_frame
  print("Map key ",key," ",g.show_map," ",a.zoom," ",a.centre)
 assert(not g.show_map)
 assert(a.pin_name==g.districts[5][0])
 press(g,KEY_M)
 for i in 4:
  h.queue_redraw()
  await process_frame
 press(g,KEY_DELETE)
 assert(a.pin_name=="")
 press(g,KEY_M)
 h.queue_redraw()
 await process_frame
 print("Map closed ",not g.show_map)
 g.free()
 quit()
