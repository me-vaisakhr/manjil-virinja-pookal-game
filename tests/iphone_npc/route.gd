# Native simulation check. The headless renderer cannot predict Safari FPS or memory.
extends SceneTree
class Sink:
 var last={}
 func sample(payload):
  # A save event can arrive between two performance windows.
  var row=JSON.parse_string(payload)
  if row.event=="window":last=row
func _initialize():run.call_deferred()

# Count distinct geometry, excluding any templates already present before
# the school approached. This is a geometry count, not a VRAM estimate.
func vertices(person,seen):
 var total=0
 for node in person.root.find_children("*","MeshInstance3D",true,false):
  var mesh=node.mesh
  if not mesh is ArrayMesh or seen.has(mesh):continue
  seen[mesh]=true
  for j in mesh.get_surface_count():total+=mesh.surface_get_array_len(j)
 return total

# Capture the same crowd that was present in the last good iPhone sample.
# Include hidden child templates and count shared meshes just once.
func traffic_sample(g,lane):
 var h=g.households
 var seen={}
 var count=0
 var cached=0
 var ids=[]
 for key in h.cast.templates:
  if key>=100:
   cached+=1
   count+=vertices(h.cast.templates[key],seen)
 for a in h.visible:
  if a.pupil>=0 and a.m and a.m.root.is_visible_in_tree():
   ids.append(a.pupil)
   count+=vertices(a.m,seen)
 ids.sort()
 print("Traffic checkpoint ",g.game_time," at ",g.pos," household ",h.lab_rig_builds,
  " child templates ",cached," unique child vertices ",count," pupils ",ids)
 if absf(g.game_time-25.558)>.001 or g.pos.distance_to(Vector3(-1.52,0.,-3.53))>.05:return false
 # Sabu is a bus passenger. Keep him and all 24 walkers in the scene.
 if count<=0 or ids!=[1,2,4,6,7,8,9,11,13,14,16,18,22,23,25,27,28,29,30,32,34,35,36,37,39]:return false
 if lane:
  print("Lane walkers ",h.lane.built," active ",h.lane.active.size()," close-ups ",h.lane.upgrades)
  return h.lab_rig_builds==5 and cached==1 and h.lane.built==12 and h.lane.compact.is_empty() and count<70000
 return not h.lane and h.lab_rig_builds==17 and cached==10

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
 var traffic=args.has("--test-traffic-path")
 var lane=args.has("--lab-lane") and args.has("--iphone-start")
 var replay=args.has("--test-school-path")
 var school=args.has("--iphone-start") and args.has("--lab-school")
 var checked=false
 var templates={}
 while g.game_time<91. and steps<5800:
  await physics_frame
  steps+=1
  if replay or traffic:
   # CUT reached 24 Hz after two 30 Hz ticks. The earlier walk took one.
   if g.game_time>=(.066 if traffic else .03) and l.tier!=2:
    l.tier=2
    l.web_budget(g,true)
    Engine.physics_ticks_per_second=24
   l.page_hidden=true # Disable adaptive changes in the native test only.
  l.select_meshes(g)
  high=maxi(high,g.households.lab_pupil_count)
  if g.lab_bikes:vehicles=maxi(vehicles,g.lab_bikes.active)
  skipped=maxi(skipped,g.contact_light.animals.birds.lab_skipped)
  lab.capture(steps*33000)
  if not stages.has(lab.walk):stages.append(lab.walk)
  if traffic and lane:
   var walkers=g.households.lane
   ok=ok and walkers.compact.size()+int(not walkers.pending.is_empty())<=2
   if walkers.pending.get("part")==1:
    var a=walkers.active[walkers.pending.id]
    print("Detail request ",g.game_time," pupil ",a.pupil," route ",a.world.distance_to(g.pos),
     " actual ",a.m.root.global_position.distance_to(g.pos)," camera ",a.m.root.global_position.distance_to(g.cam.global_position))
  if traffic and not checked and g.game_time>=25.558:
   checked=true
   ok=traffic_sample(g,lane) and ok
  if replay and not checked:
   var cast=g.school.people
   if cast.lab_builds==0:templates=g.households.cast.templates.duplicate()
   if g.game_time>=39.066:
    checked=true
    var seen={}
    var count=0
    var visible=0
    for m in templates.values():vertices(m,seen)
    var cache=g.households.cast.templates
    for key in cache:
     if not templates.has(key):count+=vertices(cache[key],seen)
    for m in cast.people:
     if m.root.visible:visible+=1
     count+=vertices(m,seen)
    print("School checkpoint ",g.game_time," at ",g.pos," slots ",cast.lab_builds," light ",cast.lab_light," visible ",visible," extra templates ",cache.size()-templates.size()," unique mesh vertices ",count)
    ok=ok and absf(g.game_time-39.067)<.001 and g.pos.distance_to(Vector3(-2.42,0.,-12.76))<.1
    ok=ok and cast.lab_builds==12 and visible==0 and count>0
    ok=ok and cast.lab_light==(12 if school else 0)
    if school:ok=ok and cache==templates and cast.phone_school.parts==0
  if int(g.game_time)!=prev:
   prev=int(g.game_time)
   if prev in [8,11,15,19,27,30] or prev>=36 and (prev<=46 or prev>=57):
    print("sim ",prev," ",lab.walk," ",g.pos," household ",g.households.lab_rig_builds," campus ",g.school.people.lab_builds," boards ",g.slates.lab_creates)
  if g.game_time>=30. and g.game_time<31.:
   ok=ok and g.school.people.lab_builds==0
   if args.has("--lab-close"):ok=ok and g.households.lab_rig_builds<26
 if replay or traffic:ok=ok and checked
 if traffic and lane:
  var job=g.households.lane
  print("After traffic ",job.built," walkers, ",job.upgrades," close-ups, ",job.active.size()," remaining")
  ok=ok and job.upgrades>0 and job.active.is_empty() and job.compact.is_empty() and job.pending.is_empty()
  ok=ok and sink.last.laneBuilt==job.built and sink.last.laneActive==0 and sink.last.laneTemplates==1
 if school:
  ok=ok and sink.last.campusFull<=3 and sink.last.campusUpgrades>0
  ok=ok and sink.last.campusLight+sink.last.campusFull==13
 ok=ok and stages==["waiting","right","diagonal","forward","traffic","school","office","north","bend","west","fields","turn","done"]
 ok=ok and g.game_time>=91. and high>0 and lab.save_ok and lab.saves>=1 and lab.held.is_empty()
 ok=ok and absf(g.pos.z+80.)<2. and absf(g.pos.x+24.)<.8 and g.yaw>=1.85
 ok=ok and sink.last.campus==(13 if args.has("--lab-roster") else 45)
 ok=ok and sink.last.boardCreates==(0 if args.has("--lab-slate") else 1)
 ok=ok and vehicles>0 and skipped>0 and sink.last.staged>0
 if args.has("--lab-district"):
  ok=ok and sink.last.districtBuilds==0 and sink.last.districtDeferred>0
  if args.has("--lab-near"):
   ok=ok and sink.last.districtRadius==50. and sink.last.districtParts==0
   # Let a real resident reach the fields on her own timetable.
   while g.game_time<170. and steps<8200 and sink.last.districtBuilds==0:
    await physics_frame
    steps+=1
    l.select_meshes(g)
    lab.capture(steps*33000)
    if sink.last.districtPartMs>0. and sink.last.sim!=prev:
     prev=sink.last.sim
     print("District steps ",sink.last.districtParts," slowest ",sink.last.districtPart," ",sink.last.districtPartMs," ms at ",prev)
   print("Field encounter ",g.game_time," ",sink.last.get("districtId")," range ",sink.last.get("districtRange")," camera ",sink.last.get("districtCameraRange"))
   ok=ok and sink.last.districtBuilds==1 and sink.last.districtActive==1
   ok=ok and sink.last.get("districtId")=="district/112" and sink.last.get("districtRange",100.)<54.
   ok=ok and sink.last.districtParts==(19 if args.has("--lab-cut") else 8) and sink.last.districtCancels==0
   ok=ok and minf(sink.last.get("districtCameraRange",200.),sink.last.districtRange)<=sink.last.districtRadius+.1
  else:ok=ok and sink.last.districtRadius==64.
 else:
  ok=ok and sink.last.districtBuilds>0 and sink.last.districtRadius==116.
 print("route ",ok," ",stages," ",sink.last)
 g.free()
 quit(0 if ok else 1)
