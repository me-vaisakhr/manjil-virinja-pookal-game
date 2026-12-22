
# Loop over the same road and return to the same view each minute.
# Script the transform so traffic and physics cannot divert the benchmark.
var qa_meter
var qa_start=-1
var qa_next=0
var qa_boarded=false
func _physics_process(dt):
 if ready_to_play:
  var now=Time.get_ticks_msec()
  if qa_start<0:
   qa_start=now
   qa_meter=JavaScriptBridge.get_interface("Meter")
  var elapsed=(now-qa_start)*.001
  if not qa_boarded and elapsed>3.:
   actor.position=jeep_art.to_global(Vector3(-1.8,0.,-.3))
   pos=actor.position
   active="Jeep"
   interact()
   qa_boarded=true
  if mode=="jeep" and board.is_empty():
   var phase=fmod(elapsed,60.)*TAU/60.
   var z=-180.+180.*cos(phase)
   var x=road(z)
   jeep.position=Vector3(x,tyre_height(x,z)+.65,z)
   jeep.rotation=Vector3(0.,PI if phase<PI else 0.,0.)
   jeep.linear_velocity=Vector3.ZERO
   jeep.angular_velocity=Vector3.ZERO
   travel_view=int(elapsed/10.)%3==1
   yaw=jeep.rotation.y+PI+sin(phase*5.)*(.45 if travel_view else 1.4)
   gaze_return=2.
  if now>=qa_next and qa_meter:
   qa_next=now+5000
   qa_meter.sample(roundi(elapsed),mode,Engine.get_frames_drawn(),get_tree().get_node_count(),survey.meshes.size(),Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),Performance.get_monitor(Performance.MEMORY_STATIC),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),distance_lod.tier)
 super._physics_process(dt)
