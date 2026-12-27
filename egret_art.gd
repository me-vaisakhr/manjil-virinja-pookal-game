extends RefCounted
# Little egret (Egretta garzetta). Neck and bill have independent pivots.
# Local units follow the original wading-bird rig, with the toes at -.53.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const WHITE=Color("fffcf1")
const PEARL=Color("e7eef0")
const SILVER=Color("c8d6df")
const INK=Color("191f24")
const SLATE=Color("38444e")
const GOLD=Color("f2be31")
const ROOT=Vector3(0,.039,-.174)
const SKULL=Vector3(0,.54,-.155)
const TUCK=Vector3(0,.218,-.093)
const TILT=.72
var neck_mesh:ArrayMesh
var folded_legs:ArrayMesh

# Rings are (height, aft, half-breadth, half-depth, optional lateral offset).
# Build the curved surface in one piece. Shared normals keep the crown,
# throat and bill clean even at a feather's breadth from the lens.
func _loft(b,rows,sides,base,shade,follow=false):
 var k=b.vertices.size()
 for j in rows.size():
  var row=rows[j]
  var center=Vector3(row[4] if row.size()==5 else 0.,row[0],row[1])
  var radial=Y
  if follow:
   var a=rows[maxi(0,j-1)]
   var z=rows[mini(rows.size()-1,j+1)]
   radial=Vector3(0,z[1]-a[1],a[0]-z[0]).normalized()
  for i in sides:
   var phi=TAU*i/sides
   var v=radial*sin(phi)
   b.vertices.append(center+X*cos(phi)*row[2]+v*row[3])
   b.colors.append(base.lerp(shade,.43-.41*(v.z if follow else v.y)))
   b.normals.append(Vector3.ZERO)
 for j in rows.size():
  for i in sides:
   var p=k+j*sides+i
   var q=k+j*sides+(i+1)%sides
   var tangent=b.vertices[q]-b.vertices[k+j*sides+(i+sides-1)%sides]
   var axis=b.vertices[p+(sides if j+1<rows.size() else 0)]-b.vertices[p-(sides if j else 0)]
   b.normals[p]=tangent.cross(axis).normalized()
   if j:
    b.indices.append_array(PackedInt32Array([p-sides,p,q,q,q-sides,p-sides]))

# Convex vane with a centre fold, a soft pale tip and a tapered root.
func _plume(b,start,end,normal,width,bow,color,slim=false):
 var along=end-start
 var across=along.cross(normal).normalized()
 var out=across.cross(along).normalized()
 var k=b.vertices.size()
 var steps=3 if slim else 5
 for j in steps+1:
  var t=float(j)/steps
  if not slim and j==4:t=.952
  var axis=start.lerp(end,t)+bow*(4.*t*(1.-t))
  var breadth=width*(.015+pow(maxf(0.,sin(PI*(.18+.82*t))),.226))
  for edge in [-1,0,1]:
   var v=axis+across*breadth*edge+out*(breadth*.115*(1-abs(edge)))
   b.vertices.append(v)
   b.normals.append((out+across*edge*.19).normalized())
   b.colors.append(color.lerp(WHITE,t*.3).darkened(.046*abs(edge)))
  if j:
   for h in 2:
    var a=k+(j-1)*3+h
    b.indices.append_array(PackedInt32Array([a,a+3,a+1,a+1,a+3,a+4]))

func _head(b):
 _loft(b,[
  [-.004,-.078,.004,.006],[.001,-.064,.022,.022],[.003,-.050,.032,.033],
  [.005,-.032,.042,.044],[.005,-.009,.046,.050],[.003,.018,.045,.048],
  [.000,.045,.038,.038],[-.002,.062,.025,.027],[-.006,.074,.003,.004]
 ],14,WHITE,PEARL)
 # The long bill tapers out of the lores, just below the eye.
 _loft(b,[
  [-.013,-.206,.0004,.0005],[-.008,-.176,.004,.0035],
  [-.003,-.125,.007,.007],[.001,-.084,.011,.011],[.003,-.061,.016,.014],[.003,-.043,.020,.014]
 ],9,SLATE,INK)
 _loft(b,[
  [-.014,-.200,.0004,.0005],[-.013,-.165,.003,.002],[-.012,-.103,.007,.004],
  [-.010,-.064,.012,.007],[-.008,-.045,.018,.009]
 ],8,INK,Color("485254"))
 for side in [-1.,1.]:
  var x=X*side
  var lore=Color("949b74")
  var eye=Vector3(.041*side,.005,-.031)
  var corner=Vector3(.013*side,.011,-.078)
  var bridge=x*.034-Z*.049
  b.face(eye+Y*.009,eye-Y*.009,bridge-Y*.004,bridge+Y*.015,lore)
  b.face(bridge+Y*.015,bridge-Y*.004,corner-Y*.016,corner,lore)
  b.egg(eye,Vector3(.004,.012,.013),Color("56605b"),10,5)
  b.egg(eye+x*.0026,Vector3(.003,.0096,.010),Color("f1d26c"),12,5)
  b.egg(eye+x*.0055-Z*.0009,Vector3(.0016,.0049,.0049),Color("141417"),10,4)
  b.egg(eye+x*.0069+Y*.0024-Z*.0024,Vector3.ONE*.0015,WHITE,5,3)
  _plume(b,x*.008+Z*.003+Y*.039,x*.029+Z*(.216+.024*side)-Y*.026,x+Y,.0035,Y*.028,PEARL)
  _plume(b,x*.012+Z*.012+Y*.034,x*.037+Z*.116-Y*.008,x+Y,.004,Y*.016,WHITE,true)

