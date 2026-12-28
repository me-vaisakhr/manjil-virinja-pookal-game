extends RefCounted
# Batch flat-shaded geometry by model. All coordinates here are in metres.
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
# Optional vegetation channels. Both are empty on ordinary meshes.
# UV holds the branch family, longitudinal flex and free edge weight.
# UV2 holds the local branch axis so instanced plants rotate with the lot.
var bend=PackedVector2Array()
var axis=PackedVector2Array()
var anatomical=false
static var compact_vertices=OS.get_cmdline_user_args().has("--iphone-start")
var material:StandardMaterial3D
func _init():
 material=StandardMaterial3D.new()
 material.vertex_color_use_as_albedo=true
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.roughness=0.86

func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,draw_abc:bool=true,draw_acd:bool=true):
 var k=vertices.size()
 var n=(b-a).cross(c-a).normalized()
 if n.length_squared()<0.1: n=(c-a).cross(d-a).normalized()
 vertices.append(a)
 vertices.append(b)
 vertices.append(c)
 vertices.append(d)
 for i in 4:
  normals.append(n)
  colors.append(col)
 if draw_abc:
  indices.append(k)
  indices.append(k+2)
  indices.append(k+1)
 if draw_acd:
  indices.append(k)
  indices.append(k+3)
  indices.append(k+2)

func box(p:Vector3,size:Vector3,col:Color,basis=Basis.IDENTITY):
 var u=basis.x*size.x*0.5
 var v=basis.y*size.y*0.5
 var w=basis.z*size.z*0.5
 face(p-u-v+w,p+u-v+w,p+u+v+w,p-u+v+w,col)
 face(p+u-v-w,p-u-v-w,p-u+v-w,p+u+v-w,col)
 face(p-u+v+w,p+u+v+w,p+u+v-w,p-u+v-w,col)
 face(p-u-v-w,p+u-v-w,p+u-v+w,p-u-v+w,col)
 face(p+u-v+w,p+u-v-w,p+u+v-w,p+u+v+w,col)
 face(p-u-v-w,p-u-v+w,p-u+v+w,p-u+v-w,col)

func rod(a:Vector3,b:Vector3,r:float,col:Color,top=-1.0,sides=8):
 if top<0: top=r
 var dir=(b-a).normalized()
 var x=dir.cross(Vector3.FORWARD if abs(dir.z)<0.95 else Vector3.UP).normalized()
 var z=dir.cross(x)
 var v=x
 for i in range(1,sides+1):
  var theta=i*TAU/sides
  var w=x*cos(theta)+z*sin(theta)
  var start=normals.size()
  face(a+v*r,a+w*r,b+w*top,b+v*top,col)
  if anatomical:
   var taper=(r-top)/maxf(.001,a.distance_to(b))
   normals[start]=(v+dir*taper).normalized()
   normals[start+1]=(w+dir*taper).normalized()
   normals[start+2]=normals[start+1]
   normals[start+3]=normals[start]
  face(b,b+v*top,b+w*top,b,col)
  face(a,a+w*r,a+v*r,a,col)
  v=w

func egg(p:Vector3,s:Vector3,col:Color,count=9,loops=5):
 for j in loops:
  var a=(float(j)/loops-0.5)*PI
  var b=(float(j+1)/loops-0.5)*PI
  var u=Vector3.RIGHT
  for i in range(1,count+1):
   var w=Vector3(cos(TAU*i/count),0,sin(TAU*i/count))
   var l=p+Vector3.UP*s.y*sin(a)
   var h=p+Vector3.UP*s.y*sin(b)
   var start=normals.size()
   # Keep all four corners for the normal and colour passes. At each
   # pole the two corners on that latitude collapse to a single point.
   face(l+u*s*cos(a),h+u*s*cos(b),h+w*s*cos(b),l+w*s*cos(a),col,j+1<loops,j>0)
   if anatomical:
    for axis in 4:
     normals[start+axis]=((vertices[start+axis]-p)/(s*s)).normalized()
   u=w

func ring(center:Vector3,x:Vector3,y:Vector3,r,width,col,steps=24):
 var a=center+x*r
 for i in range(1,steps+1):
  var b=center+(x*cos(TAU*i/steps)+y*sin(TAU*i/steps))*r
  rod(a,b,width,col,-1,5)
  a=b

func flush(parent:Node3D,at=Vector3.ZERO,ang=0.0):
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=vertices
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_INDEX]=indices
 if not bend.is_empty():
  bend.resize(vertices.size())
  axis.resize(vertices.size())
  data[Mesh.ARRAY_TEX_UV]=bend
  data[Mesh.ARRAY_TEX_UV2]=axis
  bend=PackedVector2Array()
  axis=PackedVector2Array()
 var mesh=ArrayMesh.new()
 # Quantize plain surfaces only. UV channels carry exact building
 # tags and plant motion data, so keep those layouts at full precision.
 var compact=compact_vertices and not anatomical and data[Mesh.ARRAY_TEX_UV]==null
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if compact else 0)
 mesh.surface_set_material(0,material)
 var obj=MeshInstance3D.new()
 obj.mesh=mesh
 parent.add_child(obj)
 obj.position=at
 obj.rotation.y=ang
 vertices=PackedVector3Array()
 colors=PackedColorArray()
 normals=PackedVector3Array()
 indices=PackedInt32Array()
 return obj

