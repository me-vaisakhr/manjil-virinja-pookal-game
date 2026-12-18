extends RefCounted

static func press(g,code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 g._unhandled_input(e)

# Called after a watch purchase, with both clothing and food in the bag.
static func run(g):
 var lens=g.inspection
 var paid=g.cash
 var stock=g.stock.duplicate(true)
 var receipt=g.dialogue
 var look=g.hero.profile.duplicate(true)
 g.choose(g.actions.size()-1)
 g.check(lens.active and lens.key=="watch" and g.dialogue==receipt,"Inspect the purchased watch from its receipt")
 if not lens.active:return
 var start=lens.angle
 press(g,KEY_RIGHT)
 press(g,KEY_EQUAL)
 g.check(lens.angle.y>start.y and lens.zoom>1. and lens.cam.size<lens.full_size,"Zoom and rotate a purchase")
 press(g,KEY_R)
 g.check(lens.angle==start and lens.zoom==1.,"Reset the close-up")
 press(g,KEY_ESCAPE)
 g.check(not lens.active and g.dialogue==receipt,"Leave inspection for the same receipt")
 g.stalls.bag(g)
 var bag=g.dialogue
 press(g,KEY_5)
 if lens.active:
  var before=lens.key
  press(g,KEY_E)
  g.check(lens.key!=before and lens.key in lens.available(g),"Step through held items without a purchase")
  press(g,KEY_Q)
  g.check(lens.key==before,"Reverse item browsing")
  press(g,KEY_ESCAPE)
 g.check(not lens.active and g.dialogue==bag and paid==g.cash and stock==g.stock and g.hero.profile==look,"Inspection leaves cash, appearance and contents alone")
 var old_fish=g.fish
 var old_fruit=g.fruit
 var flags0=g.flags.duplicate()
 g.fish=1
 g.fruit=1
 g.flags.banana=true
 g.flags.rice=true
 for k in g.stalls.GOODS:
  if k not in lens.Services:g.stock[k]=1
 var items=lens.available(g)
 g.check(items.size()==21 and not items.has("shave"),"Only tangible goods appear in the bag")
 lens.open(g,"shoes")
 for k in items:
  g.check(lens._display(g,k) and lens.key==k and is_finite(lens.cam.size) and lens.cam.size>0. and lens.port.own_world_3d,"Inspectable 3D model for "+k)
 g.stock.rod=2
 g.check(lens._display(g,"rod"),"Cane upgrade replaces the branch model")
 lens.close(g)
 g.flags=flags0
 g.fish=old_fish
 g.fruit=old_fruit
 g.stock=stock