# The mid-neck folds under the head in flight. Interpolating a second
# profile rather than scaling a straight tube retains the curved silhouette.
func _curve(b,fold):
 var rows=[
  [-.019,.030,.005,.005],[0.,0.,.073,.075],[.037,-.043,.073,.077],
  [.073,-.080,.062,.066],[.108,-.105,.052,.055],[.145,-.120,.045,.048],
  [.184,-.122,.039,.042],[.229,-.110,.034,.037],[.284,-.080,.031,.033],
  [.337,-.052,.029,.031],[.380,-.039,.028,.029],[.418,-.040,.028,.029],
  [.452,-.048,.029,.030],[.480,-.064,.031,.032],[.505,-.088,.034,.036],
  [.524,-.118,.037,.040],[.540,-.155,.037,.040]
 ]
 if fold:
  var path=[
   [-.009,.025],[0.,0.],[-.015,-.044],[-.023,-.080],[-.025,-.105],
   [-.021,-.126],[-.011,-.141],[.000,-.149],[.015,-.151],[.030,-.142],
   [.044,-.127],[.059,-.116],[.078,-.111],[.093,-.119],[.102,-.138],[.105,-.164]
  ]
  for j in path.size():
   var p=Vector3(0,path[j][0],path[j][1]).rotated(X,TILT)
   rows[j][0]=p.y
   rows[j][1]=p.z
  rows[-1][0]=TUCK.y
  rows[-1][1]=TUCK.z
 _loft(b,rows,12,WHITE,PEARL,true)

# Transfer a batch to an ArrayMesh together with its second pose.
func _take(b,base=true):
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=b.vertices
 a[Mesh.ARRAY_NORMAL]=b.normals
 if base:
  a[Mesh.ARRAY_INDEX]=b.indices
  a[Mesh.ARRAY_COLOR]=b.colors
 b.vertices=PackedVector3Array()
 b.normals=PackedVector3Array()
 b.colors=PackedColorArray()
 b.indices=PackedInt32Array()
 return a

func _morph(material,shape,base,folded):
 var mesh=ArrayMesh.new()
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 mesh.add_blend_shape(shape)
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,[folded])
 mesh.surface_set_material(0,material)
 return mesh

func _throat(b):
 if neck_mesh:return neck_mesh
 _curve(b,false)
 var base=_take(b)
 _curve(b,true)
 neck_mesh=_morph(b.material,"Folded throat",base,_take(b,false))
 return neck_mesh

func torso(b,u):
 var neck=Node3D.new()
 neck.position=ROOT
 u.add_child(neck)
 _head(b)
 b.flush(neck,SKULL)
 var throat=MeshInstance3D.new()
 throat.mesh=_throat(b)
 throat.custom_aabb=AABB(Vector3(-.15,-.16,-.26),Vector3(.30,.8,.47))
 neck.add_child(throat)
 _loft(b,[
  [.031,-.252,.008,.016],[.023,-.236,.050,.064],[.017,-.206,.078,.096],
  [.010,-.156,.101,.126],[.003,-.086,.110,.140],[.002,-.011,.110,.136],
  [.001,.061,.105,.127],[-.008,.124,.090,.103],[-.025,.196,.067,.069],
  [-.042,.267,.040,.035],[-.056,.316,.008,.007]
 ],14,WHITE,SILVER)
 for side in [-1.,1.]:
  var x=X*side
  # Folded primaries taper into the train at the rump.
  _loft(b,[
   [.017,-.152,.009,.021,.084*side],[.014,-.105,.023,.073,.092*side],
   [.009,-.036,.034,.102,.096*side],[.009,.051,.036,.103,.094*side],
   [.003,.123,.036,.083,.080*side],[-.011,.196,.034,.064,.061*side],
   [-.030,.247,.026,.047,.048*side],[-.055,.304,.015,.023,.034*side],
   [-.067,.342,.003,.004,.018*side]
  ],10,WHITE,SILVER)
  for i in 8:
   var t=i/7.
   var origin=Vector3(.111*side,.093-t*.157,-.058+t*.043)
   var end=Vector3((.030+.037*t)*side,-.054-.041*t,.346-.155*t)
   _plume(b,origin,end,x,.019,x*(.039+.008*t)+Y*(.025-.036*t),SILVER.lerp(PEARL,.67-.53*t))
  for i in 5:
   var t=i/4.
   var origin=Vector3((.078+.043*t)*side,.100-.089*t,-.091)
   var end=Vector3((.033+.041*t)*side,-.023-.025*t,.325-.053*t)
   _plume(b,origin,end,x+Y*.37,.016,x*.040+Y*(.060-.020*t),WHITE.lerp(PEARL,t))
  for i in 4:
   var t=i/3.
   var origin=Vector3((.024+.041*t)*side,.078,-.206)
   var end=Vector3((.018+.071*t)*side,-.133+.008*t,-.153+.080*t)
   _plume(b,origin,end,x*.84-Z,.012,x*.010-Z*(.041+.008*t),WHITE)
  _plume(b,x*.032+Z*.101+Y*.076,x*.052+Z*.394-Y*.070,x+Y,.008,Y*.028,WHITE)
 return neck

