extends Control

var art:Texture2D
var logo:Texture2D
const WORLD = "res://village.tscn"
const CREAM = Color("ffefce")
const GOLD = Color("ffca70")
const INK = Color("0a2222")
const KEYS = [
 ["W A S D", "Walk or drive"], ["Shift", "Run"], ["E", "Interact"],
 ["M", "Village map"], ["I", "Bag and shops"], ["V", "Driver view"],
 ["Space", "Brake"], [",   .   /", "Left, right, hazards"], ["H", "All controls"]
]
var selected := 0
var help_open := false
var busy := false
var progress := 0.0
var status := ""
var clock := 0.0
var motion := true
var returning := false
var font := ThemeDB.fallback_font
var bold := FontVariation.new()
var buttons: Array[Rect2] = []

var web_loader
var gallery
var loading_started: int
var story:Button=Button.new()

func _ready():
 if OS.get_cmdline_user_args().has("--test"):
  hide()
  get_tree().change_scene_to_file.call_deferred(WORLD)
  return
 if OS.has_feature("web"):
  web_loader = JavaScriptBridge.get_interface("KadavuLoading")
 # Defer textures even when the engine finishes before the player chooses.
 # The first frame of a direct launch is covered by the browser overlay.
 story.name = "StoryMode"
 story.text = "Story Mode"
 story.disabled = true
 story.focus_mode = Control.FOCUS_NONE
 story.mouse_filter = Control.MOUSE_FILTER_IGNORE
 story.alignment = HORIZONTAL_ALIGNMENT_LEFT
 story.add_theme_font_override("font",bold)
 story.add_theme_font_size_override("font_size",26)
 story.add_theme_color_override("font_disabled_color",Color("b7c5bc"))
 var panel = StyleBoxFlat.new()
 panel.bg_color = Color("102c2bdd")
 panel.content_margin_left = 30
 panel.set_corner_radius_all(7)
 panel.set_border_width_all(1)
 panel.border_color = Color("d6ddbf38")
 story.add_theme_stylebox_override("disabled",panel)
 var badge = Label.new()
 badge.text = "Coming soon"
 badge.position = Vector2(228,17)
 badge.add_theme_font_size_override("font_size",17)
 badge.add_theme_color_override("font_color",GOLD)
 var pill = StyleBoxFlat.new()
 pill.bg_color = Color("ffd68419")
 pill.set_corner_radius_all(16)
 pill.content_margin_left = 14
 pill.content_margin_right = 14
 pill.content_margin_top = 5
 pill.content_margin_bottom = 5
 badge.add_theme_stylebox_override("normal",pill)
 story.add_child(badge)
 add_child(story)
 Engine.max_fps = 60
 bold.base_font = font
 bold.variation_embolden = 0.7
 returning = FileAccess.file_exists("user://monsoon223.json")
 resized.connect(queue_redraw)
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta):
 if motion:
  clock += delta
  queue_redraw()

func text_at(p, label, px, tint=CREAM, strong=false):
 draw_string(bold if strong else font, p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)

func _menu_textures():
 if logo:return
 logo=load("res://branding/manjil-virinja-pookal.png")
 if FileAccess.file_exists("/lobby.webp"):
  var image=Image.load_from_file("/lobby.webp")
  if image and not image.is_empty():art=ImageTexture.create_from_image(image)
 elif not OS.has_feature("web") and ResourceLoader.exists("res://branding/chayakada.webp"):
  art=load("res://branding/chayakada.webp")
 # Direct launch can return to this menu after a failed scene load, when
 # the title image is available but the background was never requested.
 if not art:
  var plain=Image.create(2,2,false,Image.FORMAT_RGB8)
  plain.fill(INK)
  art=ImageTexture.create_from_image(plain)

