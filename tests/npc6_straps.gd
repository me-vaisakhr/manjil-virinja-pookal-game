extends SceneTree
# Inspect what cobble actually emits. Do not use the runtime's skin height,
# band interpolation or toe positions to predict the surface under a strap.
const Identity=preload("res://identity.gd")
const Rig=preload("res://cast.gd")
class Probe extends "res://craft.gd":
 var solids=[]
 var posts=[]
 var rims=[]
 var raw=[]
 var inside=false
 func egg(p:Vector3,s:Vector3,col:Color,count=9,loops=5):
  solids.append([p,s,col])
  inside=true
  super.egg(p,s,col,count,loops)
  inside=false
 func rod(a:Vector3,b:Vector3,r:float,col:Color,top=-1.,sides=8):
  posts.append([a,b,r,top])
  inside=true
  super.rod(a,b,r,col,top,sides)
  inside=false
 func face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
  if not inside:
   if a.y<=-.025 and b.y<=-.025 and c.y<=-.025 and d.y<=-.025:
    if a.y==b.y and b.y==c.y and c.y==d.y and a.y>-.03:rims.append([a,b,c,d])
   else:raw.append([a,b,c,d])
  super.face(a,b,c,d,col)

var faults={}
var samples=0
var panels=0
var count=0
func check(ok,label):
 if not ok:faults[label]=true

func anchored(p,rims):
 var x=Vector2(p.x,p.z)
 for rim in rims:
  if p.y>rim[0].y+.0001 or p.y<rim[0].y-.01:continue
  var shape=PackedVector2Array()
  for v in rim:shape.append(Vector2(v.x,v.z))
  if Geometry2D.is_point_in_polygon(x,shape):return true
 return false

# Signed distance along the radius of an emitted skin ellipsoid. A positive
# value on every exposed panel excludes poke-through even between vertices.
func gap(p,solid):
 var v=p-solid[0]
 var r=(v/solid[1]).length()
 return v.length()*(1.-1./r) if r>.00001 else -solid[1].length()

# Scale to the unit sphere. The nearest point of either triangle is on
# an edge or is the projection of the origin inside the triangle.
func crosses(a,b,c):
 var n=(b-a).cross(c-a)
 if n.length_squared()>1e-15:
  var proj=n*(a.dot(n)/n.length_squared())
  if proj.length_squared()>=1.:return false
  if n.dot(a.cross(b))>=0. and n.dot(b.cross(c))>=0. and n.dot(c.cross(a))>=0.:return true
 return (Geometry3D.get_closest_point_to_segment(Vector3.ZERO,a,b).length_squared()<1.
  or Geometry3D.get_closest_point_to_segment(Vector3.ZERO,b,c).length_squared()<1.
  or Geometry3D.get_closest_point_to_segment(Vector3.ZERO,c,a).length_squared()<1.)

func test(g,kind,j):
 var p=Identity.preset(16 if kind==0 else 5)
 p.footwear=kind
 var b=Probe.new()
 g.b=b
 g.cobble(p,j)
 var label=str(kind," / ",j," ")
 var skin=b.solids.filter(func(s):return s[2]==p.skin or s[2]==p.skin.lightened(.23))
 check(skin.size()==12,label+"skin and five toes")
 if skin.size()!=12:return
 for i in 5:
  var digit=skin[2+i*2]
  var front=digit[0]-Vector3.BACK*digit[1].z
  front.y=-.027
  check(anchored(front,b.rims),label+"toe beyond footbed "+str(i))
 var rows=1 if kind==0 else 3
 var length=b.raw.size()/(rows*2)
 check(length>10 and length%5==0,label+"complete five-sided strips")
 if length<=10 or length%5!=0:return
 var outer=INF
 var underside=INF
 var crowns=[]
 for k in rows:
  var end=[]
  for side in 2:
   count+=1
   var start=(k*2+side)*length
   var last=[]
   for n in range(0,length,5):
    var ring=[]
    for q in 5:
     var quad=b.raw[start+n+q]
     if side==0:quad=[quad[0],quad[3],quad[2],quad[1]]
     var next=b.raw[start+n+(q+1)%5]
     check(quad[3].distance_to(next[0])<.00001 and quad[2].distance_to(next[1 if side else 3])<.00001,label+"open edge")
     if n==0:check(anchored(quad[0],b.rims),label+"side link misses footbed")
     else:check(last[q].distance_to(quad[0])<.00001,label+"broken strip")
     ring.append(quad[1])
     if q<2:
      panels+=2
      for solid in skin:
       var a=(quad[0]-solid[0])/solid[1]
       var c=(quad[2]-solid[0])/solid[1]
       check(not crosses(a,(quad[1]-solid[0])/solid[1],c) and not crosses(a,c,(quad[3]-solid[0])/solid[1]),label+"skin crosses panel "+str(k,"/",n,"/",q))
     # Also report clearance along the diagonal and inside both triangles.
     for pos in [quad[0],quad[1],(quad[0]+quad[2])*.5,(quad[0]+quad[1]+quad[2])/3.,(quad[0]+quad[2]+quad[3])/3.]:
      samples+=1
      for solid in skin:
       var d=gap(pos,solid)
       if q<2:outer=minf(outer,d)
       else:underside=minf(underside,d)
    last=ring
   if side==0:end=last
   else:
    for i in 5:check(end[i].distance_to(last[i])<.00001,label+"open join")
  crowns.append(end[1])
 check(outer>=0.,label+"skin above strap")
 check(underside>-.006,label+"excessive inner compression")
 if kind==0:
  check(b.posts.size()==1,label+"toe post missing")
  if b.posts.size()==1:
   var post=b.posts[0]
   check(anchored(post[1],b.rims),label+"post misses footbed")
   check(gap(crowns[0],b.solids.back())<=0. and gap(post[0],b.solids.back())<=0.,label+"post disconnected from cap")
   var big=skin[2]
   var second=skin[4]
   var axis=post[0].lerp(post[1],inverse_lerp(post[0].y,post[1].y,big[0].y))
   check(j*big[0].x<j*axis.x and j*axis.x<j*second[0].x,label+"wrong toe web")
   for toe in [big,second]:check(gap(axis,toe)>0. and gap(axis,toe)<post[2]+.002,label+"post misses toe web")
 else:
  for k in 2:check(crowns[k+1].z-crowns[k].z>.023,label+"overlapping bands")
  var stud=b.solids.back()
  check(b.raw.any(func(f):return gap(f[0],stud)<0.),label+"detached stud")
 print(label,"exposed radial gap ",outer," underside ",underside)

func _initialize():run.call_deferred()
func run():
 var g=Rig.new()
 root.add_child(g)
 for kind in [0,1]:
  for side in [-1,1]:test(g,kind,side)
 g.free()
 for problem in faults:printerr("FAIL ",problem)
 print("H6 sandals ",count," branches, ",panels," outer triangles, ",samples," samples, ",faults.size()," failures")
 quit(int(not faults.is_empty()))
