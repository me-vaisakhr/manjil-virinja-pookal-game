extends "res://shared_craft.gd"

# The browser keeps the village's procedural models resident. Share corners
# on smooth surfaces, but keep separate rim normals for the flat end caps.
func _corner(point:Vector3,normal:Vector3,col:Color):
 vertices.append(point)
 normals.append(normal)
 colors.append(col)

func rod(a:Vector3,b:Vector3,r:float,col:Color,top=-1.0,sides=8):
 if top<0:top=r
 var dir=(b-a).normalized()
 var x=dir.cross(Vector3.FORWARD if abs(dir.z)<.95 else Vector3.UP).normalized()
 var z=dir.cross(x)
 var centre=vertices.size()
 _corner(a,-dir,col)
 _corner(b,dir,col)
 var prev=vertices.size()
 _corner(a+x*r,-dir,col)
 _corner(b+x*top,dir,col)
 var v=x
 var taper=(r-top)/maxf(.001,a.distance_to(b))
 for i in range(1,sides+1):
  var theta=i*TAU/sides
  var w=x*cos(theta)+z*sin(theta)
  var start=vertices.size()
  face(a+v*r,a+w*r,b+w*top,b+v*top,col)
  if anatomical:
   normals[start]=(v+dir*taper).normalized()
   normals[start+1]=(w+dir*taper).normalized()
   normals[start+2]=normals[start+1]
   normals[start+3]=normals[start]
  var rim=vertices.size()
  _corner(a+w*r,-dir,col)
  _corner(b+w*top,dir,col)
  if top>0.:
   indices.append(centre+1)
   indices.append(rim+1)
   indices.append(prev+1)
  if r>0.:
   indices.append(centre)
   indices.append(prev)
   indices.append(rim)
  prev=rim
  v=w

func egg(p:Vector3,s:Vector3,col:Color,count=9,loops=5):
 # Flat facets require distinct normals at shared positions.
 if not anatomical:
  super.egg(p,s,col,count,loops)
  return
 var base=vertices.size()
 var stride=count+1
 for j in range(loops+1):
  var angle=(float(j)/loops-.5)*PI
  var centre=p+Vector3.UP*s.y*sin(angle)
  for i in stride:
   var radial=Vector3(cos(TAU*i/count),0,sin(TAU*i/count))
   var point=centre+radial*s*cos(angle)
   _corner(point,((point-p)/(s*s)).normalized(),col)
   if i==0 or j==0:continue
   var k=base+(j-1)*stride+i-1
   # Retain the full vertex grid for skinning, but skip triangles with
   # two coincident corners on the first or last latitude.
   if j<loops:
    indices.append(k)
    indices.append(k+stride+1)
    indices.append(k+stride)
   if j>1:
    indices.append(k)
    indices.append(k+1)
    indices.append(k+stride+1)
