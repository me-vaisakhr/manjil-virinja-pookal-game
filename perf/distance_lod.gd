extends "res://original_distance_lod.gd"

const Enamel=preload("res://enamel.gd")

# Use the rendered frame counter: tick() runs at physics frequency, so its
# own interval can't distinguish a 30 fps browser from a 60 fps browser.
var tier=0
var stable=0
var late=0
var sample_time=0
var sample_frame=0
var smoothed_ms=0.
var last_change=0
var base_rate=0
var base_steps=0
var previous_cap=0
var outdoor_far=0.
var desktop_safe=OS.get_cmdline_user_args().has("--desktop-safe")
var iphone_start=OS.get_cmdline_user_args().has("--iphone-start")
var page_hidden=false
var visibility_callback
var panel
var settings_callback
var preferences={}
var preview_state={}
var next_fps=0
var vehicles=preload("res://vehicle_stream.gd").new()

# Keep the render loop alive for the preview without advancing the clock,
# moving the player or completing an interaction in the background.
func _settings_event(args,g):
 var action=args[0]
 if action=="open":
  if not preview_state.is_empty():return
  preview_state={"paused":g.get_tree().paused,"hud":g.hud.visible,"mouse":Input.mouse_mode}
  g.get_tree().paused=true
  Input.flush_buffered_events()
  # The dialog receives key-up events while it owns focus. Do not leave
  # held steering, throttle or brake keys active when play resumes.
  for code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SHIFT,KEY_SPACE,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
   if Input.is_key_pressed(code):
    var release=InputEventKey.new()
    release.keycode=code
    Input.parse_input_event(release)
  Input.flush_buffered_events()
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  g.hud.hide()
  return
 if preview_state.is_empty():return
 var next=JSON.parse_string(args[1])
 if next is Dictionary and preferences!=next:
  preferences=next
  web_budget(g,light_mode)
 if action=="close":
  g.hud.visible=preview_state.hud
  g.hud.queue_redraw()
  Input.mouse_mode=preview_state.mouse
  g.get_tree().paused=preview_state.paused
  preview_state.clear()
  # A settings visit isn't a slow frame.
  _reset_samples()
  next_fps=0

func _reset_samples():
 previous_us=0
 sample_time=0
 stable=0
 late=0

func _visibility_changed(_args,page):
 # A tab can go away and come back without a single intervening tick.
 page_hidden=page.hidden
 _reset_samples()

func _disconnect_visibility(page):
 page.removeEventListener("visibilitychange",visibility_callback)
 visibility_callback=null

func _disconnect_settings():
 panel.disconnectEngine()
 panel=null
 settings_callback=null

# The cutaway faces the worktop. At the bench retain the street and
# opposite buildings seen through the door, without drawing the district.
func cafe_view(g):
 if not web or outdoor_far<=0.:return
 var distance=outdoor_far
 if g.cafe.watching(g):distance=12.
 elif g.cafe.seated:distance=18. if iphone_start else 32.
 if g.cam.far!=distance:g.cam.far=distance

