# Native simulation check. The headless renderer cannot predict Safari FPS or memory.
extends SceneTree
class Sink:
 var last={}
 func sample(payload):last=JSON.parse_string(payload)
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
 g.school.web_runtime=true
 var sink=Sink.new()
 var lab=g.lab_trace
 lab.output=sink
 var ok=not g.test and g.mins==940. and g.traffic.size()==58
 var steps=0
 var high=0
 var vehicles=0
 var skipped=0
 var prev=-1
 var stages=[]
 while g.game_time<91. and steps<5800:
  await physics_frame
  steps+=1
  l.select_meshes(g)
  high=maxi(high,g.households.lab_pupil_count)
  if g.lab_bikes:vehicles=maxi(vehicles,g.lab_bikes.active)
  skipped=maxi(skipped,g.contact_light.animals.birds.lab_skipped)
  lab.capture(steps*33000)
  if not stages.has(lab.walk):stages.append(lab.walk)
  if int(g.game_time)!=prev:
   prev=int(g.game_time)
   if prev in [8,11,15,19,27,30] or prev>=36 and (prev<=46 or prev>=57):
    print("sim ",prev," ",lab.walk," ",g.pos," household ",g.households.lab_rig_builds," campus ",g.school.people.lab_builds," boards ",g.slates.lab_creates)
  if g.game_time>=30. and g.game_time<31.:
   ok=ok and g.school.people.lab_builds==0
   if args.has("--lab-close"):ok=ok and g.households.lab_rig_builds<26
 ok=ok and stages==["waiting","right","diagonal","forward","traffic","school","office","north","bend","west","fields","turn","done"]
 ok=ok and g.game_time>=91. and high>0 and lab.save_ok and lab.saves>=1 and lab.held.is_empty()
 ok=ok and absf(g.pos.z+80.)<2. and absf(g.pos.x+24.)<.8 and g.yaw>=1.85
 ok=ok and sink.last.campus==(13 if args.has("--lab-roster") else 45)
 ok=ok and sink.last.boardCreates==(0 if args.has("--lab-slate") else 1)
 ok=ok and vehicles>0 and skipped>0 and sink.last.staged>0
 if args.has("--lab-district"):
  ok=ok and sink.last.districtBuilds==0 and sink.last.districtDeferred>0
  ok=ok and sink.last.districtRadius==64.
 else:
  ok=ok and sink.last.districtBuilds>0 and sink.last.districtRadius==116.
 print("route ",ok," ",stages," ",sink.last)
 g.free()
 quit(0 if ok else 1)
