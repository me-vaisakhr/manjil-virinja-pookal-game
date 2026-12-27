extends RefCounted

# Water thrown into the air, centred at the point of contact.
# One pooled draw covers all splashes. Only active sources need a CPU update.
const LIMIT=10
var batch:MultiMesh
var sheet=ShaderMaterial.new()
var impulses=PackedVector4Array()
var starts=PackedFloat64Array()
var count=0
var sequence=0
var detail=-1
var budget=0
var meshes=[null,null,null]

func setup(g):
 if batch:return
 var node=MultiMeshInstance3D.new()
 node.name="RiverSpray"
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.extra_cull_margin=5.
 sheet.shader=preload("res://river_spray.gdshader")
 sheet.render_priority=2
 sheet.set_shader_parameter("grain",g.water_mat.get_shader_parameter("currents"))
 batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 _quality(g)
 batch.instance_count=LIMIT
 batch.visible_instance_count=0
 node.multimesh=batch
 node.material_override=sheet
 impulses.resize(LIMIT)
 starts.resize(LIMIT)
 g.add_child(node)

func prime(g):
 setup(g)
 if count>0:return
 # At age zero both the film and the droplets are fully transparent.
 batch.set_instance_transform(0,Transform3D(Basis.IDENTITY,g.cam.to_global(Vector3.FORWARD*2.)))
 batch.set_instance_custom_data(0,Color(.5,.5,.25,0.))
 batch.visible_instance_count=1

func _quality(g):
 var level=int(g.water_mat.get_shader_parameter("water_detail"))
 if level==detail:return
 detail=level
 budget=[3,6,LIMIT][detail]
 if not meshes[detail]:meshes[detail]=_geometry([32,56,88][detail],[38,76,156][detail])
 batch.mesh=meshes[detail]
 while count>budget:_remove(g,_weakest(g))

# Geometry is static. XZ encodes launch direction, Y separates the rising
# film from the drops. Random values are fixed for reproducible trajectories.
func _geometry(bands:int,drops:int):
 var mesh=ArrayMesh.new()
 var rng=RandomNumberGenerator.new()
 rng.seed=721931
 var vertices=PackedVector3Array()
 var uv=PackedVector2Array()
 var seeds=PackedVector2Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 for i in bands+1:
  var u=float(i)/bands
  var theta=TAU*u
  var tooth=.49+.18*sin(9.*theta)+.15*cos(17.*theta)+.11*sin(31.*theta)+.07*cos(42.*theta)
  var flare=.49+.18*cos(4.*theta)+.21*sin(7.*theta)+.11*cos(19.*theta)
  var dir=Vector3(cos(theta),0.,sin(theta))
  for row in 3:
   vertices.append(dir)
   uv.append(Vector2(u,.5*row))
   seeds.append(Vector2(tooth,flare))
   if row<2 and i<bands:
    for j in [0,1,3,1,4,3]:indices.append(i*3+row+j)
 colors.resize(vertices.size())
 for i in drops:
  var theta=i*2.39996
  var base=vertices.size()
  var seed0=Vector2(rng.randf(),rng.randf())
  var hue=Color(rng.randf(),rng.randf(),rng.randf())
  for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
   vertices.append(Vector3(cos(theta),1.,sin(theta)))
   uv.append(corner)
   seeds.append(seed0)
   colors.append(hue)
  for j in [0,1,2,2,1,3]:indices.append(base+j)
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=vertices
 data[Mesh.ARRAY_TEX_UV]=uv
 data[Mesh.ARRAY_TEX_UV2]=seeds
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_INDEX]=indices
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 return mesh

func burst(g,point:Vector3,velocity:Vector3,strength:float):
 if strength<.04 or g.cam.position.distance_squared_to(point)>38.*38.:return
 if not batch:setup(g)
 else:_quality(g)
 strength=minf(1.,strength)
 var slot=count
 if count>=budget:
  # Reserve a major entry splash even if nearby strokes fill the pool.
  slot=_weakest(g)
  if _remaining(g,slot)>strength:return
 else:count+=1
 point.y=g.wave_height(point,g.water_clock)
 var drift=Vector2(velocity.x,velocity.z).limit_length(8.)/16.
 starts[slot]=g.water_clock
 impulses[slot]=Vector4(drift.x+.5,drift.y+.5,strength,.43+.65*strength)
 sequence+=1
 batch.set_instance_transform(slot,Transform3D(Basis(Vector3.UP,sequence*2.39996),point))
 _advance(slot,0.)
 batch.visible_instance_count=count

func _remaining(g,i):
 return impulses[i].z*(1.-(g.water_clock-starts[i])/impulses[i].w)

func _weakest(g):
 var slot=0
 for i in range(1,count):
  if _remaining(g,i)<_remaining(g,slot):slot=i
 return slot

func _remove(g,i):
 count-=1
 if i!=count:
  starts[i]=starts[count]
  impulses[i]=impulses[count]
  batch.set_instance_transform(i,batch.get_instance_transform(count))
  _advance(i,g.water_clock-starts[i])
 batch.visible_instance_count=count

func _advance(i,age):
 # Event-local time avoids precision loss in half-float instance attributes
 # when the simulation has been running for a long time.
 var k=impulses[i]
 batch.set_instance_custom_data(i,Color(k.x,k.y,k.z,age/1.1))

func update(g):
 if not count:return
 _quality(g)
 sheet.set_shader_parameter("light",(.17+.83*smoothstep(-.12,.33,g.atmosphere.sun_axis.y))*(1.-.19*g.weather_amount))
 for i in range(count-1,-1,-1):
  var age=g.water_clock-starts[i]
  if age>=impulses[i].w or age<0.:_remove(g,i)
  else:_advance(i,age)

func reset():
 sequence=0
 count=0
 if batch:batch.visible_instance_count=0