func legs(b,u):
 if not folded_legs:folded_legs=_leg_mesh(b)
 var pair=MeshInstance3D.new()
 pair.mesh=folded_legs
 u.add_child(pair)
 return pair

func _leg_mesh(b):
 var toes=[]
 for side in [-1.,1.]:
  var hip=X*side*.046
  var hock=X*side*.050+Vector3(0,-.278,.049)
  var toe=X*side*.047+Vector3(0,-.522,.008)
  b.egg(hip-Y*.106+Z*.014,Vector3(.038,.078,.045),PEARL,8,4)
  b.rod(hip-Y*.139+Z*.018,hock,.015,SLATE,.010,7)
  b.egg(hock,Vector3(.014,.018,.014),INK,7,4)
  b.rod(hock,toe,.010,INK,.007,7)
  b.rod(toe+Y*.014+Z*.002,toe,.0075,Color("be9c39"),.007,6)
  for d in [-1.,0.,1.,2.]:
   var tip=toe+X*(d*.047 if d<2. else -.012*side)+Z*(.052 if d==2. else -.120+.033*absf(d))
   var knuckle=toe.lerp(tip,.52)+Y*.002
   var offset=b.vertices.size()
   b.rod(toe,knuckle,.006,GOLD,.0049,5)
   b.rod(knuckle,tip,.0049,GOLD,.0026,5)
   b.rod(tip,tip+(tip-toe).normalized()*.009-Y*.004,.0029,SLATE,.0003,4)
   toes.append([offset,b.vertices.size(),toe,d==2.])

 # The yellow foretoes stream back with the trailing legs instead of
 # pointing vertically downwards. Open them again before touching down.
 var base=_take(b)
 var fold=[]
 fold.resize(Mesh.ARRAY_MAX)
 var points=base[Mesh.ARRAY_VERTEX].duplicate()
 var normals=base[Mesh.ARRAY_NORMAL].duplicate()
 for row in toes:
  var angle=1.65 if row[3] else -1.44
  for j in range(row[0],row[1]):
   var v=(points[j]-row[2]).rotated(X,angle)
   v.x*=.30
   points[j]=row[2]+v
   var normal=normals[j].rotated(X,angle)
   normal.x/=.30
   normals[j]=normal.normalized()
 fold[Mesh.ARRAY_VERTEX]=points
 fold[Mesh.ARRAY_NORMAL]=normals
 return _morph(b.material,"Trailing toes",base,fold)

func wing(b,side):
 var x=X*side
 var elbow=x*.38-Z*.130+Y*.037
 var wrist=x*.624-Z*.148+Y*.026
 b.face(-Z*.175,elbow,elbow+Z*.303,Z*.178,PEARL)
 b.face(elbow,wrist,wrist+Z*.282,elbow+Z*.303,PEARL)
 for i in 11:
  var t=i/10.
  var start=elbow.lerp(wrist,1.-t*.74)+Z*.029
  var tip=x*(.974-.398*t*t)-Z*(.115-.454*t)-Y*(.103-.066*t)
  _plume(b,start,tip,Y,.056,Y*.022,PEARL.lerp(WHITE,t))
 for i in 10:
  var t=i/9.
  var start=x*(.02+.444*t)-Z*.035+Y*.021
  var tip=x*(.038+.568*t)+Z*(.273+.092*sin(t*2.52))-Y*.032
  _plume(b,start,tip,Y,.055,Y*.005,PEARL)
 for i in 11:
  var t=i/10.
  var start=x*(.013+.568*t)-Z*(.092+.008*t)+Y*(.02+.021*t)
  var tip=x*(.047+.686*t)+Z*(.159+.063*sin(t*PI))-Y*.021
  _plume(b,start,tip,Y,.049,Y*.029,WHITE,true)

func pose(r,flight,dip):
 r.legs.set_blend_shape_value(0,smoothstep(.09,.77,flight))
 var neck=r.neck
 var head=neck.get_child(0)
 var throat=neck.get_child(1)
 r.torso.rotation.x=-.28*dip
 neck.position=ROOT.rotated(X,r.torso.rotation.x)
 neck.rotation.x=-2.035*dip-TILT*flight
 if r.flight>0. or flight>0.:neck.rotation.y=0.
 head.position=SKULL.lerp(TUCK,flight)
 head.rotation.x=-.064-.574*dip-neck.rotation.x-r.body.rotation.x
 throat.set_blend_shape_value(0,flight)
