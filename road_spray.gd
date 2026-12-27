extends RefCounted

# One draw for all nearby wheels and wet footsteps. Each parcel stays in
# world space after release, even when its wheel turns, brakes or reverses.
const LIMITS=[12,24,48]
const SHADER=preload("res://road_spray.gdshader")
var sheet:=ShaderMaterial.new()
var batch:MultiMesh
var meshes=[null,null,null]
var count:=0
var detail:=-1
var sequence:=0
var primed:=false
var events:=PackedVector4Array() # lateral speed, vertical speed, seed, age
var anchors:Array[Transform3D]=[]

# The first three rows describe a curved film from root to ragged lip.
# The rest are individual view-facing droplets. UV2 and COLOR store seeds
# so the vertex shader needs no per-vertex noise texture lookups.
func _geometry(bands:int,drops:int)->ArrayMesh:
 var rng:=RandomNumberGenerator.new()
 rng.seed=4317
 var v:=PackedVector3Array()
 var uv:=PackedVector2Array()
 var seeds:=PackedVector2Array()
 var tint:=PackedColorArray()
 var indices:=PackedInt32Array()
 for i in bands+1:
  var u:=float(i)/bands
  var shape:=Vector2(rng.randf(),rng.randf())
  for row in 3:
   v.append(Vector3(u-.5,0.,.5*row))
   uv.append(Vector2(u,.5*row))
   seeds.append(shape)
   if i<bands and row<2:
    for k in [0,1,3,1,4,3]:indices.append(3*i+row+k)
 tint.resize(v.size())
 for i in drops:
  var base:=v.size()
  var seed0:=Vector2(rng.randf(),rng.randf())
  var seed1:=Color(rng.randf(),rng.randf(),rng.randf())
  for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
   v.append(Vector3.UP)
   uv.append(corner)
   seeds.append(seed0)
   tint.append(seed1)
  for k in [0,1,2,2,1,3]:indices.append(base+k)
 var arrays:=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_TEX_UV2]=seeds
 arrays[Mesh.ARRAY_COLOR]=tint
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return mesh

func _setup(g):
 batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.instance_count=LIMITS.back()
 batch.visible_instance_count=0
 events.resize(batch.instance_count)
 anchors.resize(batch.instance_count)
 sheet.shader=SHADER
 sheet.render_priority=2
 sheet.set_shader_parameter("grain",g.water_mat.get_shader_parameter("currents"))
 var node:=MultiMeshInstance3D.new()
 node.name="RoadSpray"
 node.multimesh=batch
 node.material_override=sheet
 node.extra_cull_margin=7.
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(node)
 _quality(g)

func _quality(g):
 var level=g.water_mat.get_shader_parameter("water_detail")
 var tier:=clampi(int(level),0,2) if level!=null else 0
 if detail==tier:return
 detail=tier
 if not meshes[tier]:
  meshes[tier]=_geometry([12,20,32][tier],[18,36,64][tier])
 batch.mesh=meshes[tier]
 while count>LIMITS[tier]:_remove(_weakest())
 batch.visible_instance_count=count

func prime(g):
 if not batch:_setup(g)
 if count:return
 # Age zero is fully transparent in both halves of the mesh.
 batch.set_instance_transform(0,Transform3D(Basis.IDENTITY,g.cam.to_global(Vector3.FORWARD*2.)))
 batch.set_instance_custom_data(0,Color(.23,.21,.3,0.))
 batch.visible_instance_count=1
 primed=true

func _post(i:int):
 var e:=events[i]
 batch.set_instance_custom_data(i,Color(e.x/6.,e.y/6.,e.z,e.w/1.4))

func _remaining(i:int)->float:
 var e:=events[i]
 return e.y-4.25*e.w

func _weakest()->int:
 var slot:=0
 for i in range(1,count):
  if _remaining(i)<_remaining(slot):slot=i
 return slot

func _remove(i:int):
 count-=1
 if i==count:return
 events[i]=events[count]
 anchors[i]=anchors[count]
 batch.set_instance_transform(i,anchors[i])
 _post(i)

func burst(g,at:Vector3,out:Vector3,along:Vector3,speed:float,amount:float,foot:bool):
 if amount<.05 or speed<.18 or at.distance_squared_to(g.cam.global_position)>38.*38.:return
 if not batch:_setup(g)
 else:_quality(g)
 var water:=sqrt(minf(amount,1.))
 var lift:=minf(5.75,.93+.48*speed)*water
 var spread:=minf(5.3,1.16+.46*speed)*water
 if foot:
  lift=minf(lift,1.52)
  spread=minf(spread,1.19)
 var slot:=count
 if count>=LIMITS[detail]:
  slot=_weakest()
  if _remaining(slot)>lift:return
 else:count+=1
 sequence+=1
 events[slot]=Vector4(spread,lift,fmod(sequence*.618034,1.),0.)
 # Allow a non-right-handed frame for left wheels. The shader uses the
 # side and travel vectors independently, including when a tyre slides.
 var side:=Vector3(out.x,0.,out.z).normalized()
 var forward:=Vector3(along.x,0.,along.z).normalized()
 if absf(side.dot(forward))>.98:forward=side.cross(Vector3.UP)
 anchors[slot]=Transform3D(Basis(side,Vector3.UP,forward),at+Vector3.UP*.024)
 batch.set_instance_transform(slot,anchors[slot])
 _post(slot)
 batch.visible_instance_count=count

func tick(g,dt:float):
 if not count and not primed:return
 primed=false
 _quality(g)
 sheet.set_shader_parameter("light",(.16+.84*smoothstep(-.15,.34,g.atmosphere.sun_axis.y))*(1.-.13*g.weather_amount))
 for i in range(count-1,-1,-1):
  var e:=events[i]
  e.w+=dt
  if e.w>e.y*.234 or anchors[i].origin.distance_squared_to(g.cam.global_position)>42.*42.:
   _remove(i)
  else:
   events[i]=e
   _post(i)
 batch.visible_instance_count=count
