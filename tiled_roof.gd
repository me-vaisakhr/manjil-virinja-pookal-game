extends RefCounted

# Metres of exposed clay per pan. The baked field contains eight pans by
# six courses. Round counts at the eaves so neither end has a sliver.
const PAN=.224
const COURSE=.345
const X=Vector3.RIGHT
const Z=Vector3.BACK
const UP=Vector3.UP

# Keep the batch and its origin intact. A full-width ridge makes a gable.
static func hip(c,centre:Vector3,half_width:float,half_depth:float,half_ridge:float,rise:float,tint:Color):
 var corner_x=X*half_width
 var corner_z=Z*half_depth
 var ridge=centre+UP*rise
 var gable=half_ridge>=half_width
 for s in [-1.,1.]:
  var a=centre+(corner_z-corner_x)*s
  var b=centre+(corner_z+corner_x)*s
  var west=ridge-X*half_ridge*s
  var east=ridge+X*half_ridge*s
  pitch(c,a,b,west,east,tint)
  if gable:
   # Barge tiles cover the exposed cut ends above the timber infill.
   for e in [b,b-2.*corner_z*s]:
    var drop=UP*.066-X*.012*s
    var l=e
    var r=east
    if (r-l).z*s>0.:
     l=east
     r=e
    c.face(l-drop,r-drop,r,l,tint.darkened(.16))
    var under=X*.082*s
    c.face(l-drop-under,r-drop-under,r-drop,l-drop,tint.darkened(.51))
  else:
   var d=b-2.*corner_z*s
   pitch(c,b,d,east,east,tint)
   _caps(c,b,east,tint,false)
   _caps(c,d,east,tint,false)
 if half_ridge>0.:
  var reach=X*(half_ridge+(.046 if gable else .102))
  _caps(c,ridge-reach+UP*.031,ridge+reach+UP*.031,tint,true)
 c.bend.resize(c.vertices.size())
 c.axis.resize(c.vertices.size())

static func pitch(c,a:Vector3,b:Vector3,l:Vector3,r:Vector3,col:Color):
 # Measure along the eave and up the pitch. Trimming the top of a course
 # against the hip must not taper the rows or fan them into the ridge.
 var n=maxi(1,roundi(a.distance_to(b)/PAN))
 var v=maxi(1,roundi((a+b).distance_to(l+r)*.5/COURSE))/6.
 var width=n/8.
 var inset=.5*width*(1.-l.distance_to(r)/a.distance_to(b))
 var k=c.vertices.size()
 if l==r:_triangle(c,a,b,r,col)
 else:c.face(a,b,r,l,col)
 c.bend.resize(c.vertices.size())
 c.axis.resize(c.vertices.size())
 c.bend[k]=Vector2.ZERO
 c.bend[k+1]=Vector2(width,0.)
 c.bend[k+2]=Vector2(width-inset,v)
 if l!=r:c.bend[k+3]=Vector2(inset,v)
 for j in range(k,c.vertices.size()):c.axis[j]=Vector2(1.,0.)
 _tails(c,a,b,n,col,inset>0.)

static func _triangle(c,a:Vector3,b:Vector3,d:Vector3,col:Color):
 var normal=(b-a).cross(d-a).normalized()
 var k=c.vertices.size()
 for point in [a,b,d]:
  c.vertices.append(point)
  c.normals.append(normal)
  c.colors.append(col)
 c.indices.append(k)
 c.indices.append(k+2)
 c.indices.append(k+1)

static func _tails(c,a:Vector3,b:Vector3,n:int,col:Color,hip_end:bool):
 var step=(b-a)/n
 var out=step.normalized().cross(UP)
 # A recessed, dark drip edge behind the individual fired tile noses.
 var low=UP*.058
 var shade=col.darkened(.57)
 c.face(a-low,b-low,b,a,shade)
 var mitre=step.normalized()*.30 if hip_end else Vector3.ZERO
 c.face(a-low,a-low-out*.39+mitre,b-low-out*.39-mitre,b-low,shade)
 for i in n:
  var left=a+step*i
  var slip=sin(i*7.13+a.x*1.47+a.z)
  var clay=col.darkened(.095-.084*slip)
  var bottom=out*(.014+.004*slip)-UP*(.038+.003*slip)
  var lock=left+step*.147
  var right=left+step*.982
  # The narrow left lock sits proud of the rest of the pan.
  c.face(lock+bottom,right+bottom,right,lock,clay)
  var toe=bottom+out*.009-UP*.007
  var start=left+step*.018
  c.face(start+toe,lock+toe,lock,start,clay.darkened(.13))

static func _caps(c,a:Vector3,b:Vector3,col:Color,ridge:bool):
 # Tapered half-round coping. Each wide lip overlaps the next narrow end.
 var along=a.direction_to(b)
 var cross_axis=along.cross(UP).normalized()
 var up_axis=cross_axis.cross(along)
 var base=a-up_axis*.045
 var n=maxi(1,roundi(a.distance_to(b)/.42))
 var step=(b-a)/n
 var start=c.vertices.size()
 var profile=[-cross_axis,.7071*(up_axis-cross_axis),up_axis,.7071*(up_axis+cross_axis),cross_axis]
 for i in n+1:
  var p=base+step*i
  var clay=col.darkened(.035+.033*sin(i*3.72))
  if i>0:_ring(c,p-along*.018,profile,.118,clay.darkened(.18),true)
  if i<n:_ring(c,p,profile,.139,clay,i>0)
 # Close the exposed mouths, including both gable ends.
 for end in (2 if ridge else 1):
  var p=base+(step*n-along*.018)*end
  var rad=.118 if end else .139
  var side=cross_axis*rad*(-1. if end else 1.)
  c.face(p-side,p+side,p+.7071*(up_axis*rad+side),p+.7071*(up_axis*rad-side),col.darkened(.29))
  _triangle(c,p+.7071*(up_axis*rad-side),p+.7071*(up_axis*rad+side),p+up_axis*rad,col.darkened(.18))

 const Finish=preload("res://building_finish.gd")
 Finish.mark(c,start,Finish.RIDGE)

static func _ring(c,p:Vector3,profile:Array,radius:float,col:Color,connect:bool):
 # Share five vertices along each arc to keep the silhouette smooth without
 # building an entire cylinder beneath the tiles.
 var n=profile.size()
 for i in n:
  var k=c.vertices.size()
  c.vertices.append(p+profile[i]*radius)
  c.normals.append(profile[i])
  c.colors.append(col)
  if not connect or i==0:continue
  c.indices.append(k-n-1)
  c.indices.append(k)
  c.indices.append(k-n)
  c.indices.append(k-n-1)
  c.indices.append(k-1)
  c.indices.append(k)
