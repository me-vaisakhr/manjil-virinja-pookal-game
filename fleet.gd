extends RefCounted
# KV files are exported next to the Blender-compatible GLB files by coachwork.py.
# Cache mesh resources, never scene nodes. Each instance retains independent pivots.
const MODELS=["bus","jeep","bike","canoe","paddle","auto","pinkauto","scooter","bullet","classic","saloon","taxi","lorry","goods","matador","privatebus"]
static var cache={}
static var masks={}
static var finishes={}
static func tile(data,format):
 var img=Image.create_from_data(256,256,false,format,data)
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)

static func finish(kind):
 if finishes.has(kind):return finishes[kind]
 var m=StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.vertex_color_is_srgb=true
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.roughness={"alloy":.418,"paint":.589,"coach":.712,"matte":.935,"wood":.91,"glass":.138,"lens":.172,"fabric":.966,"vinyl":.824,"tyre":.978,"skin":.74}.get(kind,.662)
 m.metallic_specular={"lens":.72,"paint":.414,"coach":.378,"tyre":.29,"fabric":.28,"vinyl":.36}.get(kind,.465)
 if kind in ["paint","coach","matte","wood","alloy","tyre","fabric","vinyl"]:
  var pixels=FileAccess.get_file_as_bytes("res://fleet/"+kind+"_grain.kv")
  if pixels.size()==458752:
   m.uv1_triplanar=true
   m.uv1_triplanar_sharpness=3.4
   m.uv1_scale={"wood":Vector3(1.33,3.47,.74),"paint":Vector3.ONE*.92,"coach":Vector3.ONE*.78,"alloy":Vector3.ONE*1.633,"matte":Vector3.ONE*4.6,"fabric":Vector3.ONE*3.9,"vinyl":Vector3.ONE*5.4,"tyre":Vector3.ONE*2.5}[kind]
   m.albedo_texture=tile(pixels.slice(0,196608),Image.FORMAT_RGB8)
   # Thin panels and mirrored parts lack a consistent tangent basis.
   # Keep the grain and roughness maps, omit tangent normals on WebGL.
   m.normal_enabled=not OS.has_feature("web")
   m.normal_scale={"fabric":.451,"wood":.42,"alloy":.28,"tyre":.533,"paint":.389,"coach":.43}.get(kind,.478)
   if m.normal_enabled:m.normal_texture=tile(pixels.slice(196608,393216),Image.FORMAT_RGB8)
   m.roughness_texture=tile(pixels.slice(393216),Image.FORMAT_L8)
   m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
   m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 m.metallic=.867 if kind=="alloy" else .0
 if kind=="glass":
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  m.albedo_color=Color(.806,.89,.872,.246)
  m.metallic_specular=.634
 finishes[kind]=m
 return m


# Choose finishes by application. Painted bus panels, polished hubcaps and
# exposed utility rims should not all pick up the same broad white highlights.
const VehicleFinish=preload("res://vehicle_finish.gd")
static func finish_for(key,label,kind):
 var profile=VehicleFinish.profile(key,label,kind)
 if profile=="":return finish(kind)
 return VehicleFinish.material(profile,key,finish("coach" if profile=="coach" else kind))

static func has_model(key):
 var base="res://fleet/"+key
 return FileAccess.file_exists(base+".kv") or ResourceLoader.exists(base+".res")

static func read_mask(key,mesh):
 if masks.has(key):return masks[key]
 var f=FileAccess.open("res://fleet/"+key+".kv",FileAccess.READ)
 f.seek(39+mesh.surface_get_array_len(0)*40+mesh.surface_get_array_index_len(0)*4)
 var length=f.get_32()
 assert(length<1000000)
 return f.get_buffer(length*6)

