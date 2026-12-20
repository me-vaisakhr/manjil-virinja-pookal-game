extends SceneTree
class Sink:
 func paint(raw):print("HUD ",raw)
func _initialize():
 go.call_deferred()
func go():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 print("PLAY ",g.ready_to_play," ",g.survey.streaming)
 print("HUD SCRIPT ",g.hud.get_script().resource_path)
 g.hud.phone_ui=Sink.new()
 g.hud.touch=true
 g.prompt="Weed · Heading 61%"
 g.hud.queue_redraw()
 await process_frame
 await process_frame
 assert("Weed · Heading" in g.hud.previous)
 g.hud.touch=false
 var lod=g.distance_lod
 lod.web=true
 lod.phone=true
 var scales=[]
 for tier in [0,1,2,0]:
  lod.tier=tier
  lod.web_budget(g,true)
  scales.append(g.get_viewport().scaling_3d_scale)
 print("BUDGET ",scales)
 assert(scales[0]>scales[1] and scales[1]>scales[2] and scales[0]==scales[3])
 assert(g.cam.far==118. and not g.sun.shadow_enabled)
 lod.web=false
 load("res://chaya_checks.gd").run(g)
 var s=g.survey
 g.cam.far=118.
 var times=[]
 var chunks=0
 for i in 540:
  var z=-i*.6
  g.actor.position=Vector3(g.road(z),1,z)
  g.jeep.position=g.actor.position
  g.cam.position=g.actor.position+Vector3(0,2,5)
  var before=Time.get_ticks_usec()
  var count=s.meshes.size()
  await s.stream(g)
  times.append(Time.get_ticks_usec()-before)
  chunks=maxi(chunks,s.meshes.size()-count)
  if i%30==0:await process_frame
 times.sort()
 print("DRIVE terrain us median ",times[270]," p95 ",times[513]," p99 ",times[534]," peak ",times[-1]," max added ",chunks)
 quit()
