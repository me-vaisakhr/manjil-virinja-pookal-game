
var qa_time=0.
var qa_idx=0
var qa_last_frame=0
var qa_cpu=0
var qa_phase="spawn"
var qa_meter
func _physics_process(dt):
 var at=Time.get_ticks_usec()
 if ready_to_play:
  if not qa_meter and OS.has_feature("web"):qa_meter=JavaScriptBridge.get_interface("Meter")
  var frame=Engine.get_frames_drawn()
  if frame!=qa_last_frame and qa_meter:
   qa_meter.mark(qa_phase,qa_cpu/1000.,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000.,distance_lod.tier)
   qa_last_frame=frame
   qa_cpu=0
  test=true
  qa_time+=dt
  if distance_lod.safe and qa_idx==0 and qa_time>1.:
   qa_phase="First pan"
   yaw+=dt*3.
   # Exercise the first slow sample even on a fast desktop GPU.
   if qa_time>1.5 and distance_lod.tier==0:
    distance_lod.sample(self,110.,Time.get_ticks_msec()+3000)
  if qa_idx==0 and qa_time>(3. if distance_lod.safe else 1.):
   qa_time=1.
   qa_idx+=1
   qa_phase="Tea"
   var person=cast[1]
   person.root.visible=true
   person.root.position=chaya.board.position
   person.root.rotation.y=chaya.board.rotation.y
   chaya.cancel(self)
   chaya.begin(self)
  if qa_idx==1 and qa_time>4.:
   qa_idx+=1
   qa_phase="Turn camera"
   chaya.cancel(self)
  if qa_idx==2:
   yaw+=3.4*dt
   if qa_time>6.:
    qa_phase="Enter jeep"
    qa_idx+=1
    actor.position=jeep_art.to_global(Vector3(-1.8,0.,-.3))
    pos=actor.position
    active="Jeep"
    interact()
  if qa_idx==3 and board.is_empty() and qa_time>6.3:
   qa_phase="Cabin 1"
   qa_time=0.
   qa_idx+=1
   travel_view=true
   yaw=seat_frame().basis.get_euler().y
   pitch=.085
   gaze_return=0.
  if qa_idx==4 and qa_time>1.3:
   qa_phase="Chase 1"
   qa_idx+=1
   travel_view=false
  if qa_idx==5 and qa_time>2.5:
   qa_phase="Cabin 2"
   qa_idx+=1
   travel_view=true
  if qa_idx==6 and qa_time>3.8:
   qa_phase="Driving"
   qa_idx+=1
   travel_view=false
   var e=InputEventKey.new()
   e.physical_keycode=KEY_W
   e.keycode=KEY_W
   e.pressed=true
   Input.parse_input_event(e)
  if qa_idx==7 and qa_time>7.5:
   qa_phase="Done"
   qa_idx+=1
   var e=InputEventKey.new()
   e.physical_keycode=KEY_W
   e.keycode=KEY_W
   e.pressed=false
   Input.parse_input_event(e)
 super._physics_process(dt)
 qa_cpu+=Time.get_ticks_usec()-at
