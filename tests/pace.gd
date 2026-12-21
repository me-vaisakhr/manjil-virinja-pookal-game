extends SceneTree
# Deterministic camera sweep in the web pack. Never write to the player's save.
func _initialize():go.call_deferred()
func go():
 var started=Time.get_ticks_msec()
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 print("Village startup ms ",Time.get_ticks_msec()-started)
 g.saved_time=INF
 g.trails.scan=INF
 g.leave_vehicle(Vector3(-2.,.1,4.))
 var pairs=[]
 var times=[]
 for i in 360:
  var begin=Time.get_ticks_usec()
  g.yaw=i*.043
  g._physics_process(1./60.)
  var start=Time.get_ticks_usec()
  g._physics_process(1./60.)
  times.append(Time.get_ticks_usec()-start)
  pairs.append(Time.get_ticks_usec()-begin)
  await process_frame
 pairs.sort()
 print("CPU pair us median ",pairs[180]," p95 ",pairs[342]," p99 ",pairs[356]," peak ",pairs[-1])
 times.sort()
 print("CPU catch-up us median ",times[180]," p95 ",times[342]," p99 ",times[356]," peak ",times[-1])
 quit()
