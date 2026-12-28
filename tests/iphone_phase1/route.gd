# Packed build regression. Use a fresh profile and --lab-trace --lab-walk.
extends SceneTree
class Receiver:
 var last={}
 func sample(packet):last=JSON.parse_string(packet)
func _initialize():run.call_deferred()
func run():
 root.size=Vector2i(725,331)
 var args=OS.get_cmdline_user_args()
 var g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 l.phone=false
 l.safe=true
 l.preferences={"mode":"smooth","scale":60,"distance":32,"shadows":false,"adaptive":true,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 # The native driver normally omits the web-only campus prefetch.
 g.school.web_runtime=true
 var receiver=Receiver.new()
 var lab=g.lab_trace
 lab.output=receiver
 var at=g.actor.position
 var max_pupils=0
 var distance=0.
 var start=g.mins
 var steps=0
 while g.game_time<16.5 and steps<650:
  await physics_frame
  steps+=1
  l.select_meshes(g)
  max_pupils=maxi(max_pupils,g.households.lab_pupil_count)
  distance=maxf(distance,g.actor.position.distance_to(at))
  lab.capture(steps*33000)
 var campus=g.school.people.people.size()
 print("Measured ",receiver.last," distance ",distance," max light ",max_pupils)
 var ok=not g.test and start==940. and g.traffic.size()==58 and distance>3. and g.game_time>=16.5
 ok=ok and lab.walk=="done" and lab.held.is_empty() and lab.saves>=1 and lab.save_ok
 ok=ok and (max_pupils>0)==args.has("--lab-pupils") and campus==(0 if args.has("--lab-campus") else 45)
 ok=ok and receiver.last.get("ready",false) and receiver.last.get("walk","")=="done"
 g.free()
 if ok:print("PASS full launch, school, pupils, walking, traffic, autosave and diagnostic data")
 quit(0 if ok else 1)
