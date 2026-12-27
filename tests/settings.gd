# Run against the patched web pack. Use a real village, HUD, sun and camera.
extends SceneTree
var failures=0

func verify(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func relief(g,expected,label):
 for mat in [g.ground_shader,g.bund_shader,g.river_life.bed,g.architecture]:
  if mat.get_shader_parameter("relief_mode")!=expected:
   verify(false,label+" "+mat.shader.resource_path)
   return
 for m in [g.water_mat,g.floodbeds[0].material_override]:
  if m.get_shader_parameter("water_detail")!=expected:
   verify(false,"Water quality mismatch on "+label)
   return
 verify(true,label)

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
 relief(g,1,"Smooth uses the single offset")
 var sky=g.atmosphere.sky_material
 verify(sky.get_shader_parameter("compact")==true,"Smooth skips the extra cloud and star layers")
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
 verify(g.atmosphere.sky_material==sky and not sky.get_shader_parameter("compact"),"Full sky detail reuses the same shader on preview")
 relief(g,2,"Desktop preview enables parallax")
 verify(g.cam.far==162. and g.sun.shadow_enabled and is_equal_approx(viewport.scaling_3d_scale,.93) and viewport.size==original_size,"Manual settings only affect the 3D view")
 l.web_budget(g,true)
 verify(g.cam.far==162. and g.sun.shadow_enabled and is_equal_approx(viewport.scaling_3d_scale,.93),"Fixed quality survives a slow frame")
 relief(g,2,"Manual quality ignores pressure")
 l._settings_event(["close",JSON.stringify(preset)],g)
 verify(sky.get_shader_parameter("compact"),"Cancel restores the cheaper sky")
 relief(g,1,"Cancel restores lightweight relief")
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
 relief(g,1,"Adaptive desktop limits relief")
 l.web_budget(g,false)
 verify(g.cam.far==162. and g.sun.shadow_enabled and is_equal_approx(viewport.scaling_3d_scale,.93),"Adaptive quality recovers")
 relief(g,2,"Desktop recovers full parallax")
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
 relief(g,1,"Phone Smooth skips marching")
 l.tier=2
 l.web_budget(g,true)
 verify(g.cam.far==54. and is_equal_approx(viewport.scaling_3d_scale,.65),"Smooth limits range without resizing the target on a pan")
 relief(g,0,"Phone sheds displacement under pressure")
 l.tier=0
 l.preferences=previous
 l.web_budget(g,true)
 verify(g.cam.far==140. and is_equal_approx(viewport.scaling_3d_scale,.93),"Phone range limit")
 relief(g,1,"Phone High also avoids the ray search")
 l.tier=2
 l.web_budget(g,true)
 verify(g.cam.far==76. and not g.sun.shadow_enabled and viewport.scaling_3d_scale<.8,"Phone adaptive scaling")
 l.preferences.adaptive=false
 l.safe=true
 l.web_budget(g,true)
 verify(g.cam.far==38. and not g.sun.shadow_enabled and is_equal_approx(viewport.scaling_3d_scale,.82),"Compatibility mode caps unsafe controls")
 relief(g,0,"Compatibility disables relief")
 l.phone=false
 viewport.size=Vector2i(740,338)
 for config in [{"mode":"auto"},{"mode":"smooth","scale":65,"distance":50}]:
  l.preferences=config
  var target=.82 if config.mode=="auto" else .65
  for level in [0,2,1,0]:
   l.tier=level
   l.web_budget(g,true)
   verify(is_equal_approx(viewport.scaling_3d_scale,target) and g.cam.far<=72. and not g.sun.shadow_enabled,"Small recovery viewport keeps a fixed scaled path at tier "+str(level))
 viewport.size=original_size
 l.safe=false
 l.tier=0
 l.preferences={"mode":"auto"}
 l.web_budget(g,false)
 verify(g.cam.far==178. and g.sun.shadow_enabled,"Restore Auto")
 relief(g,2,"Auto restores parallax on all terrain")
 quit(1 if failures else 0)