func web_budget(g,low):
 # The first slow sample often coincides with turning away from the shop.
 # Keep the mobile recovery target allocated across tiers. Let visibility,
 # vehicle detail and simulation frequency absorb load instead.
 var recovery_view=safe and not desktop_safe
 if not safe and not preferences.get("adaptive",true) and tier:
  tier=0
  restore_rate()
 var preset=preferences.get("mode","auto")
 var pressure=(tier>0 if phone else low) and preferences.get("adaptive",true)
 # Keep mobile out of the multi-sample search even on High. Follow adaptive
 # pressure on each platform and bypass all relief in compatibility mode.
 var fast=phone or preset=="smooth" or pressure
 g.set_relief_mode(0 if safe or (phone and pressure) else (1 if fast else 2))
 g.atmosphere.set_compact(safe or pressure or preset=="smooth" or (phone and preset=="auto"))
 if preferences.get("mode","auto")!="auto":
  # The browser selects a bounded canvas. This percentage affects only
  # the 3D pass inside it. UI text stays at screen resolution.
  light_mode=phone or safe or low
  var level=tier if phone or safe else int(low)
  if not safe and not preferences.get("adaptive",true):level=0
  var scale=clampf(preferences.get("scale",100.)/100.,.5,1.)
  var distance=clampf(preferences.get("distance",118.),22. if iphone_start else 50.,140. if phone else 200.)
  if safe:
   scale=minf(scale,.85 if desktop_safe else .82)
   distance=minf(distance,72.)
  # Keep High on the same scaled WebGL path as the other presets.
  # At typical canvas sizes this costs a few pixels per axis
  # and avoids rebuilding the material shaders during a live preview.
  scale=minf(scale,.995 if phone else .999)
  if level>0:
   if recovery_view:
    distance=minf(distance,[72.,48.,38.][level])
   elif phone and preferences.mode=="smooth":
    distance=minf(distance,[80.,68.,54.][level])
   else:
    scale=maxf(.5,scale*sqrt([1.,.74,.54][level]))
    distance=minf(distance,[118.,96.,76.][level] if phone or safe else 118.)
  if iphone_start:
   distance=minf(distance,[42.,30.,24.][level])
   scale=minf(scale,.72)
  g.get_viewport().scaling_3d_scale=scale
  g.sun.shadow_enabled=not safe and level==0 and preferences.get("shadows",false)
  outdoor_far=distance
  cafe_view(g)
  return
 if not (phone or safe):
  super.web_budget(g,low)
  # A native -> scaled transition recompiles the WebGL material variants
  # when Auto first adapts. Keep the same pass across both budgets.
  var viewport=g.get_viewport()
  viewport.scaling_3d_scale=minf(viewport.scaling_3d_scale,.999)
  outdoor_far=g.cam.far
  cafe_view(g)
  return
 light_mode=true
 g.sun.shadow_enabled=false
 outdoor_far=[72.,48.,38.][tier] if recovery_view else (72. if safe else [118.,96.,76.][tier])
 if iphone_start:outdoor_far=[32.,28.,24.][tier]
 cafe_view(g)
 var v=g.get_viewport()
 var pixels=maxf(1.,v.size.x*v.size.y)
 var budget=340000. if safe else 700000.
 if desktop_safe:budget=1160000.
 var target=minf(pixels,budget)*(1. if recovery_view else [1.,.74,.54][tier])
 # Switching between native and scaled targets on GLES changes the
 # tonemapping shader for every visible material. Keep one render path
 # across tiers, even on small phone viewports that fit the full budget.
 var ceiling=(.85 if desktop_safe else .82) if safe else .995
 v.scaling_3d_scale=.6 if iphone_start else clampf(sqrt(target/pixels),.5,ceiling)

func setup(g):
 if OS.has_feature("web") and not panel:
  vehicles.connect_browser()
  var browser=JavaScriptBridge.get_interface("window")
  if browser.hasOwnProperty("KadavuSettings"):
   panel=browser.KadavuSettings
   settings_callback=JavaScriptBridge.create_callback(_settings_event.bind(g))
   preferences=JSON.parse_string(panel.connectEngine(settings_callback))
   g.tree_exiting.connect(_disconnect_settings,CONNECT_ONE_SHOT)
 super.setup(g)
 # Register before the save restores garage liveries. Off-camera cars can
 # keep their paint choices without ever copying an ArrayMesh at startup.
 if web and safe and not desktop_safe:
  for item in entries:item.car.art.set_meta(&"paint_tier",Enamel.Finish.FACTORY)
 if not web or not (phone or safe) or base_rate!=0:return
 base_rate=Engine.physics_ticks_per_second
 base_steps=Engine.max_physics_steps_per_frame
 if iphone_start:
  if OS.has_feature("web"):
   var page=JavaScriptBridge.get_interface("document")
   visibility_callback=JavaScriptBridge.create_callback(_visibility_changed.bind(page))
   page.addEventListener("visibilitychange",visibility_callback)
   _visibility_changed([],page)
   g.tree_exiting.connect(_disconnect_visibility.bind(page),CONNECT_ONE_SHOT)
  # Never queue a burst of catch-up physics on the first expensive frames.
  previous_cap=Engine.max_fps
  Engine.max_physics_steps_per_frame=1
  Engine.physics_ticks_per_second=mini(30,base_rate)
  Engine.max_fps=30
 g.tree_exiting.connect(restore_rate.bind(true),CONNECT_ONE_SHOT)

func restore_rate(leaving=false):
 if base_rate:
  Engine.physics_ticks_per_second=base_rate
  Engine.max_physics_steps_per_frame=1 if iphone_start and not leaving else base_steps
  if iphone_start:
   if leaving:Engine.max_fps=previous_cap
   else:Engine.physics_ticks_per_second=mini(30,base_rate)

