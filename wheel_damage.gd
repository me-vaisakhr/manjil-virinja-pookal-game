extends RefCounted
# A puncture belongs to one wheel pivot, never to a shared fleet mesh.
# Drop is measured from the undamaged hub centre in metres.
const VehicleFinish=preload("res://vehicle_finish.gd")
const CASING=preload("res://wheel_damage.gdshader")
const DURATION=.58
const CORNERS=["Wheel0R","Wheel0L","Wheel1R","Wheel1L"]
const PROFILE={"taxi":.235,"saloon":.148,"bike":.075,"bullet":.17,"scooter":.22,
 "jeep":.205,"auto":.19,"pinkauto":.19,"bus":.23,"privatebus":.23}

static func valid_name(value,key):
 if not value is String or not key is String:return false
 match key.trim_suffix("_2"):
  "bike":return value in ["Wheel0","Wheel1"]
  "scooter","bullet":return value in ["FrontWheel","RearWheel"]
  "auto","pinkauto":return value in ["Wheel0","Wheel0R","Wheel0L"]
  "jeep","saloon","taxi","matador","bus","privatebus","lorry","classic","goods":return value in CORNERS
 return false

static func closest(art,local:Vector3):
 var key=art.get_meta("fleet_key","taxi")
 var parts=art.get_meta("paint_parts",{})
 var nearest=""
 var best=INF
 for path in parts:
  if not path.ends_with("/tyre"):continue
  var label=path.get_slice("/",0)
  # In a dual rear assembly only the outer tyre is exposed.
  if not valid_name(label,key) or not is_instance_valid(parts[path]):continue
  var hub=parts[path].get_parent()
  var centre=hub.position
  if hub.get_parent()!=art:
   centre=art.to_local(hub.global_position)
  var offset=Vector2(local.x-centre.x,local.z-centre.z)
  # A broadside to the centre of the passenger compartment, or a long
  # coach overhang, does not reach an axle.
  var reach=1.21 if key in ["bus","privatebus","lorry","classic","goods"] else 1.05
  if absf(offset.y)>reach or absf(offset.x)>.61:continue
  var dist=offset.length_squared()
  if dist<best:
   nearest=label
   best=dist
 return nearest

# A short contact can only catch the nearest hub. A hard, wide face may
# also crush the opposite corner, but a narrow post or offset collision
# cannot puncture a tyre outside the measured contact patch.
static func strike(art,key,point,normal,span,speed):
 var result=[]
 if not is_instance_valid(art) or speed<(6.5 if key=="bike" else 10.):return result
 var two=key in ["scooter","bullet","bike"]
 var fork=key in ["auto","pinkauto"] and point.z>.65
 var broad=span>.35 and speed>=13.
 if not broad:
  if not two and not fork and absf(point.x)<.32:return result
  var label=closest(art,point)
  if label!="":result.append(label)
  return result
 var tangent=Vector3(-normal.z,0.,normal.x)
 var reach=1.21 if key in ["bus","privatebus","lorry","classic","goods"] else 1.05
 for path in art.get_meta("paint_parts",{}):
  if not path.ends_with("/tyre"):continue
  var label=path.get_slice("/",0)
  if not valid_name(label,key):continue
  var node=art.get_meta("paint_parts")[path]
  if not is_instance_valid(node):continue
  var delta=art.to_local(node.get_parent().global_position)-point
  var depth=delta.dot(normal)
  if depth<-.1 or depth>(reach if absf(normal.z)>.65 else .54):continue
  if absf(delta.dot(tangent))>span+.065:continue
  result.append(label)
 return result

static func load_flats(record,key):
 var labels=[]
 # Original saves stored a single string in flat. Keep it as the first
 # wheel for old builds, but never trust a label from a different model.
 var names=record.get("flats")
 if not names is Array:names=[record.get("flat","")]
 for label in names:
  if valid_name(label,key) and not labels.has(label):labels.append(label)
  if labels.size()>=4:break
 return labels

static func description(record):
 var count=record.flats.size()
 return "Flat tyre" if count==1 else "%d flat tyres"%count

