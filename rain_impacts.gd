extends RefCounted
# Sparse near-field collisions. Each accepted hit has its own final
# falling segment and four ballistic drops, all in one instanced draw.
const LIMIT=42
const LIFE=.31
const RATE=[32.,74.,126.]
var rng=RandomNumberGenerator.new()
var count=0
var priming=false
var carry=0.
var batch:MultiMesh
var mat=ShaderMaterial.new()
var data:=PackedColorArray()
var positions:=PackedVector3Array()

func setup(g):
 if batch:return
 rng.seed=19811206
 var node=MultiMeshInstance3D.new()
 node.name="RainImpacts"
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.extra_cull_margin=2.
 mat.shader=preload("res://rain_impacts.gdshader")
 batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=geometry()
 batch.instance_count=LIMIT
 batch.visible_instance_count=0
 data.resize(LIMIT)
 positions.resize(LIMIT)
 node.multimesh=batch
 node.material_override=mat
 g.add_child(node)

func geometry():
 var mesh=ArrayMesh.new()
 var vertices=PackedVector3Array()
 var coords=PackedVector2Array()
 var indices=PackedInt32Array()
 for i in 5:
  for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
   vertices.append(Vector3(uv.x*.01,uv.y*.01,float(i)*.01))
   coords.append(uv)
  for j in [0,1,2,2,1,3]:indices.append(4*i+j)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_TEX_UV]=coords
 arrays[Mesh.ARRAY_INDEX]=indices
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return mesh

func prime(g):
 setup(g)
 if count>0:return
 priming=true
 batch.set_instance_transform(0,Transform3D(Basis.IDENTITY,g.cam.to_global(Vector3.FORWARD*2.)))
 batch.set_instance_custom_data(0,Color(0.,0.,0.,0.))
 batch.visible_instance_count=1

func tick(g,cover,dt:float,light:float):
 var rain:float=g.weather_amount
 if not batch:setup(g)
 priming=false
 mat.set_shader_parameter("light",light)
 for i in range(count-1,-1,-1):
  var c=data[i]
  c.r+=dt/LIFE
  if c.r>=1.:
   count-=1
   if i==count:continue
   c=data[count]
   positions[i]=positions[count]
   batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,positions[i]))
  data[i]=c
  batch.set_instance_custom_data(i,c)
 if rain>.01:
  var detail=int(g.water_mat.get_shader_parameter("water_detail"))
  carry+=RATE[detail]*rain*minf(dt,.08)
  var quota=floori(carry)
  carry-=quota
  var eye:Vector3=g.cam.global_position
  var dir:Vector3=-g.cam.global_basis.z
  dir.y=0.
  if dir.length_squared()<.01:dir=Vector3.FORWARD
  dir=dir.normalized()
  var side:=dir.cross(Vector3.UP)
  for i in quota:
   if count>=LIMIT:break
   var depth=rng.randf_range(1.3,10.)
   var p:Vector3=eye+dir*depth+side*depth*rng.randf_range(-.86,.86)
   p.y=g.surface_height(p.x,p.z)+.005
   if p.y<-.215 or cover.covered_below(p):continue
   if g.monsoon.paddy(g,p):p.y=maxf(p.y,g.farm_level+.005)
   # Stagger sub-frame arrivals to avoid visible pulsing at 30 Hz.
   var seed=Color(rng.randf()*minf(dt,.06)/LIFE,rng.randf(),rng.randf(),1.)
   data[count]=seed
   positions[count]=p
   batch.set_instance_custom_data(count,seed)
   batch.set_instance_transform(count,Transform3D(Basis.IDENTITY,p))
   count+=1
 else:carry=0.
 batch.visible_instance_count=count
