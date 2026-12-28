extends SceneTree
class Paint:
 var batch=""
 func paint(value):batch=value

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 if not g.ready_to_play:await g.village_loaded
 g.process_mode=Node.PROCESS_MODE_DISABLED
 # Compare the native HUD (no disc installed) and a touch HUD side by side.
 var h=g.hud
 h.phone_ui=Paint.new()
 h.touch=true
 h.set_anchors_preset(Control.PRESET_TOP_LEFT)
 h.size=Vector2(1920,900)
 var saved=h.atlas
 var args=OS.get_cmdline_user_args()
 var path=args[-1] if args[-1].ends_with("/") else "res://"
 var v=load(path+"hud.gd").new()
 if path!="res://":
  v.atlas.free()
  v.atlas=load(path+"atlas.gd").new()
 v.g=g
 v.phone_ui=Paint.new()
 v.touch=true
 v.size=h.size
 h.get_parent().add_child(v)
 var a=v.atlas
 var ok=a.lab_disc!=null and h.phone_ui.batch.is_empty()
 var steps=0
 for move in [0.,0.,1.,2.,2.,2.,3.,4.,4.,5.,6.,6.,6.]:
  g.pos.z=6.-move
  if steps==5:g.yaw+=.25
  if steps==9:
   for chart in [saved,a]:
    chart.navigator.visible_hint=true
    chart.navigator.destination=Vector2(-2.,-8.)
    chart.route.route=PackedVector2Array([Vector2(-1.,-1.),Vector2(-2.,-7.)])
  if steps==12:
   for chart in [saved,a]:chart.route.route[1]=Vector2.ONE
  h.queue_redraw()
  v.queue_redraw()
  await process_frame
  ok=ok and h.phone_ui.batch==v.phone_ui.batch and saved.radar_centre==a.radar_centre and saved.radar_label==a.radar_label
  ok=ok and a.radar_centre.is_finite() and saved.radar_radius==a.radar_radius and not h.phone_ui.batch.is_empty()
  steps+=1
 ok=ok and a.lab_draws==9 and a.lab_retained==4
 # Switching modes must discard the retained disc, even at the same coordinates.
 g.mode="bike"
 v.queue_redraw()
 await process_frame
 ok=ok and not a.lab_disc.visible
 g.mode="foot"
 v.queue_redraw()
 await process_frame
 ok=ok and a.lab_disc.visible and a.lab_draws==10
 g.frozen=true
 v.queue_redraw()
 await process_frame
 ok=ok and not a.lab_disc.visible
 if ok:print("PASS retained map, travel, compass, reroute, label parity and pause")
 else:push_error("Radar checks failed")
 g.free()
 quit(0 if ok else 1)