static func bind(item,labels,animated,prior=[]):
 if not labels is Array:labels=[labels]
 var wheels=[]
 for label in labels:
  var t=_wheel(item.art,label)
  if not t:continue
  wheels.append(t)
  if not animated or label in prior:
   t.age=DURATION
   _set_drop(t,t.amount)
 if wheels.is_empty():return
 item.tyres=wheels
 item.tyre=wheels[0]
 item.art.set_meta(&"flat_tyre",labels[0])
 item.art.set_meta(&"flat_count",wheels.size())
 animate(item,0.)

static func _wheel(art,label):
 var key=art.get_meta("fleet_key","taxi")
 if not valid_name(label,key):return
 var tyre=art.get_meta("paint_parts",{}).get(label+"/tyre")
 if not is_instance_valid(tyre) or not tyre.mesh:return
 var wheel=tyre.get_parent()
 var physical=wheel.get_parent() as VehicleWheel3D
 var radius=tyre.mesh.get_aabb().size.y*.5
 var amount=radius*PROFILE.get(key,.154)
 var material=ShaderMaterial.new()
 material.shader=CASING
 var finish=tyre.get_surface_override_material(0)
 if not finish:finish=tyre.mesh.surface_get_material(0)
 if finish is ShaderMaterial:
  for field in ["grain","grain_rough","rubber_wear","axle","road_grime","grime_frame"]:
   var value=finish.get_shader_parameter(field)
   if value!=null:material.set_shader_parameter(field,value)
 VehicleFinish.track(material)
 material.set_shader_parameter("radius",radius)
 var original=tyre.material_override
 tyre.material_override=material
 var t={"wheel":wheel,"tyre":tyre,"skin":material,"original":original,"physical":physical,
  "radius":physical.wheel_radius if physical else radius,"amount":amount,"age":0.,
  "grip":physical.wheel_friction_slip if physical else 0.}
 return t

static func _set_drop(t,drop):
 var wheel=t.wheel
 var old=wheel.get_meta(&"tyre_drop",0.)
 if is_instance_valid(t.physical):
  # This pivot spins with VehicleWheel3D. Alter its ray length instead of
  # translating in wheel coordinates, which would orbit the whole rim.
  t.physical.wheel_radius=t.radius-drop
 else:
  # NPC wheels only change orientation. Adjust their local centre by the
  # increment, leaving spring travel intact on vehicles with a suspension.
  wheel.position.y+=old-drop
 if drop>0.:wheel.set_meta(&"tyre_drop",drop)
 elif wheel.has_meta(&"tyre_drop"):wheel.remove_meta(&"tyre_drop")
 t.skin.set_shader_parameter("drop",drop)

static func animate(item,dt):
 if not item.has("tyres"):return
 for t in item.tyres:_advance(t,dt)

static func _advance(t,dt):
 if not is_instance_valid(t.wheel):return
 if t.age<DURATION:
  t.age=minf(DURATION,t.age+dt)
  _set_drop(t,t.amount*smoothstep(0.,DURATION,t.age))
 # The Jeep recomputes wet-road friction at every physics tick. Cap this
 # wheel only, without progressively multiplying down a parked wheel.
 if is_instance_valid(t.physical):
  t.physical.wheel_friction_slip=minf(t.physical.wheel_friction_slip,lerpf(t.grip,.51,t.age/DURATION))

static func release(item):
 if not item.has("tyres"):return
 for t in item.tyres:_restore(t)
 if is_instance_valid(item.art):
  item.art.remove_meta(&"flat_tyre")
  item.art.remove_meta(&"flat_count")
 item.erase("tyres")
 item.erase("tyre")

static func _restore(t):
 VehicleFinish.untrack(t.skin)
 if is_instance_valid(t.wheel):_set_drop(t,0.)
 if is_instance_valid(t.physical):t.physical.wheel_friction_slip=t.grip
 if is_instance_valid(t.tyre) and t.tyre.material_override==t.skin:
  t.tyre.material_override=t.original
