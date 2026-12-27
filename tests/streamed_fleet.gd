extends SceneTree
# Run against the split PCK with the directory of its matching .bin files
# after --. Use one staging path repeatedly, like the browser bridge.
const Fleet=preload("res://fleet.gd")
const Paint=preload("res://enamel.gd")
const Freight=preload("res://freight.gd")
const Stream=preload("res://vehicle_stream.gd")
const SCHEME={"body":Color("ae115e"),"roof":Color("24a87c"),"rims":Color("dc8320"),"wear":.2}

class Host extends Node3D:
 var cam=Camera3D.new()
 var playable=true
 var requests=[]
 var result=""
 func request(key):
  requests.append(key)
  return true
 func poll():
  var value=result
  result=""
  return value

var stream=Stream.new()
var host=Host.new()

func _init():run.call_deferred()

func tick(smooth=false,frame_ms=0.):
 stream.last_frame=-1
 stream.next_tick=0
 stream.last_ms=0
 stream.frame_ms=frame_ms
 var t=Time.get_ticks_usec()
 stream.tick(host,true,false,smooth)
 return (Time.get_ticks_usec()-t)/1000.

func stage(path,file,size):
 var bytes=FileAccess.get_file_as_bytes(file).decompress(size,FileAccess.COMPRESSION_GZIP)
 if bytes.size()!=size:return false
 var out=FileAccess.open(path,FileAccess.WRITE)
 if not out:return false
 out.store_buffer(bytes)
 out.close()
 return true

func check_parts(art,parts,poses,paint,key,high):
 if art.get_meta("paint_parts")!=parts:return false
 if Freight.NATIVE.has(key) and not parts["Body/paint"].mesh.has_meta("bare"):return false
 for path in parts:
  var part=parts[path]
  if not is_instance_valid(part) or part.global_transform!=poses[path][0]:return false
  if path.begins_with("Driver"):
   if part.mesh!=poses[path][1]:return false
   continue
  var source=part.get_meta("factory_mesh",part.get_meta("laden",part.mesh))
  if source.has_meta("source_vertices")==high:return false
  if not paint.has(path):continue
  # Paint masks address the detailed vertex stream. Compare every
  # surviving vertex, including baked wear, in both directions.
  var ids=paint[path][0]
  var colors=paint[path][1]
  var actual=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  if high:
   for i in ids.size():
    if actual[ids[i]]!=colors[i]:return false
  elif actual!=colors:return false
 return true

func exercise(key,file,size,path):
 var art=Fleet.mount(host,key)
 host.cam.position=Vector3.ZERO
 if not art.is_in_group("stream_vehicle") or art.get_meta("stream_key")!=key:return false
 Paint.apply(art,key,SCHEME)
 if Freight.NATIVE.has(key):Freight.bed(art,key,true)
 var parts=art.get_meta("paint_parts").duplicate()
 parts.values()[0].get_parent().rotate_y(.2)
 var poses={}
 var paint={}
 for name in parts:
  var part=parts[name]
  poses[name]=[part.global_transform,part.mesh]
  if part.has_meta("factory_mesh"):
   var ids=part.get_meta("factory_mesh").get_meta("source_vertices")
   paint[name]=[ids,part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]]
 if Paint.channels(key) and (not paint or art.get_meta("stream_paint")!=SCHEME):return false
 if not stage(path,file,size):return false
 var t=Time.get_ticks_usec()
 if not stream.install(key,path):return false
 var install=(Time.get_ticks_usec()-t)/1000.
 if FileAccess.file_exists(path) or ResourceLoader.has_cached(path):return false
 var meshes=stream.detail[key].map(func(row):return weakref(row[3]))
 var up=tick()
 if stream.active.get(art)!=key or not check_parts(art,parts,poses,paint,key,true):return false
 host.cam.position=Vector3(0,0,100)
 var down=tick()
 if stream.active or not check_parts(art,parts,poses,paint,key,false):return false
 tick()
 if stream.detail or meshes.any(func(mesh):return mesh.get_ref()!=null):return false
 print("%s %d parts, %d painted, ms install %.2f detail %.2f compact %.2f"%[key,parts.size(),paint.size(),install,up,down])
 art.free()
 return true