func _draw():
 buttons.clear()
 if busy:
  if gallery:
   var elapsed = (Time.get_ticks_msec()-loading_started)/1000. if motion else 0.
   gallery.paint(self,elapsed,progress,status)
  else:
   draw_rect(Rect2(Vector2.ZERO,size),INK)
  return
 if OS.has_feature("web") and web_loader and web_loader.waiting():
  story.hide()
  draw_rect(Rect2(Vector2.ZERO,size),INK)
  return
 _menu_textures()
 var wide = size.x / size.y
 var portrait = wide < 1.1
 var image_size = art.get_size()
 var factor = maxf(size.x/image_size.x, size.y/image_size.y)
 var dims = image_size*factor
 var corner = (size-dims)*Vector2(0.73 if portrait else 0.5,0.5)
 draw_texture_rect(art,Rect2(corner,dims),false)
 if motion:
  # Keep the rain behind the veranda rail. Drop positions are stable across frames.
  for i in 125:
   var x = fposmod(i*0.618034,1.0)
   var y = fposmod(i*0.2718+clock*(0.66+(i%7)*0.09),1.0)
   var p = corner+dims*Vector2(0.363+0.337*x,0.147+0.54*y)
   draw_line(p,p+Vector2(-2,11)*factor,Color(1,0.93,0.76,0.22*(1-y)),1.2,true)
 var scale_ui = minf(size.y/900.,size.x/1440.)
 var left = maxf(0.,(size.x-1440.*scale_ui)*0.5)
 var top = (size.y-900.*scale_ui)*0.5
 if portrait:
  scale_ui = minf(size.x/560.,size.y/980.)
  left = (size.x-510.*scale_ui)*0.5
  top = (size.y-900.*scale_ui)*0.5
  draw_rect(Rect2(Vector2.ZERO,size),Color("041819b0"))
 else:
  draw_rect(Rect2(0,0,left+510*scale_ui,size.y),Color("03151644"))
 draw_set_transform(Vector2(left,top),0,Vector2.ONE*scale_ui)
 story.visible = not help_open
 story.position = Vector2(left,top)+Vector2(65,544)*scale_ui
 story.size = Vector2(385,69)
 story.scale = Vector2.ONE*scale_ui
 if help_open:
  draw_rect(Rect2(26,84,464,735),Color("081e1ef5"))
  text_at(Vector2(56,151),"Controls",38,GOLD,true)
  for i in KEYS.size():
   text_at(Vector2(56,220+i*52),KEYS[i][0],22,GOLD,true)
   text_at(Vector2(199,220+i*52),KEYS[i][1],22)
  menu_button(0,709,"Back",left,top,scale_ui)
  return
 draw_texture_rect(logo,Rect2(39,80,438,292),false)
 draw_line(Vector2(71,412),Vector2(128,412),GOLD,1.5)
 text_at(Vector2(149,419),"K A D A V U  /  K E R A L A",18,GOLD,true)
 draw_line(Vector2(386,412),Vector2(442,412),GOLD,1.5)
 menu_button(0,462,"Continue" if returning else "Start Game",left,top,scale_ui)
 menu_button(1,626,"Controls",left,top,scale_ui)
 menu_button(2,708,"Motion     On" if motion else "Motion     Off",left,top,scale_ui)
 if not status.is_empty():text_at(Vector2(67,812),status,17,GOLD)
 text_at(Vector2(68,844),"MVP     /     "+str(ProjectSettings.get_setting("application/config/version")),16,Color("ccdbcc"))

func menu_button(idx,y,label,left,top,k):
 var r = Rect2(65,y,385,69)
 buttons.append(Rect2(Vector2(left,top)+r.position*k,r.size*k))
 var active = selected == idx
 var tint = INK if active else CREAM
 var box = StyleBoxFlat.new()
 box.bg_color = GOLD if active else Color("0c2928bc")
 box.set_corner_radius_all(7)
 draw_style_box(box,r)
 text_at(Vector2(95,y+44),label,27,tint,true)
 if active:
  var p = Vector2(404 + (3*sin(clock*3) if motion else 0),y+34)
  draw_line(p-Vector2(16,0),p+Vector2(9,0),tint,3,true)
  draw_polyline([p+Vector2(0,-10),p+Vector2(10,0),p+Vector2(0,10)],tint,3,true)

