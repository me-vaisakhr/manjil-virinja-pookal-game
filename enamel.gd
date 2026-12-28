extends RefCounted
# Paint masks follow the original coachwork faces, including pivots. Two
# overlapping meshes can have different finishes and still share all of their
# factory resources. Never modify Fleet.cache or the shared grain materials.
const ORDER=["body","roof","rims","seat","trim"]
enum Finish { FACTORY, SHELL, FULL }
static var _index:Dictionary={}
static var _response:PackedByteArray

static func _ensure():
 if not _index.is_empty():return
 var f=FileAccess.open("res://fleet/enamel.kv",FileAccess.READ)
 var n=f.get_32()
 _index=JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
 _response=f.get_buffer(f.get_length()-f.get_position())
 f.close()
 for key in _index:
  var d=_index[key].defaults
  for zone in d:d[zone]=Color(d[zone])

static func channels(key)->Array:
 _ensure()
 var result=[]
 if _index.has(key):
  for zone in ORDER:
   if _index[key].defaults.has(zone):result.append(zone)
 return result

static func defaults(key)->Dictionary:
 _ensure()
 if not _index.has(key):return {}
 return _index[key].defaults.duplicate()

static func _paint(source:ArrayMesh,runs:Array,delta:Dictionary,wear:float)->ArrayMesh:
 var a=source.surface_get_arrays(0)
 var cs:PackedColorArray=a[Mesh.ARRAY_COLOR]
 var ids:PackedInt32Array=source.get_meta("source_vertices",PackedInt32Array())
 var dust:=Color(.605,.481,.346)
 for run in runs:
  var name=run[0]
  if wear==0. and not delta.has(name):continue
  var shift:Color=delta.get(name,Color(0,0,0,0))
  var i:int=run[3]
  var first=int(run[1])
  var end=int(run[2])
  if not ids.is_empty():
   first=ids.bsearch(first)
   end=ids.bsearch(end)
  for j in range(first,end):
   if not ids.is_empty():i=int(run[3])+2*(ids[j]-int(run[1]))
   # The baked optical response carries light occlusion, contrasts between
   # adjacent seams, paint darkening around wheels and the original wood grain.
   var c:Color=cs[j]+shift*(float(_response[i])/173.)
   if wear>0.:
    var exposure:float=wear*float(_response[i+1])/255.
    c=c.lerp(dust,exposure*.53)
   cs[j]=c.clamp()
   i+=2
 var result=ArrayMesh.new()
 a[Mesh.ARRAY_COLOR]=cs
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 result.surface_set_material(0,source.surface_get_material(0))
 for key in ["source_triangles","tie_range"]:
  if source.has_meta(key):result.set_meta(key,source.get_meta(key))
 return result

static func apply(art,key,scheme,changing_detail=false):
 _ensure()
 if not is_instance_valid(art) or not _index.has(key):return
 if art.get_meta(&"fleet_key","")!=key:return
 # Remember the original palette even while this car only has shared
 # geometry. The garage can also replace or reset a parked car's colours.
 if not changing_detail and (art.is_in_group("stream_vehicle") or art.has_meta(&"paint_tier")):
  art.set_meta(&"stream_paint",scheme.duplicate())
 var tier=art.get_meta(&"paint_tier",Finish.FULL)
 if tier==Finish.FACTORY:return
 _apply_meshes(art,key,scheme,not changing_detail and art.has_meta(&"distant_skin"),tier==Finish.FULL)

# Only traffic with an existing distance shell participates. The shell is
# kept through the near/far handoff so its colour never needs to be rebuilt
# on a small camera movement. Empty palettes restore shared factory meshes.
static func set_tier(art,key,tier):
 var previous=art.get_meta(&"paint_tier")
 if previous==tier:return
 art.set_meta(&"paint_tier",tier)
 var scheme=art.get_meta(&"stream_paint",{})
 if scheme.is_empty():return
 var shell=previous==Finish.FACTORY or tier==Finish.FACTORY
 var body=previous==Finish.FULL or tier==Finish.FULL
 _apply_meshes(art,key,scheme if tier>previous else {},shell,body)

static func _apply_meshes(art,key,scheme,shell,body):
 var bare=art.get_meta(&"bare_bed",false)
 if bare:preload("res://freight.gd").bed(art,key,false)
 var parts:Dictionary=art.get_meta(&"paint_parts",{})
 var entry:Dictionary=_index[key]
 var wear=clampf(scheme.get("wear",0.),0.,1.)
 var delta={}
 for zone in entry.defaults:
  if scheme.get(zone) is Color:
   var col:Color=scheme[zone]
   col.a=1.
   if not col.is_equal_approx(entry.defaults[zone]):
    delta[zone]=col-entry.defaults[zone]
 # The next preview always starts with the unmodified source mesh. The
 # cached active colours skip costly rebuilds of completely untouched layers.
 if shell:_distant(art,key,delta)
 if body:_panels(entry,parts,wear,delta,key)
 if bare:preload("res://freight.gd").bed(art,key,true)

static func _panels(entry,parts,wear,delta,key):
 for path in entry.layers:
  if not parts.has(path):continue
  var obj:MeshInstance3D=parts[path]
  if not is_instance_valid(obj):continue
  var layer=entry.layers[path]
  var needed={}
  if wear>0.:needed.wear=wear
  for run in layer[1]:
   if delta.has(run[0]):needed[run[0]]=delta[run[0]]
  if needed==obj.get_meta(&"enamel_delta",{}):continue
  if needed.is_empty():
   obj.mesh=obj.get_meta(&"factory_mesh")
   obj.remove_meta(&"factory_mesh")
   obj.remove_meta(&"enamel_delta")
   continue
  var original:ArrayMesh=obj.get_meta(&"factory_mesh",obj.mesh)
  if not original.has_meta("source_vertices") and original.surface_get_array_len(0)!=int(layer[0]):
   push_warning("Paint mask mismatch for "+key+" "+path)
   continue
  obj.set_meta(&"factory_mesh",original)
  obj.set_meta(&"enamel_delta",needed)
  obj.mesh=_paint(original,layer[1],needed,wear)


# Use the corresponding original vertex response to carry the five paint
# channels past the distance switch. This only runs on livery changes.
static func _distant(art,key,delta):
 var proxy=art.get_node_or_null("DistanceShell")
 if proxy==null:return
 var original=preload("res://fleet.gd").read_model("far_"+key)[0][3]
 if delta.is_empty():
  proxy.mesh=original
  return
 var arr=original.surface_get_arrays(0)
 var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
 var mask:PackedByteArray=art.get_meta(&"distant_skin")
 for i in range(0,mask.size(),6):
  var channel=ORDER[mask[i+4]]
  if not delta.has(channel):continue
  var j=mask.decode_u32(i)
  colors[j]=(colors[j]+delta[channel]*(mask[i+5]/173.)).clamp()
 arr[Mesh.ARRAY_COLOR]=colors
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 mesh.surface_set_material(0,original.surface_get_material(0))
 proxy.mesh=mesh
