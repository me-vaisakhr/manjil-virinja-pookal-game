# Run against the patched web pack. Use a real village, HUD, sun and camera.
extends SceneTree
var failures=0

func verify(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func _initialize():go.call_deferred()
func go():
 var g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 var preset={"mode":"smooth","scale":65,"distance":80,"shadows":false,"adaptive":true,"fps":false}
 l.preferences=preset
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 l.web_budget(g,false)
 var viewport=g.get_viewport()
 var original_size=viewport.size
 verify(is_equal_approx(viewport.scaling_3d_scale,.65) and g.cam.far==80. and not g.sun.shadow_enabled,"Lobby preference reaches village")
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_W
 Input.parse_input_event(key)
 await process_frame
 var manual={"mode":"custom","scale":93,"distance":162,"shadows":true,"adaptive":false,"fps":true}
 var high=JSON.stringify(manual)
 l._settings_event(["open"],g)
 l._settings_event(["open"],g)
 await process_frame
 verify(paused and not g.hud.visible and not Input.is_key_pressed(KEY_W),"Preview pauses and releases movement keys")
 l._settings_event(["preview",high],g)
 verify(g.cam.far==162. and g.sun.shadow_enabled and is_equal_approx(viewport.scaling_3d_scale,.93) and viewport.size==original_size,"Manual settings only affect the 3D view")
 l.web_budget(g,true)
 verify(g.cam.far==162. and g.sun.shadow_enabled and is_equal_approx(viewport.scaling_3d_scale,.93),"Fixed quality survives a slow frame")
 l._settings_event(["close",JSON.stringify(preset)],g)
 l.web_budget(g,false)
 verify(not paused and g.hud.visible and g.cam.far==80. and is_equal_approx(viewport.scaling_3d_scale,.65) and not g.sun.shadow_enabled,"Cancel rolls back and resumes")
 paused=true
 g.frozen=true
 g.hud.hide()
 l._settings_event(["open"],g)
 l._settings_event(["close",high],g)
 verify(paused and g.frozen and not g.hud.visible and g.cam.far==162. and l.preferences.fps,"Apply from an already paused game preserves pause and HUD")
 paused=false
 g.frozen=false
 g.hud.show()
 l.preferences.adaptive=true
 l.web_budget(g,true)
 verify(g.cam.far==118. and not g.sun.shadow_enabled and viewport.scaling_3d_scale<.93,"Adaptive desktop quality falls back under load")
 l.web_budget(g,false)
 verify(g.cam.far==162. and g.sun.shadow_enabled and is_equal_approx(viewport.scaling_3d_scale,.93),"Adaptive quality recovers")
 l.preferences.scale=100
 l.web_budget(g,false)
 verify(viewport.scaling_3d_scale<1. and roundi(100*viewport.scaling_3d_scale)==100,"High avoids a WebGL render path change")
 l.preferences.scale=93
 g.cafe.seated=true
 l.cafe_view(g)
 verify(g.cam.far==32.,"The cafe still uses its indoor range")
 g.cafe.seated=false
 l.cafe_view(g)
 verify(g.cam.far==162.,"Leaving the cafe restores the chosen range")
 l.phone=true
 var previous=l.preferences
 l.preferences={"mode":"smooth","scale":65,"distance":80,"shadows":false,"adaptive":true}
 l.web_budget(g,true)
 verify(g.cam.far==80. and not g.sun.shadow_enabled and is_equal_approx(viewport.scaling_3d_scale,.65),"Mobile Smooth starts light")
 l.preferences=previous
 l.web_budget(g,true)
 verify(g.cam.far==140. and is_equal_approx(viewport.scaling_3d_scale,.93),"Phone range limit")
 l.tier=2
 l.web_budget(g,true)
 verify(g.cam.far==76. and not g.sun.shadow_enabled and viewport.scaling_3d_scale<.8,"Phone adaptive scaling")
 l.preferences.adaptive=false
 l.safe=true
 l.web_budget(g,true)
 verify(g.cam.far==72. and not g.sun.shadow_enabled and viewport.scaling_3d_scale<.7,"Compatibility mode overrides unsafe controls")
 l.phone=false
 l.safe=false
 l.tier=0
 l.preferences={"mode":"auto"}
 l.web_budget(g,false)
 verify(g.cam.far==178. and g.sun.shadow_enabled,"Restore Auto")
 quit(1 if failures else 0)
