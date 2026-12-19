extends RefCounted
# Shared terrain lattice. Dense inside Kadavu and under the ramps, much
# sparser through the hills. Only nearby rendering chunks enter the frustum.
var rows=PackedFloat32Array()
var widths=PackedFloat32Array()
var rims=[PackedFloat32Array(),PackedFloat32Array()]
var layers=[[],[]]
var middle=PackedFloat32Array()
const BLOCK=58

# The toe of the bank and the bed are shared by character, tyre and canoe
# queries, the visible triangles and the physics mesh. Heights are relative
# to the terrain datum, with still water at -22.5 cm.
const SEA=-.225
const SAND=[0.,1.7,3.6,5.4]
const BED=[0.,-.315,-.78,-1.47,-2.22]

func section(k:int,j:int,i:int)->Vector3:
 var x=middle[j] if i==4 else rims[k][j]+SAND[i]*(1. if k==0 else -1.)
 return Vector3(x,layers[k][j][0] if i==0 else BED[i],rows[j])

func _bed(k:int,j:int,v:float,distance:float)->float:
 # Each panel is split on the outer-south to inner-north diagonal.
 var i=0 if distance<1.7 else (1 if distance<3.6 else (2 if distance<5.4 else 3))
 var y=layers[k][j][0] if i==0 else BED[i]
 var next=layers[k][j+1][0] if i==0 else BED[i]
 var w0=SAND[i+1]-SAND[i] if i<3 else absf(middle[j]-rims[k][j])-SAND[i]
 var w1=SAND[i+1]-SAND[i] if i<3 else absf(middle[j+1]-rims[k][j+1])-SAND[i]
 var dx=distance-SAND[i]
 if dx<=w1*v:
  var u=dx/w1
  return y*(1.-v)+next*(v-u)+BED[i+1]*u
 return lerpf(y,BED[i+1],v+(dx-w1*v)/w0)


func at(x:float,z:float,channel_only=false)->float:
 var j=clampi(rows.bsearch(z)-1,0,rows.size()-2)
 var v=(z-rows[j])/(rows[j+1]-rows[j])
 var left=x<lerpf(middle[j],middle[j+1],v)
 var layer=0 if left else 1
 var side:PackedFloat32Array=rims[layer]
 var dx=(x-lerpf(side[j],side[j+1],v))*(-1. if left else 1.)
 if dx<0.:return _bed(layer,j,v,-dx)
 if channel_only:return 0.
 var i=clampi(widths.bsearch(dx)-1,0,widths.size()-2)
 var u=(dx-widths[i])/(widths[i+1]-widths[i])
 var top:PackedFloat32Array=layers[layer][j]
 var low:PackedFloat32Array=layers[layer][j+1]
 # Split along (i,j)..(i+1,j+1), exactly like the physics surface.
 if u>=v:return top[i]*(1.-u)+top[i+1]*(u-v)+low[i+1]*v
 return top[i]*(1.-v)+low[i]*(v-u)+low[i+1]*u

func build(g,progress=Callable()):
 var z=-1012.
 while z<=1012.:
  rows.append(z)
  var fine=absf(z)<84. or absf(g.closest_span(z)-z)<10.
  for port in g.PORTS:
   if absf(z-port[0])<9.:fine=true
  z+=.5 if fine else (1. if absf(z)<177. else 3.)
 for i in 126:widths.append(i*.6)
 for i in range(77,107,2):widths.append(i)
 for i in range(109,1060,5):widths.append(i)
 for j in rows.size():
  if progress.is_valid() and j%128==0:
   await progress.call("Surveying the valley",.116+.052*j/rows.size())
  z=rows[j]
  for k in 2:
   var rim=g.bank_at(z,k==0)
   rims[k].append(rim)
   var values=PackedFloat32Array()
   values.resize(widths.size())
   var signum=-1. if k==0 else 1.
   for i in widths.size():
    var w=widths[i]
    values[i]=g.land_sample(rim+w*signum,z,w,k==0)
   layers[k].append(values)
  middle.append((rims[0][j]+rims[1][j])*.5)
 for k in 2:
  for j in range(0,rows.size()-1,BLOCK):
   if progress.is_valid() and j%(3*BLOCK)==0:
    await progress.call("Shaping the riverbanks",.17+.026*(k+float(j)/rows.size()))
   for i in range(0,widths.size()-1,BLOCK):
    chunk(g,k,i,j)
 for k in 2:
  var bed=PackedVector3Array()
  for j in rows.size()-1:
   for i in 4:
    var a=section(k,j,i)
    var b=section(k,j+1,i)
    var c=section(k,j+1,i+1)
    var d=section(k,j,i+1)
    bed.append_array(PackedVector3Array([a,c,b,a,d,c] if k==0 else [a,b,c,a,c,d]))
  g.col_mesh(bed)

func chunk(g,k:int,first:int,start:int):
 var nx=mini(BLOCK+1,widths.size()-first)
 var nz=mini(BLOCK+1,rows.size()-start)
 var v=PackedVector3Array()
 var n=PackedVector3Array()
 var idx=PackedInt32Array()
 v.resize(nx*nz)
 n.resize(nx*nz)
 idx.resize((nx-1)*(nz-1)*6)
 var direction=-1. if k==0 else 1.
 var t=0
 for j in nz:
  var data:PackedFloat32Array=layers[k][start+j]
  var rim:float=rims[k][start+j]
  var z:float=rows[start+j]
  for i in nx:
   var a=j*nx+i
   v[a]=Vector3(rim+widths[first+i]*direction,data[first+i],z)
   if i==0 or j==0:continue
   var b=a-nx-1
   var c=a-(nx if k==0 else 1)
   var d=a-(1 if k==0 else nx)
   idx[t]=b
   idx[t+1]=a
   idx[t+2]=c
   idx[t+3]=b
   idx[t+4]=d
   idx[t+5]=a
   t+=6
   var norm=(v[c]-v[b]).cross(v[a]-v[b])
   n[c]+=norm
   n[a]+=norm
   n[b]+=norm
   norm=(v[a]-v[b]).cross(v[d]-v[b])
   n[d]+=norm
   n[a]+=norm
   n[b]+=norm
 for i in n.size():n[i]=n[i].normalized()
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=v
 arr[Mesh.ARRAY_INDEX]=idx
 arr[Mesh.ARRAY_NORMAL]=n
 var obj=MeshInstance3D.new()
 obj.mesh=ArrayMesh.new()
 obj.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 obj.material_override=g.ground_shader
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(obj)
 # Physics uses the identical triangles, in the same chunk boundaries.
 var shape=CollisionShape3D.new()
 shape.shape=obj.mesh.create_trimesh_shape()
 shape.shape.backface_collision=true
 g.floor_forms.add_child(shape)
