extends RefCounted
# The first pack owns a complete, articulated village. Detail is optional.
# Swap geometry on existing nodes so doors, wheel pivots, shadows, indicators,
# collision, occupants and save data keep the same identity throughout.
const Fleet=preload("res://fleet.gd")
const Paint=preload("res://enamel.gd")
const Freight=preload("res://freight.gd")
const FRAME_LIMIT_MS=55.
var staging_path="/tmp/kadavu-vehicle.res"
var bridge
var pending=""
var staged_at=-1
var retry_after={}
var detail={}
var active={}
var next_tick=0
var last_frame=-1
var interested={}
var last_ms=0
var frame_ms=0.
var started=false

func connect_browser():
 if OS.has_feature("web") and FileAccess.file_exists("res://vehicle_stream.json"):
  bridge=JavaScriptBridge.get_interface("KadavuVehicles")

func install(key,path):
 # Each file is independent. CACHE_MODE_IGNORE stops Godot from reusing the
 # previous model at the temporary path, including embedded mesh resources.
 var resource=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
 DirAccess.remove_absolute(path)
 if not resource or not resource.has_meta("parts"):return false
 var rows=resource.get_meta("parts")
 var base=Fleet.read_model(key)
 if rows.size()!=base.size():return false
 for i in rows.size():
  var row=rows[i]
  if row.slice(0,3)!=base[i].slice(0,3) or not row[3] is ArrayMesh:return false
  if row[3].get_surface_count()!=1:return false
  row[3].surface_set_material(0,Fleet.finish_for(key,row[0],row[1]))
 detail[key]=rows
 return true

func switch_mesh(g,art,key,high):
 var rows=detail[key] if high else Fleet.read_model(key)
 var parts=art.get_meta("paint_parts")
 var bare=art.get_meta("bare_bed",false)
 if bare:Freight.bed(art,key,false)
 for row in rows:
  # The driver's own tint and face are bound when the driver is hired.
  if row[0].begins_with("Driver"):continue
  var part=parts.get(row[0]+"/"+row[1])
  if not is_instance_valid(part):continue
  for tag in ["factory_mesh","enamel_delta","laden"]:
   if part.has_meta(tag):part.remove_meta(tag)
  part.mesh=row[3]
 var private_car=key=="taxi" and not art.has_meta("fleet_key")
 if private_car:art.set_meta("fleet_key",key)
 if art.has_meta("stream_paint"):Paint.apply(art,key,art.get_meta("stream_paint"),true)
 if private_car:
  g.road_life.unmark(art)
  art.remove_meta("fleet_key")
 if bare:Freight.bed(art,key,true)
 if art.has_meta("road_grime_state"):preload("res://road_grime.gd").publish(art,art.get_meta("road_grime_state"))
 if high:active[art]=key
 else:active.erase(art)

func tick(g,phone,safe,smooth=false,preview=null):
 # Compatibility mode keeps the working compact models for the whole
 # session, including after a crash while streaming optional detail.
 if not bridge or safe or last_frame==Engine.get_process_frames():return
 last_frame=Engine.get_process_frames()
 var now=Time.get_ticks_msec()
 if last_ms:frame_ms=lerpf(frame_ms,minf(120.,now-last_ms),.12)
 last_ms=now
 if now<next_tick:return
 next_tick=now+240
 if not started:
  if not bridge.playable:return
  started=true
  # Give the first live frames priority over background work.
  if not preview:
   next_tick=now+3000
   return
 var limit=1 if smooth else (2 if phone else 4)
 var radius=9. if smooth else (13. if phone else 19.)
 var eye=g.cam.global_position
 var candidates=[]
 # Inspecting a vehicle pauses village physics. Its model has a separate
 # camera hundreds of metres away, including during orbit and repainting.
 if preview and preview.has_meta("stream_key"):candidates.append([0.,preview])
 for art in ([] if preview else g.get_tree().get_nodes_in_group("stream_vehicle")):
  if not art.is_visible_in_tree():continue
  var d=eye.distance_squared_to(art.global_position)
  if active.has(art):
   # Retain current detail through small camera and frame rate changes.
   d*=.60
  else:
   if d>radius*radius or (frame_ms>32. and d>81.):continue
   if d>36. and not g.cam.is_position_in_frustum(art.global_position):continue
   var shell=art.get_node_or_null("DistanceShell")
   if shell and shell.visible:continue
  if d<radius*radius:candidates.append([d,art])
 candidates.sort_custom(func(a,b):return a[0]<b[0])
 var wanted={}
 for i in mini(limit,candidates.size()):
  var art=candidates[i][1]
  wanted[art]=art.get_meta("stream_key")
  if not interested.has(art):interested[art]=now
 for art in interested.keys():
  if not wanted.has(art):interested.erase(art)
 # Budget painted instances, not just shared resources. One change per
 # interval also prevents a whole traffic queue repainting on a camera cut.
 var keys=wanted.values()
 for art in active.keys():
  if not is_instance_valid(art):
   active.erase(art)
  elif not wanted.has(art):
   var key=active[art]
   switch_mesh(g,art,key,false)
   if not keys.has(key) and not active.values().has(key):detail.erase(key)
   return
 for key in detail.keys():
  if not keys.has(key):detail.erase(key)
 # A download can take several streets to arrive. Keep evicting while
 # it runs and never decode a staged model that has already left view.
 if pending!="":
  # A completed download still needs a synchronous resource decode. The
  # bridge owns one staging slot, so leave the file there across a hitch.
  # Release it if the vehicle leaves or the street stays overloaded.
  if staged_at==-1:
   var result=bridge.poll()
   if result=="":return
   if result!=pending:
    retry_after[pending]=now+60000
    pending=""
    return
   staged_at=now
  var overloaded=not preview and frame_ms>FRAME_LIMIT_MS
  if overloaded and keys.has(pending) and now-staged_at<2500:return
  var key=pending
  pending=""
  staged_at=-1
  if not keys.has(key) or overloaded:DirAccess.remove_absolute(staging_path)
  elif not install(key,staging_path):retry_after[key]=now+60000
  return
 if not preview and frame_ms>FRAME_LIMIT_MS:return
 for art in wanted:
  if active.has(art):continue
  var key=wanted[art]
  if detail.has(key):
   switch_mesh(g,art,key,true)
   next_tick=now+(1100 if phone or frame_ms>32. else 550)
   return
  # Skip passing traffic and brief camera cuts. Request one model only
  # after it has stayed nearby for several samples.
  if now-interested[art]<(200 if preview else 650):continue
  if now>=retry_after.get(key,0) and bridge.request(key):
   pending=key
   return
