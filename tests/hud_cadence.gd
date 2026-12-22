extends SceneTree

func _initialize():
 go.call_deferred()

func go():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 var h=g.hud
 h.touch=false
 if not h.has_method("play_redraw_due"):
  printerr("Missing touch HUD cadence")
  quit(1)
  return
 for i in 60:assert(h.play_redraw_due(i))
 h.touch=true
 for hz in [24,30,60]:
  var draws=0
  for i in hz:
   g.yaw+=.01
   if h.play_redraw_due(hz*1000000+roundi(1e6*i/hz)):draws+=1
  assert(draws==15,str([hz,draws]))
 var now=61000000
 assert(h.play_redraw_due(now))
 assert(not h.play_redraw_due(now+1))
 g.prompt="Drive"
 assert(h.play_redraw_due(now+2))
 g.mode="jeep"
 assert(h.play_redraw_due(now+3))
 g.travel_view=true
 assert(h.play_redraw_due(now+4))
 for flag in ["show_map","help","frozen"]:
  g.set(flag,true)
  assert(h.play_redraw_due(now+5) and h.play_redraw_due(now+6))
  g.set(flag,false)
  assert(h.play_redraw_due(now+7))
 g.cafe.menu.active=true
 assert(h.play_redraw_due(now+8) and h.play_redraw_due(now+9))
 g.cafe.menu.active=false
 g.chaya.active=true
 assert(h.play_redraw_due(now+10) and h.play_redraw_due(now+11))
 g.chaya.active=false
 assert(h.play_redraw_due(now+12) and not h.play_redraw_due(now+13))
 g.mode="foot"
 h.touch=false
 print("PASS touch HUD at 15 Hz, prompt, view and menu transitions and desktop")
 quit()
