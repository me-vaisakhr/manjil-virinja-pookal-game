extends RefCounted
# Compact, streamed and repainted meshes share the same small set of
# finishes. Damage overlays own temporary copies, tracked weakly.
static var surfaces={}
static var live={}
static var state={"finish_day":1.,"finish_wet":0.,"finish_detail":2,"showroom":false}

static func track(m:ShaderMaterial):
 live[m.get_instance_id()]=weakref(m)
 for key in state:m.set_shader_parameter(key,state[key])
 return m

static func untrack(m):
 if m is ShaderMaterial:live.erase(m.get_instance_id())

static func sync(values):
 var changes={}
 for key in values:
  if state.get(key)!=values[key]:
   changes[key]=values[key]
   state[key]=values[key]
 if changes.is_empty():return
 for id in live.keys():
  var m=live[id].get_ref()
  if m:
   for key in changes:m.set_shader_parameter(key,changes[key])
  else:live.erase(id)

static func update(g,studio=false):
 var water=g.water_mat
 var day=1. if studio else g.atmosphere.daylight
 var wet=0. if studio else maxf(g.weather_amount,g.monsoon.film*.67)
 var sky=water.get_shader_parameter("sky_tint")
 var zenith=water.get_shader_parameter("zenith")
 var values={"showroom":studio,"finish_day":snappedf(day,.015625),"finish_wet":snappedf(wet,.015625),
  "finish_detail":int(water.get_shader_parameter("water_detail"))}
 if sky!=null and zenith!=null:
  values.finish_sky=sky
  values.finish_zenith=zenith
 sync(values)

const Coat=preload("res://vehicle_coat.gdshader")
const Glass=preload("res://vehicle_glass.gdshader")
const Rubber=preload("res://tyre_finish.gdshader")
const RADIUS={"bike":.357,"bullet":.33,"scooter":.216,"taxi":.338,"saloon":.311,"auto":.233,"pinkauto":.233,"bus":.481,"privatebus":.481,"lorry":.447,"goods":.447,"classic":.447,"jeep":.358,"matador":.342}
const COMMERCIAL=["bus","privatebus","lorry","classic","goods","matador"]
const WEAR={"bike":.24,"bullet":.29,"scooter":.26,"taxi":.22,"saloon":.18,"auto":.37,"pinkauto":.34,"bus":.53,"privatebus":.48,"lorry":.86,"goods":.77,"classic":.82,"jeep":.78,"matador":.51}
# body roughness, metallic fraction, layers (clear film, width, brush, flake), grain frequency
const PROFILES={
 "enamel":[.398,.038,Vector4(.91,.19,0.,.85),.92],
 "coach":[.545,.012,Vector4(.56,.319,0.,.25),.78],
 "satin":[.585,.012,Vector4(.38,.364,0.,.21),.92],
 "chrome":[.196,.89,Vector4(0.,0.,.32,0.),1.633],
 "alloy":[.279,.805,Vector4(0.,0.,.59,0.),1.633],
 "steel":[.543,.612,Vector4(0.,0.,.43,0.),1.633]
}
const COPY=["grain","grain_rough","rough","metal","layers","scale_m","road_grime","grime_frame"]

static func profile(key,label,kind):
 if kind not in ["paint","glass","alloy","tyre"] or not RADIUS.has(key):return ""
 if label.ends_with("Chest") or label=="Steering":return ""
 var wheel="Wheel" in label
 match kind:
  "paint":
   if key in COMMERCIAL:return "coach"
   return "satin" if key=="jeep" else "enamel"
  "alloy":
   if wheel and (key in COMMERCIAL or key in ["jeep","auto","pinkauto","scooter"]):return "steel"
   return "chrome" if key in ["taxi","saloon","bullet","scooter","bike"] else "alloy"
  "glass":return "glass"
  "tyre":return "rubber_"+key if wheel else ""
 return ""

static func material(name,key,source):
 if surfaces.has(name):return surfaces[name]
 var m=ShaderMaterial.new()
 if name=="glass":
  m.shader=Glass
 else:
  if name.begins_with("rubber_"):
   m.shader=Rubber
   m.set_shader_parameter("axle",true)
   m.set_shader_parameter("radius",RADIUS[key])
   m.set_shader_parameter("rubber_wear",WEAR[key])
  else:
   var p=PROFILES[name]
   m.shader=Coat
   m.set_shader_parameter("rough",p[0])
   m.set_shader_parameter("metal",p[1])
   m.set_shader_parameter("layers",p[2])
   m.set_shader_parameter("scale_m",p[3])
  m.set_shader_parameter("grain",source.albedo_texture)
  m.set_shader_parameter("grain_rough",source.roughness_texture)
 surfaces[name]=track(m)
 return m

static func damaged(target,source):
 if source is ShaderMaterial and source.shader==Coat:
  for key in COPY:
   var value=source.get_shader_parameter(key)
   if value!=null:target.set_shader_parameter(key,value)
  track(target)
 elif source is StandardMaterial3D:
  target.set_shader_parameter("rough",source.roughness)
  target.set_shader_parameter("metal",source.metallic)
  target.set_shader_parameter("grain",source.albedo_texture)