static func read_model(key):
 if cache.has(key):return cache[key]
 var path="res://fleet/"+key
 if ResourceLoader.exists(path+".res"):
  var pack=ResourceLoader.load(path+".res")
  if not pack:return []
  var parts=pack.get_meta("parts")
  for row in parts:
   row[3].surface_set_material(0,finish_for(key,row[0],row[1]))
  if pack.has_meta("mask"):masks[key]=pack.get_meta("mask")
  cache[key]=parts
  return parts
 var f=FileAccess.open(path+".kv",FileAccess.READ)
 if not f:return []
 var surfaces=[]
 for k in f.get_32():
  var label=f.get_buffer(f.get_32()).get_string_from_utf8()
  var kind=f.get_buffer(f.get_32()).get_string_from_utf8()
  var pivot=Vector3(f.get_float(),f.get_float(),f.get_float())
  var count=f.get_32()
  var indices=f.get_32()
  var v=f.get_buffer(count*40).to_float32_array()
  var points=PackedVector3Array()
  var ns=PackedVector3Array()
  var cs=PackedColorArray()
  points.resize(count)
  ns.resize(count)
  cs.resize(count)
  for i in count:
   var j=i*10
   points[i]=Vector3(v[j],v[j+1],v[j+2])
   ns[i]=Vector3(v[j+3],v[j+4],v[j+5])
   cs[i]=Color(v[j+6],v[j+7],v[j+8],1.)
  if kind=="lens" and label=="Body":preload("res://indicator_fit.gd").clear_glass(key,points,cs)
  preload("res://windscreen.gd").hide_baked(key,label,kind,points)
  var arr=[]
  arr.resize(Mesh.ARRAY_MAX)
  arr[Mesh.ARRAY_VERTEX]=points
  arr[Mesh.ARRAY_NORMAL]=ns
  arr[Mesh.ARRAY_COLOR]=cs
  arr[Mesh.ARRAY_INDEX]=f.get_buffer(indices*4).to_int32_array()
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  mesh.surface_set_material(0,finish_for(key,label,kind))
  surfaces.append([label,kind,pivot,mesh])
 f.close()
 cache[key]=surfaces
 return surfaces

static func mount(parent,key):
 var art=Node3D.new()
 art.name=key.capitalize()
 art.set_meta(&"fleet_key",key)
 # The jeep wheels move under the suspension hubs and the roadster pedals
 # move under the cranks after mounting. Keep actual component handles.
 var parts={}
 var hubs=[]
 var extent=Vector3.ZERO
 var front=-INF
 var rear=INF
 parent.add_child(art)
 for item in read_model(key):
  var group=art.get_node_or_null(item[0])
  if not group:
   group=Node3D.new()
   group.name=item[0]
   group.position=item[2]
   art.add_child(group)
  var obj=MeshInstance3D.new()
  obj.name=item[1]
  obj.mesh=item[3]
  if item[1]=="glass":obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  group.add_child(obj)
  parts[item[0]+"/"+item[1]]=obj
  # Store the live pivots before suspension and steering reparent them.
  # Exclude spare tyres and rubber trim on other pieces of the body.
  if item[1]=="tyre" and "Wheel" in item[0]:
   var size=obj.mesh.get_aabb().size
   var radius=size.y*.5
   hubs.append([group,radius,size.x])
   extent.x=maxf(extent.x,absf(group.position.x)+size.x*.5)
   extent.y+=group.position.y-radius
   extent.z=maxf(extent.z,radius)
   front=maxf(front,group.position.z)
   rear=minf(rear,group.position.z)
 if hubs.size()>=2:
  art.add_to_group(&"road_contacts")
  art.set_meta(&"contact_hubs",hubs)
  var width=maxf(.5,extent.x*2.84)
  var length=(front-rear)*1.25+extent.z*3.3
  art.set_meta(&"contact_hull",Vector4(width,length,(front+rear)*.5,extent.y/hubs.size()))
 if FileAccess.file_exists("res://vehicle_stream.json") and key not in ["paddle","scooter","bullet"]:
  art.add_to_group("stream_vehicle")
  art.set_meta("stream_key",key)
 art.set_meta(&"paint_parts",parts)
 preload("res://windscreen.gd").install(art,key)
 preload("res://indicator_fit.gd").mount(art,key)
 return art
