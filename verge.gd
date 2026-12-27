extends RefCounted
const U=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK

static func flower(b,p,axis,r,color):
 var a=axis.normalized()
 var x=a.cross(Z if absf(a.z)<.9 else R).normalized()
 var y=a.cross(x)
 for i in 5:
  var t=TAU*i/5.
  var dir=x*cos(t)+y*sin(t)
  var side=a.cross(dir)
  var mid=p+(dir*.58+a*.19)*r
  var tip=p+(dir+a*.27)*r
  b.face(p,mid-side*r*.42,mid,mid+side*r*.42,color.darkened(.21))
  b.face(mid-side*r*.42,tip-side*r*.22,tip+side*r*.24,mid+side*r*.42,color.lightened(.06*i))
 if r>.055:
  b.rod(p,p+a*r*.92,r*.044,Color("ffc355"),r*.029,5)
  b.egg(p+a*r*.94,Vector3.ONE*r*.095,Color("ffbe37"),5,3)

static func leaves(b,p,hue,size,seed0):
 for j in 8:
  var t=seed0+j*2.4
  var v=Vector3(cos(t),.3+.38*sin(t*3.),sin(t))
  var side=v.cross(U)*size*.26
  var mid=p+v*size*.53+U*size*.17
  var tip=p+v*size
  var tint=hue.lerp(Color("b5c853"),.17+.15*sin(t))
  b.face(p,mid+side,tip,mid,tint)
  b.face(p,mid,tip,mid-side,tint.darkened(.16))

static func patch(b,p,seed0):
 var first=b.vertices.size()
 var s=.65+.26*sin(seed0)
 for j in 7:
  var t=j*2.4+seed0
  var end=p+Vector3(.38*cos(t),.52+.26*sin(t*3.),.4*sin(t))*s
  b.rod(p,end,.013,Color("695334"),.005,4)
  leaves(b,p.lerp(end,.6),Color("274e31"),.28*s,t)
  leaves(b,end,Color("417236"),.23*s,t)
  if j%2==0:
   for k in 4:
    var a=Vector3(cos(k*2.4),1,sin(k*2.4))
    flower(b,end+a*.034,a,.036,Color("ff6241") if seed0%3 else Color("ffcd50"))

 # Encode distance from the ground independently of the slope below.
 for i in range(first,b.vertices.size()):
  b.colors[i].a=clampf((b.vertices[i].y-p.y)*.4,0.,.49)

# Thetti (ixora). Pairs of leaves emerge at right angles to the pair
# below. The two folded halves share an arched midrib and a pointed tip.
static func _ixora_leaf(b,p,d,length0,hue):
 var side=d.cross(U).normalized()*length0*.231
 var a=p+d*length0*.34+U*length0*.115
 var m=p+d*length0*.63+U*length0*.098
 var end=p+d*length0
 for s in [-1.,1.]:
  var low=a+side*s-U*length0*.064
  var high=m+side*.94*s-U*length0*.061
  var col=hue if s>0. else hue.darkened(.19)
  b.face(p,low,m,a,col.darkened(.09))
  b.face(low,high,end,m,col)

# Slender tubes fan out from each branch tip into a rounded flower head.
static func _ixora_head(b,base,out,seed0):
 var axis=(out*.54+U).normalized()
 var x=axis.cross(out).normalized()
 var y=x.cross(axis)
 for i in 16:
  var a=seed0+2.4*i
  var ring=x*cos(a)+y*sin(a)
  var radius=sqrt(i/15.)
  var face=(axis+ring*radius*.77).normalized()
  var centre=base+axis*(.105-.031*radius)+ring*radius*.088
  var across=face.cross(ring).normalized()
  var orange=Color("d52815").lerp(Color("ff7530"),.5+.42*sin(5.*i+seed0))
  b.face(base-across*.004,base+across*.004,centre+across*.003,centre-across*.003,orange.darkened(.21))
  for j in 4:
   var dir=across.rotated(face,j*PI*.5+a*.36)
   var w=face.cross(dir)*.011
   var mid=centre+dir*.015+face*.005
   b.face(centre,mid-w,centre+dir*.031+face*.004,mid+w,orange.lightened(.037*j))

static func _ixora(b):
 var stem=Color("705338")
 for i in 8:
  var a=2.4*i
  var d=Vector3(cos(a),0.,sin(a))
  var root=d*.039-U*.055
  var tip=d*(.321-.035*sin(a) if i<6 else .11)+U*(.561+.096*sin(3.7*i)+.18*int(i>=6))
  var fork=tip*.47+U*(.034+.05*cos(2.*a))+d*.074+d.cross(U)*.065*sin(4.1*i)
  b.rod(root,fork,.017,stem,.01,4)
  b.rod(fork,tip,.01,Color("647232"),.005,4)
  for k in 6:
   var joint=fork.lerp(tip,k*.198)
   var leaf=Color("225137").lerp(Color("85ac42"),.121*k+.15*sin(i*5.+k))
   for s in [-1.,1.]:
    var dir=d.rotated(U,k*1.57+sin(2.8*i)*.83)*s+U*(.105*k-.31+.29*sin(i+2.*k+s))
    _ixora_leaf(b,joint,dir,.228-.015*k+.022*sin(a+k*3.),leaf)
  if i%2==0:_ixora_head(b,tip,d,a)

static func ixora(g,sites):
 if sites.is_empty():return
 # The whole village shares one mesh and one instanced draw.
 var b=preload("res://craft.gd").new()
 _ixora(b)
 var sample=b.flush(g)
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=sample.mesh
 sample.free()
 batch.instance_count=sites.size()
 for i in sites.size():
  var p=sites[i]
  var scale0=.94+.06*cos(i*1.72)
  batch.set_instance_transform(i,Transform3D(Basis(U,2.4*i).scaled(Vector3.ONE*scale0),p))
 var bed=MultiMeshInstance3D.new()
 bed.name="Thetti"
 bed.multimesh=batch
 bed.material_override=g.grass_shader
 bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 bed.visibility_range_end=116.
 bed.visibility_range_end_margin=8.
 g.add_child(bed)