func exercise_pending(folder,manifest,path):
 var jeep=Fleet.mount(host,"jeep")
 var bus=Fleet.mount(host,"bus")
 var taxi=Fleet.mount(host,"taxi")
 taxi.position.z=100.
 host.cam.position=Vector3.ZERO
 if not stage(path,folder.path_join(manifest.jeep[0]),int(manifest.jeep[1])):return false
 if not stream.install("jeep",path):return false
 tick()
 if not stream.active.has(jeep):return false
 stream.interested[bus]=Time.get_ticks_msec()-700
 tick()
 if stream.pending!="bus" or host.requests!=["bus"]:return false
 # Move to another street before the first download completes.
 host.cam.position=taxi.position
 tick()
 if stream.active or stream.detail:return false
 stream.interested[taxi]=Time.get_ticks_msec()-700
 for i in 4:tick(true)
 if stream.pending!="bus" or host.requests!=["bus"]:return false
 stream.staging_path=path
 if not stage(path,folder.path_join(manifest.bus[0]),int(manifest.bus[1])):return false
 host.result="bus"
 tick(true)
 if stream.pending or stream.detail or stream.retry_after or FileAccess.file_exists(path):return false
 # A fresh request should still work. Do not repaint during a slow frame.
 tick(true)
 if stream.pending!="taxi" or host.requests!=["bus","taxi"]:return false
 if not stage(path,folder.path_join(manifest.taxi[0]),int(manifest.taxi[1])):return false
 host.result="taxi"
 tick(true,85.)
 if stream.pending!="taxi" or stream.detail or not FileAccess.file_exists(path):return false
 if not host.result.is_empty() or stream.staged_at<0:return false
 tick(true)
 if stream.pending or not stream.detail.has("taxi") or FileAccess.file_exists(path):return false
 tick(true,65.)
 if stream.active:return false
 tick(true)
 if not stream.active.has(taxi) or host.requests!=["bus","taxi"]:return false
 # Holding a staged file during prolonged overload must be bounded.
 if not stage(path,folder.path_join(manifest.taxi[0]),int(manifest.taxi[1])):return false
 stream.pending="taxi"
 host.result="taxi"
 tick(true,85.)
 stream.staged_at-=2501
 tick(true,85.)
 if stream.pending or stream.staged_at!=-1 or FileAccess.file_exists(path):return false
 for art in [jeep,bus,taxi]:art.free()
 tick()
 return not stream.active and not stream.detail

func inspect_lorry(folder,manifest,path):
 var model=Fleet.mount(host,"lorry")
 model.position=Vector3(340.,40.,340.)
 host.cam.position=Vector3.ZERO
 stream.staging_path=path
 host.requests.clear()
 stream.interested[model]=Time.get_ticks_msec()-700
 for step in 3:
  stream.last_ms=0
  stream.last_frame=-1
  stream.next_tick=0
  stream.frame_ms=80.
  stream.tick(host,false,false,false,model)
  if step==0:
   if host.requests!=["lorry"] or stream.pending!="lorry":return false
   if not stage(path,folder.path_join(manifest.lorry[0]),int(manifest.lorry[1])):return false
   host.result="lorry"
 if not stream.active.has(model):return false
 model.free()
 tick()
 return not stream.active and not stream.detail

func run():
 root.add_child(host)
 host.add_child(host.cam)
 stream.bridge=host
 stream.tick(host,false,true)
 assert(not stream.started and not stream.pending)
 tick()
 var args=OS.get_cmdline_user_args()
 var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://vehicle_stream.json"))
 if args.size()!=1 or not manifest is Dictionary or manifest.size()!=13:
  push_error("Expected a split vehicle pack and a directory of vehicle chunks")
  quit(1)
  return
 var path=OS.get_user_data_dir().path_join("test-vehicle-%d.res"%OS.get_process_id())
 for key in manifest:
  var row=manifest[key]
  if not exercise(key,args[0].path_join(row[0]),int(row[1]),path):
   if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
   push_error("Vehicle stream round trip failed for "+key)
   quit(1)
   return
 print("Stream round trips passed: ",manifest.size())
 if not exercise_pending(args[0],manifest,path):
  if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
  push_error("Pending vehicle eviction, stale result or delayed promotion failed")
  quit(1)
  return
 print("PASS pending vehicle eviction, stale download disposal and deferred repaint")
 if not inspect_lorry(args[0],manifest,path):
  push_error("Garage never obtained its own detailed lorry")
  quit(1)
  return
 print("PASS garage preview streams detailed lorry independently of village camera")
 quit()
