extends SceneTree
const MONEY=preload("res://fonts/board.tres")

func _initialize():run.call_deferred()

func prices(par):
 # Count actual shaped glyphs rather than matching the input string. A box
 # containing "20B9" would still contain the correct code point in the menu.
 var server=TextServerManager.get_primary_interface()
 var rid=MONEY.get_rids()[0]
 var rupee=server.font_get_glyph_index(rid,20,0x20b9,0)
 assert(rupee>0)
 var count=0
 for i in par.get_line_count():
  for glyph in server.shaped_text_get_glyphs(par.get_line_rid(i)):
   if glyph.font_rid==rid and glyph.index==rupee:count+=glyph.repeat
 return count

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var hud=g.hud
 # Exercise the text shaper as on a browser without installed local fonts.
 for font in [hud.body,hud.title]:
  font.font_names=PackedStringArray(["Missing local menu font"])
  assert(font.fallbacks.has(MONEY))
 g.cash=50
 var line=g.traffic_brain.service12
 g.bus_wait=0.
 line.wait_for=0
 line.inspect(g)
 assert(g.dialogue.contains("Kadavu South") and g.dialogue.contains("₹1"))
 assert(prices(hud._menu_layout().message)==1)
 assert(g.cash==50)
 g.menu("₹2 tea\nOne glass costs ₹2. Two glasses cost ₹4.\nChange from ₹5 is ₹1.",[["Tea · ₹2",g.stay],["Pay ₹4 for two",g.stay]])
 var screen=hud.size
 for view in [Vector2(1280,800),Vector2(550,340)]:
  hud.size=view
  var layout=hud._menu_layout()
  assert(prices(layout.heading)==1 and prices(layout.message)==4)
  for row in layout.rows:assert(prices(row.option)==1)
  assert(not hud.action_area(0).intersects(hud.action_area(1)))
 hud.size=screen
 g.choose(0)
 g.bus_wait=5.
 g.bus_door=1.
 g.leave_vehicle(g.bus_art.to_global(Vector3(2.,.1,g.bus_entry(g.bus_art))))
 g.active="Bus"
 g.interact()
 assert(g.actions[0][0].contains("₹1"))
 assert(prices(hud._menu_layout().rows[0].option)==1)
 g.cash=0
 g.choose(0)
 assert(g.cash==0 and g.mode=="foot" and g.notice.contains("₹1"))
 g.cash=50
 g.pay_bus()
 assert(g.cash==49 and g.mode=="bus")
 g.pay_bus()
 assert(g.cash==49)
 print("PASS Menu rupee glyphs in headings, wrapped text, stop and conductor options, one fare per boarding")
 quit()
