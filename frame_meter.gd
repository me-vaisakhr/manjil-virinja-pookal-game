extends Node

# Opt in at launch with ?stats=1 on the web or -- --stats on desktop.
# The game runs physics and rendering at different rates. Sample wall time
# between actual draw notifications, not physics ticks or browser callbacks.
const WINDOW_US=2000000
const CAPACITY=256
var previous=-1
var elapsed=0
var intervals=PackedInt64Array()
var panel
var readout:Label
var timed_viewport=RID()
var foreground=true

static func install(game):
 var output
 if OS.has_feature("web"):
  var browser=JavaScriptBridge.get_interface("window")
  if not browser.hasOwnProperty("KadavuMeter"):return
  output=browser.KadavuMeter
 elif not OS.get_cmdline_user_args().has("--stats"):return
 var meter=new()
 meter.panel=output
 game.add_child(meter)

func _ready():
 if not panel and DisplayServer.get_name()!="headless":
  var layer=CanvasLayer.new()
  layer.layer=30
  add_child(layer)
  var area=CenterContainer.new()
  area.mouse_filter=Control.MOUSE_FILTER_IGNORE
  layer.add_child(area)
  area.anchor_right=1.
  area.anchor_top=.24
  area.anchor_bottom=.24
  readout=Label.new()
  area.add_child(readout)
  readout.mouse_filter=Control.MOUSE_FILTER_IGNORE
  readout.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  readout.add_theme_font_size_override("font_size",19)
  readout.add_theme_color_override("font_color",Color("ffeed1"))
  var card=StyleBoxFlat.new()
  card.bg_color=Color("061f1ce6")
  card.set_corner_radius_all(10)
  card.set_content_margin_all(12)
  readout.add_theme_stylebox_override("normal",card)
  readout.hide()
 # Only request the engine's delayed viewport timestamps on RenderingDevice.
 # Compatibility/WebGL has no reliable GPU clock. Never wait on GPU readback.
 if not OS.has_feature("web") and RenderingServer.get_rendering_device()!=null:
  timed_viewport=get_viewport().get_viewport_rid()
  RenderingServer.viewport_set_measure_render_time(timed_viewport,true)
 RenderingServer.frame_post_draw.connect(_frame)

func _exit_tree():
 RenderingServer.frame_post_draw.disconnect(_frame)
 if timed_viewport.is_valid():
  RenderingServer.viewport_set_measure_render_time(timed_viewport,false)
 if panel:panel.paint("")

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
  foreground=false
  reset()
 elif what==NOTIFICATION_APPLICATION_FOCUS_IN or what==NOTIFICATION_APPLICATION_RESUMED:
  foreground=true
  reset()

func reset():
 if previous<0:return
 previous=-1
 elapsed=0
 intervals.clear()
 if panel:panel.paint("")
 if readout:readout.hide()

func sample(now:int):
 if previous<0:
  previous=now
  return
 var gap=now-previous
 if gap<=0:return
 previous=now
 elapsed+=gap
 intervals.append(gap)
 var count=intervals.size()
 if elapsed<WINDOW_US and count<CAPACITY:return
 intervals.sort()
 var result={"fps":count*1e6/elapsed,"p95":intervals[ceili(.95*count)-1]*.001,"peak":intervals[-1]*.001}
 intervals.clear()
 elapsed=0
 return result

static func reading(label,value,unit):
 if value<=0. or not is_finite(value):return ""
 return "%s %.1f%s"%[label,value,unit]

func report(timing):
 var details=PackedStringArray()
 var viewport=get_viewport()
 var draws=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
 var gpu=0.
 if timed_viewport.is_valid():gpu=RenderingServer.viewport_get_measured_render_time_gpu(timed_viewport)
 # These are separate engine monitors, not additive parts of the p95 time.
 # Release exports can leave some monitors at zero. Omit unavailable data.
 for item in [
  reading("Process",Performance.get_monitor(Performance.TIME_PROCESS)*1000.,"ms"),
  reading("Physics",Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.,"ms"),
  reading("GPU",gpu,"ms")
 ]:
  if item:details.append(item)
 var resources=PackedStringArray(["3D %d%%"%roundi(viewport.scaling_3d_scale*100)])
 if draws>0.:resources.append("%d draws"%int(draws))
 var primitives=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
 if primitives>0.:resources.append("%dk primitives"%roundi(primitives*.001))
 for item in [
  reading("Static",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,"MiB"),
  reading("VRAM",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,"MiB")
 ]:
  if item:resources.append(item)
 var lines=PackedStringArray(["%.1f FPS  ·  p95 %.1fms  ·  peak %.1fms"%[timing.fps,timing.p95,timing.peak]])
 if details:lines.append("  ·  ".join(details))
 lines.append("  ·  ".join(resources))
 return "\n".join(lines)

func _frame():
 var game=get_parent()
 if not foreground or not can_process() or game.frozen or game.help or game.show_map or game.dialogue!="" or game.wardrobe!=null or game.viewer!=null:
  reset()
  return
 var timing=sample(Time.get_ticks_usec())
 if timing==null:return
 var result=report(timing)
 if panel:panel.paint(result)
 elif readout:
  readout.text=result
  readout.show()
 else:print("Frame meter   ",result.replace("\n","   "))