func _input(event):
 if busy:
  get_viewport().set_input_as_handled()
  return
 if event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventScreenTouch:
  mouse_default_cursor_shape = CURSOR_ARROW
  for i in buttons.size():
   if buttons[i].has_point(event.position):
    mouse_default_cursor_shape = CURSOR_POINTING_HAND
    selected = i
    queue_redraw()
    if event is InputEventMouseMotion:return
    if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:return
    if event.pressed:
     get_viewport().set_input_as_handled()
     activate()
    return
 elif event.is_action_pressed("ui_cancel") and help_open:
  activate()
 elif event.is_action_pressed("ui_accept"):
  get_viewport().set_input_as_handled()
  activate()
 elif not help_open:
  if event.is_action_pressed("ui_down"):selected=(selected+1)%3
  if event.is_action_pressed("ui_up"):selected=(selected+2)%3
  queue_redraw()

func activate():
 if help_open:
  help_open = false
  selected = 1
 elif selected == 1:
  help_open = true
  selected = 0
 elif selected == 2:
  motion = not motion
 else:
  start_game()
 queue_redraw()

func stage(label:String, fraction:float):
 status = label
 progress = fraction
 if web_loader:web_loader.progress(label,fraction)
 queue_redraw()
 # Let the overlay render before the next batch of synchronous scene work.
 await get_tree().process_frame
 if not web_loader:await get_tree().process_frame

func failed(message):
 busy = false
 if web_loader:web_loader.hide()
 status = message
 queue_redraw()

func start_game():
 if busy:return
 busy = true
 if web_loader:
  art=null
  logo=null
 story.hide()
 loading_started = Time.get_ticks_msec()
 if web_loader:
  web_loader.show(motion)
 elif not gallery:
  gallery = preload("res://postcards.gd").new()
 mouse_default_cursor_shape = CURSOR_ARROW
 await stage("Opening the map",0.)
 var scene:PackedScene
 if OS.has_feature("web"):
  scene = load(WORLD)
 else:
  if ResourceLoader.load_threaded_request(WORLD) != OK:
   failed("Cannot open the village. Try again.")
   return
  var amount = []
  while ResourceLoader.load_threaded_get_status(WORLD,amount) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   progress = float(amount[0])*0.05
   queue_redraw()
   await get_tree().process_frame
  if ResourceLoader.load_threaded_get_status(WORLD)==ResourceLoader.THREAD_LOAD_LOADED:
   scene = ResourceLoader.load_threaded_get(WORLD)
 if scene == null or not scene.can_instantiate():
  failed("Village unavailable. Try again.")
  return
 var fleet = load("res://fleet.gd")
 var keys = fleet.MODELS
 for i in keys.size():
  var key = keys[i]
  await stage("Preparing vehicles",0.055+0.045*i/keys.size())
  if fleet.read_model(key).is_empty():
   failed("Missing vehicle data for "+key+".")
   return
 await stage("Entering Kadavu",0.10)
 var village = scene.instantiate()
 if not village.has_method("run_checks"):
  village.free()
  failed("Village failed to load. Try again.")
  return
 var tree = get_tree()
 village.set_meta(&"route_motion",motion)
 village.startup_progress = stage
 process_mode = Node.PROCESS_MODE_ALWAYS
 tree.paused = true
 tree.root.add_child(village)
 await village.village_loaded
 if web_loader:
  await stage("Starting village life",.99)
  # Leave the overlay and input handler in place for the initial live
  # physics, HUD and WebGL work. The paused scene cannot warm these paths.
  tree.paused = false
  for i in 3:await tree.physics_frame
  await RenderingServer.frame_post_draw
 await stage("Welcome to Kadavu",1.0)
 village.startup_progress = Callable()
 tree.paused = false
 tree.current_scene = village
 if web_loader:web_loader.hide()
 get_parent().queue_free()
