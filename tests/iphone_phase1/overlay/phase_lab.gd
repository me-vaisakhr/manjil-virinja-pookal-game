extends Node
# Only added to the opt-in iPhone pack. Measure wall time between completed
# draws and keep fixed-size peaks. Leave the normal two-second meter intact.
const Paint=preload("res://enamel.gd")
const WINDOW_US=250000
const MIB=1048576.
var output
var foreground=true
var previous=-1
var elapsed=0
var frames=0
var peak_us=0
var school_us=0
var households_us=0
var saves=0
var saving_since=0
var save_ms=0.
var save_ok=true
const MONITORS=[
 Performance.TIME_PHYSICS_PROCESS,Performance.TIME_PROCESS,
 Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME,
 Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME,
 Performance.RENDER_VIDEO_MEM_USED,Performance.RENDER_BUFFER_MEM_USED,
 Performance.RENDER_TEXTURE_MEM_USED,Performance.OBJECT_NODE_COUNT]
const KEYS=["physics","process","draws","prims","vram","buffers","textures","nodes"]
const FACTORS=[1000.,1000.,1.,1.,1./MIB,1./MIB,1./MIB,1.]
var peaks=PackedFloat64Array()
var walk="off"
var held=[]

func _ready():
 if OS.get_cmdline_user_args().has("--lab-walk"):walk="waiting"
 set_physics_process(walk=="waiting")
 peaks.resize(MONITORS.size())
 if OS.has_feature("web"):output=JavaScriptBridge.get_interface("KadavuLab")
 RenderingServer.frame_post_draw.connect(_frame)
 _send("boot")

func _exit_tree():
 _cancel_walk()
 RenderingServer.frame_post_draw.disconnect(_frame)
 output=null

func _notification(what):
 if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:_cancel_walk()
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
  _cancel_walk()
  foreground=false
  _clear()
 elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
  foreground=true
  _clear()

func _key(code,down):
 if down:held.append(code)
 elif held.has(code):held.erase(code)
 else:return
 var e=InputEventKey.new()
 e.keycode=code
 e.physical_keycode=code
 e.pressed=down
 Input.parse_input_event(e)
 Input.flush_buffered_events()

func _cancel_walk():
 if walk in ["off","done","cancelled"]:return
 walk="cancelled"
 set_physics_process(false)
 for code in held.duplicate():_key(code,false)

# Use the same keyboard events as the touch controls. Simulation time keeps
# the path comparable when the browser drops frames or changes physics rate.
func _physics_process(_dt):
 var g=get_parent()
 if not foreground or not g.ready_to_play or g.startup_progress.is_valid():return
 var t=g.game_time-8.
 if t<0.:return
 if g.frozen or g.help or g.show_map or g.dialogue!="" or g.mode!="foot":
  _cancel_walk()
  return
 for code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SHIFT]:
  if not held.has(code) and Input.is_key_pressed(code):
   _cancel_walk()
   return
 if walk=="waiting":
  walk="right"
  _key(KEY_D,true)
  _key(KEY_SHIFT,true)
 if walk=="right" and t>=.83:
  walk="diagonal"
  _key(KEY_W,true)
 if walk=="diagonal" and t>=2.04:
  walk="forward"
  _key(KEY_D,false)
 if walk=="forward" and t>=2.83:
  _key(KEY_W,false)
  _key(KEY_SHIFT,false)
  walk="done"
  set_physics_process(false)

func _clear(boundary=-1):
 previous=boundary
 elapsed=0
 frames=0
 peak_us=0
 school_us=0
 households_us=0
 peaks.fill(0.)

func village_ready():
 _send("ready")
 _clear()

func begin_save():
 _send("save-start")
 saving_since=Time.get_ticks_usec()

func end_save(success):
 save_ms=snappedf((Time.get_ticks_usec()-saving_since)*.001,.01)
 save_ok=success
 if success:saves+=1
 _send("save-end")

func _frame():
 if foreground and output:capture(Time.get_ticks_usec())

func capture(now:int):
 # Godot updates a few monitors less frequently than draws. Report the
 # highest observed value, without forcing a WebGL readback or sync.
 for i in MONITORS.size():
  var value=Performance.get_monitor(MONITORS[i])
  if is_finite(value) and value>peaks[i]:peaks[i]=value
 if previous<0:
  previous=now
  return
 var gap=now-previous
 if gap<=0:return
 previous=now
 elapsed+=gap
 peak_us=maxi(peak_us,gap)
 frames+=1
 if elapsed>=WINDOW_US:
  _send("window")
  _clear(now)

func _send(kind):
 if not output:return
 var g=get_parent()
 var row={
  "event":kind,"ready":g.ready_to_play,"sim":snappedf(g.game_time,.001),
  "mins":snappedf(g.mins,.001),"tier":g.distance_lod.get("tier"),
  "far":snappedf(g.cam.far,.01) if is_instance_valid(g.cam) else 0.,
  "scale":roundi(get_viewport().scaling_3d_scale*100.),
  "campus":g.school.people.people.size(),"pupils":g.households.lab_pupil_count,
  "pupilBuilds":g.households.lab_pupil_builds,"rigBuilds":g.households.lab_rig_builds,
  "paintChanges":Paint.lab_paint_changes,"repaints":Paint.lab_repaints,
  "saves":saves,"saveMs":save_ms,"saveOk":save_ok,"walk":walk,"frames":0,"dt":0}
 if g.ready_to_play and is_instance_valid(g.get("actor")):
  row.x=snappedf(g.actor.position.x,.1)
  row.z=snappedf(g.actor.position.z,.1)
 if kind=="window":
  row.frames=frames
  row.dt=snappedf(elapsed*.001,.01)
  row.fps=snappedf(frames*1000000./elapsed,.1)
  row.peak=snappedf(peak_us*.001,.01)
  row.schoolMs=snappedf(school_us*.001,.01)
  row.householdsMs=snappedf(households_us*.001,.01)
  for i in MONITORS.size():
   # Some release builds report zero for unavailable monitors.
   if peaks[i]>0.:row[KEYS[i]]=snappedf(peaks[i]*FACTORS[i],.01)
 output.sample(JSON.stringify(row))
