extends RefCounted
# Render a complete vehicle or its painted silhouette as one unit. Wheel
# rotations and moving doors must never choose a different level from the cab.
# No visibility, collision or job state on the vehicle itself is changed.
const Fleet=preload("res://fleet.gd")
const NEAR=[17.,27.,42.]
const QUEUE=[13.,17.,24.]
const SHADOW=[29.,42.,54.]
var count=0
var detail=1
var average=0.
var frames=0
var total=0.
var show_stats=false
var last_frame=-1
var masks={}
var entries=[]
var packed_lane=false
var full_count=0
var good_windows=0
var previous_us=0
var slowest=0.
var span_peak=0.
var web=OS.has_feature("web")
var light_mode=false
var recovery=0

func web_budget(g,low):
 light_mode=low
 var viewport=g.get_viewport()
 var pixels=viewport.size.x*viewport.size.y
 var budget=960000. if low else 1640000.
 viewport.scaling_3d_scale=clampf(sqrt(budget/maxf(1.,pixels)),.5,1.)
 g.sun.shadow_enabled=not low
 g.cam.far=118. if low else 178.


func setup(g):
 if not entries.is_empty():return
 if web:
  detail=0
  web_budget(g,false)
  g.get_viewport().size_changed.connect(func():web_budget(g,light_mode))
 for car in g.traffic:
  var art=car.art
  var key=car.model
  var file="res://fleet/far_"+key+".kv"
  if not FileAccess.file_exists(file):continue
  var base=Fleet.read_model("far_"+key)[0][3]
  if not masks.has(key):
   var f=FileAccess.open(file,FileAccess.READ)
   f.seek(39+base.surface_get_array_len(0)*40+base.surface_get_array_index_len(0)*4)
   var length=f.get_32()
   assert(length<1000000)
   masks[key]=f.get_buffer(length*6)
   f.close()
  var proxy=MeshInstance3D.new()
  proxy.name="DistanceShell"
  proxy.mesh=base
  proxy.custom_aabb=AABB(Vector3(-2,-4,-6),Vector3(4,8,12))
  proxy.visibility_range_end=235.
  proxy.visible=false
  art.add_child(proxy)
  if art.get_meta(&"bare_bed",false):preload("res://freight.gd").bed(art,key,true)
  art.set_meta(&"distant_skin",masks[key])
  var parts=art.get_meta(&"paint_parts").values()
  var layers=PackedInt32Array()
  for obj in parts:layers.append(obj.layers)
  entries.append({"car":car,"shell":proxy,"parts":parts,"layers":layers,"near":true,"d2":INF})
  count+=1
 # Two shadow splits keep detailed contact near the camera without redrawing
 # a line of traffic and all roadside buildings into four separate cascades.
 g.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 g.sun.directional_shadow_split_1=.28
 g.sun.directional_shadow_max_distance=SHADOW[detail]

func select_meshes(g):
 var eye=g.cam.global_position
 var crowd=0
 for item in entries:
  var car=item.car
  if not car.body.visible:
   item.d2=INF
   continue
  item.d2=car.art.global_position.distance_squared_to(eye)
  if item.d2<35.*35.:crowd+=1
 # Separate enter and leave thresholds so a moving queue does not repeatedly
 # change all of the meshes when one car passes the outer radius.
 if crowd>=6:packed_lane=true
 elif crowd<=3:packed_lane=false
 var radius=QUEUE[detail] if packed_lane else NEAR[detail]
 full_count=0
 for item in entries:
  if item.d2==INF:continue
  var car=item.car
  var threshold=radius+(2.75 if item.near else 0.)
  var live=item.d2<threshold*threshold or car==g.ride or car.get("borrowed",false) or car.get("clearing",false) or (car==g.hailed and item.d2<32.*32.)
  if live:full_count+=1
  if live==item.near:continue
  item.near=live
  # The driver, bonnet and interior systems own the visible property. Keep
  # their choices intact and only switch the render mask on mesh leaves.
  for i in item.parts.size():
   item.parts[i].layers=item.layers[i] if live else 0
  item.shell.visible=not live

func tick(g,_dt):
 var frame=Engine.get_frames_drawn()
 if frame==last_frame:return
 last_frame=frame
 select_meshes(g)
 # Sample elapsed wall time once per drawn frame. Physics catch-up steps
 # share the same frame, and the engine can clamp the reported delta.
 var now=Time.get_ticks_usec()
 var delta=(now-previous_us)*.000001
 previous_us=now
 if delta<=0. or delta>2.:return
 span_peak=maxf(span_peak,delta)
 # Count slow frames too. Bound a single app-switch spike and require
 # sustained headroom for recovery, avoiding shadow resolution oscillation.
 total+=minf(delta,.2)
 frames+=1
 if total<1.2:return
 average=total/frames
 slowest=span_peak
 span_peak=0.
 frames=0
 total=0.
 if web:
  if average>.041 and not light_mode:web_budget(g,true)
  recovery=recovery+1 if average<.021 else 0
  if light_mode and recovery>=5:web_budget(g,false)
 var level=detail
 if average>.025:
  level=maxi(0,detail-1)
  good_windows=0
 elif average<.018:
  good_windows+=1
  if good_windows>=3:
   level=mini(2,detail+1)
   good_windows=0
 else:good_windows=0
 if detail!=level:
  detail=level
  g.sun.directional_shadow_max_distance=SHADOW[detail]

func draw(h):
 if not show_stats:return
 var at=Vector2(29.,h.size.y*.55)
 h.box(Rect2(at,Vector2(425.,39.)),Color(.045,.112,.09,.93),8)
 h.line_text(at.x+12.,at.y+25.,"%d FPS    %.1f ms    peak %.1f ms    %d draws   %d%%"%[Engine.get_frames_per_second(),average*1000.,slowest*1000.,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),roundi(100*h.get_viewport().scaling_3d_scale)],14,h.white)
