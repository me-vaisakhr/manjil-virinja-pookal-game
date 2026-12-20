extends "res://original_chaya.gd"

# The 32 quadrature chords never change during a pour.
var chords=PackedFloat64Array()
var stream_indices=PackedInt32Array()
var circle=PackedVector2Array()
var drops=[]
var last_fill={}

func _init():
 for j in 32:
  var x=(j+.5)/16.-1.
  chords.append(sqrt(1.-x*x))
 for k in 9:
  circle.append(Vector2.from_angle(TAU*k/9.))
 for row in 22:
  for k in 9:
   var a=row*9+k
   var b=row*9+(k+1)%9
   stream_indices.append_array(PackedInt32Array([a,a+9,b,b,a+9,b+9]))

func volume(i,slope,level):
 var r:float=RAD[i]
 var cap:float=H[i]-.005
 var offset:float=r*slope
 var sum=0.
 var y:float=level-offset*31./32.
 for j in 32:
  sum+=chords[j]*clampf(y,0.,cap)
  y+=offset/16.
 return sum*r*r*125000.

func update_liquid(c,i,tilt,froth,amount,s):
 # Only skip identical poses of the two pouring vessels.
 if busy and cups.size()==2 and c.liquid==cups[i].liquid:
  var state=Vector4(tilt,froth,amount,s)
  if last_fill.get(i)==state:return
  last_fill[i]=state
 super.update_liquid(c,i,tilt,froth,amount,s)

func jet(source,t,target):
 var a=maxf(0.,t-FLOW)
 var d=minf(FLIGHT,t)
 if a>=d:return
 # One connected tube with the original 23 rings, rather than 22 capped rods.
 var verts=PackedVector3Array()
 var normals=PackedVector3Array()
 verts.resize(207)
 normals.resize(207)
 var pos=Vector3.ZERO
 for j in 23:
  var age=lerpf(a,d,j/22.)
  var release=t-age
  var lip=pour_lip(source,release,target.y)
  var horizontal=target-lip
  horizontal.y=0.
  var v=clampf(release/FLOW,0.,1.)
  var rate=ML*1e-6*6.*v*(1.-v)/FLOW
  var surface=target.y+.005+ML*fraction(release)*1e-6/(PI*RAD[1-source]*RAD[1-source])
  var initial=(lip.y-surface-4.905*FLIGHT*FLIGHT)/FLIGHT
  pos=lip+horizontal*(age/FLIGHT)-U*(initial*age+4.905*age*age)
  var velocity=horizontal/FLIGHT-U*(initial+9.81*age)
  var radius=sqrt(rate/(PI*maxf(.01,velocity.length())))
  var x=velocity.cross(Z).normalized()
  var z=velocity.normalized().cross(x)
  for k in 9:
   var normal=x*circle[k].x+z*circle[k].y
   verts[j*9+k]=pos+normal*radius
   normals[j*9+k]=normal
 if not stream.mesh:
  stream.mesh=ArrayMesh.new()
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color("da884a")
  mat.roughness=.23
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  stream.material_override=mat
  var bead=SphereMesh.new()
  bead.radius=.0016
  bead.height=.0032
  bead.radial_segments=6
  bead.rings=3
  bead.material=StandardMaterial3D.new()
  bead.material.albedo_color=MILK
  for j in 8:
   var drop=MeshInstance3D.new()
   drop.mesh=bead
   stream.add_child(drop)
   drops.append(drop)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_INDEX]=stream_indices
 stream.mesh.clear_surfaces()
 stream.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 stream.visible=true
 for j in drops.size():
  drops[j].visible=d==FLIGHT
  if d==FLIGHT:
   var u=fposmod(10.*t+j*.413,1.)
   drops[j].position=pos+Z.rotated(U,j*2.4)*(.004+u*.015)+U*(.006+.043*u*(1.-u))