func sample(g,ms,now):
 smoothed_ms=ms
 if not safe and not preferences.get("adaptive",true):
  stable=0
  late=0
  return
 # Allow sustained recovery near the iPhone cap of 33.3 ms per draw.
 stable=stable+1 if ms<(36. if iphone_start else 29.) else 0
 late=late+1 if ms>40. else 0
 if now-last_change<2700:return
 var heavy=g.mode in ["jeep","drive","moto","ride","bus"] or g.chaya.busy or g.cafe.locked()
 var next=tier
 if ms>70.:next=2
 elif late>=(1 if heavy else 2):next=mini(2,tier+1)
 elif stable>=6 and not g.cafe.locked():next=maxi(0,tier-1)
 if next==tier:return
 tier=next
 last_change=now
 late=0
 stable=0
 web_budget(g,true)
 # Limit back-to-back whole-world updates during severe stalls. Keep the
 # normal rate as soon as sustained headroom returns.
 if base_rate:
  if tier==2:
   Engine.physics_ticks_per_second=mini(24,base_rate)
   Engine.max_physics_steps_per_frame=1
  else:restore_rate()

func tick(g,dt):
 if panel and preferences.get("fps",false) and Time.get_ticks_msec()>=next_fps:
  next_fps=Time.get_ticks_msec()+1000
  panel.frameRate(Engine.get_frames_per_second())
 # Fast close-ups are not evidence that the whole street can be drawn
 # at higher resolution. Avoid reallocating targets at the camera cut.
 if web and g.cafe.locked():
  recovery=0
  stable=0
 super.tick(g,dt)
 if web:vehicles.tick(g,phone,safe,phone and preferences.get("mode")=="smooth")
 if not web or not (phone or safe):return
 _sample_window(g,Time.get_ticks_msec())

func _sample_window(g,now,frame=-1):
 if page_hidden:return
 var elapsed=now-sample_time
 if sample_time and elapsed<1000:return
 if frame<0:frame=Engine.get_frames_drawn()
 if sample_time:
  # iPhone has an explicit tab-visibility signal. A multi-second stall
  # in the foreground is overload, even if no draw has completed yet.
  if (iphone_start and frame>=sample_frame) or (elapsed<2300 and frame>sample_frame):
   sample(g,float(elapsed)/maxi(1,frame-sample_frame),now)
  else:
   # Browser suspension breaks consecutive overload and recovery windows.
   stable=0
   late=0
 sample_frame=frame
 sample_time=now

func select_meshes(g):
 var compact=safe and not desktop_safe
 if (tier==0 and not compact) or not web or not (phone or safe):
  super.select_meshes(g)
  return
 # Reuse the game's existing painted shells. Never mask the current ride,
 # a player-controlled vehicle, a boarding vehicle, or a nearby hailed car.
 var eye=g.cam.global_position
 full_count=0
 var radius=12. if tier<2 else 9.
 var preheated=false
 var reach=maxf(outdoor_far,g.cam.far)
 for item in entries:
  var c=item.car
  if not c.body.visible:
   item.d2=INF
   if compact:Enamel.set_tier(c.art,c.model,Enamel.Finish.FACTORY)
   continue
  item.d2=c.art.global_position.distance_squared_to(eye)
  var threshold=radius+(2.5 if item.near else 0.)
  var live=item.d2<threshold*threshold or c==g.ride or c.get("borrowed",false) or c.get("clearing",false) or (c==g.hailed and item.d2<1024.) or g.board.get("art")==c.art
  if compact:
   # Prepare approaching cars one at a time. The guard around the far
   # plane includes the length of the vehicle. Retain both finishes a
   # little longer on departure to avoid churn around a corner.
   var before=c.art.get_meta(&"paint_tier")
   var desired=Enamel.Finish.FACTORY
   if live or (before==Enamel.Finish.FULL and item.d2<(radius+9.)*(radius+9.)):
    desired=Enamel.Finish.FULL
   elif item.d2<(reach+5.)*(reach+5.) or (before!=Enamel.Finish.FACTORY and item.d2<(reach+16.)*(reach+16.)):
    desired=Enamel.Finish.SHELL
   if not preheated and g.ready_to_play:
    if item.d2<(radius+5.)*(radius+5.):desired=Enamel.Finish.FULL
    elif item.d2<(reach+10.)*(reach+10.):desired=maxi(desired,Enamel.Finish.SHELL)
    if desired>before:preheated=true
   if desired!=before:Enamel.set_tier(c.art,c.model,desired)
  if live:full_count+=1
  if live==item.near:continue
  item.near=live
  for i in item.parts.size():
   item.parts[i].layers=item.layers[i] if live else 0
  item.shell.visible=not live
