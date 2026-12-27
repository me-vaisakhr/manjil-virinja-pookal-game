extends RefCounted
# Coordinates are in the resting frame, with the bill facing -Z. The two
# halves of each contour meet at the throat and nape, including the head.
const X=Vector3.RIGHT
const U=Vector3.UP
const F=Vector3.FORWARD
const CROW=0
const MYNA=1
const DOVE=3
const KOEL=4
const INK=Color("101622")
const GOLD=Color("ffbd25")
const BILL=[Color("272932"),GOLD,Color.WHITE,Color("3e393c"),Color("c6ceab")]
const FOOT=[Color("3b3640"),Color("df9223"),Color.WHITE,Color("c24d56"),Color("465168")]
const TAIL=[Vector3(0,-.095,.288),Vector3(0,-.068,.238),Vector3.ZERO,Vector3(0,-.12,.256),Vector3(0,-.119,.403)]
const EYE=[Vector3(.044,.138,-.15),Vector3(.043,.142,-.15),Vector3.ZERO,Vector3(.039,.165,-.154),Vector3(.039,.118,-.151)]
const TIP=[Vector3(0,.115,-.269),Vector3(0,.121,-.237),Vector3.ZERO,Vector3(0,.145,-.226),Vector3(0,.097,-.231)]
const SPAN=[.352,.293,0.,.375,.36]
# Height, keel, back, half breadth, ventral and dorsal colour. A shallower
# keel, a different neck set and a longer back separate the corvid/cuckoo.
const PIGEON=[
 [-.096,-.029,-.022,.004,"b6b4b1","a7a9ae"],
 [-.09,-.082,.041,.033,"c1c1bc","a8a7ac"],
 [-.074,-.117,.116,.052,"dce0da","94949a"],
 [-.048,-.143,.143,.067,"e0e5e1","97a2b1"],
 [-.018,-.157,.140,.076,"dce1df","909ba8"],
 [.012,-.166,.119,.079,"cdd2d2","acb7c6"],
 [.037,-.17,.078,.076,"b2b7c0","b7c6d6"],
 [.051,-.171,.046,.072,"806384","a1adba"],
 [.067,-.17,.006,.063,"76517e","8090a1"],
 [.082,-.17,-.034,.055,"4c5675","536a79"],
 [.099,-.17,-.063,.049,"286d68","415c6a"],
 [.119,-.172,-.082,.043,"237d73","536573"],
 [.135,-.18,-.09,.041,"445e68","5e6979"],
 [.15,-.188,-.094,.042,"525c69","657283"],
 [.167,-.189,-.097,.041,"5b6471","737f8e"],
 [.184,-.184,-.104,.036,"6a7581","7b8793"],
 [.198,-.173,-.114,.028,"76808e","818c9a"],
 [.207,-.159,-.125,.017,"838d99","8896a4"],
 [.21,-.144,-.141,.002,"8894a0","8e99a2"]]
const HOUSE_CROW=[
 [-.067,-.051,-.044,.004,"31333b","2c303b"],
 [-.059,-.094,.048,.041,"464553","272934"],
 [-.04,-.121,.108,.056,"62616c","222736"],
 [-.007,-.142,.148,.069,"777581","252936"],
 [.022,-.152,.127,.071,"888692","30333e"],
 [.047,-.154,.073,.066,"878591","393949"],
 [.065,-.156,.026,.062,"45434e","777582"],
 [.081,-.162,-.02,.056,"232431","878492"],
 [.101,-.171,-.053,.052,"191e29","74717f"],
 [.119,-.181,-.069,.048,"161924","464754"],
 [.14,-.184,-.079,.046,"1d2028","202636"],
 [.162,-.175,-.088,.041,"242838","2a313e"],
 [.178,-.158,-.101,.029,"32343c","313741"],
 [.186,-.139,-.119,.011,"383746","3b4150"],
 [.187,-.132,-.129,.002,"383746","3b4150"]]
const COMMON_MYNA=[
 [-.077,-.038,-.032,.003,"ece6d6","ddd8c6"],
 [-.069,-.084,.06,.033,"9e795f","efe7dd"],
 [-.052,-.106,.107,.052,"956746","f5edda"],
 [-.031,-.128,.126,.063,"936144","84543a"],
 [.002,-.144,.118,.072,"925e40","835439"],
 [.034,-.151,.076,.067,"754731","784c37"],
 [.056,-.159,.026,.061,"493434","724831"],
 [.077,-.161,-.013,.053,"25202a","63402e"],
 [.098,-.165,-.058,.049,"1c1a21","3a2726"],
 [.118,-.176,-.078,.046,"1b1a20","26222c"],
 [.14,-.183,-.082,.046,"1c1d26","252633"],
 [.156,-.179,-.088,.044,"25242c","292a38"],
 [.172,-.167,-.097,.034,"292731","31323f"],
 [.183,-.149,-.113,.019,"302f3d","373846"],
 [.187,-.134,-.132,.002,"313644","3b3a45"]]
const ASIAN_KOEL=[
 [-.076,-.018,-.014,.003,"222437","202338"],
 [-.066,-.077,.077,.036,"222635","202437"],
 [-.047,-.108,.128,.054,"202538","1a1d2a"],
 [-.014,-.138,.163,.065,"272c40","1d2439"],
 [.016,-.152,.127,.066,"2b344b","252c40"],
 [.041,-.158,.073,.063,"273144","283149"],
 [.063,-.158,.008,.055,"212a3c","29364e"],
 [.083,-.164,-.047,.045,"202738","232e44"],
 [.098,-.175,-.078,.042,"212639","263049"],
 [.118,-.182,-.088,.041,"1c2131","252e43"],
 [.136,-.177,-.094,.038,"242d40","2c3850"],
 [.153,-.161,-.105,.027,"30384d","34405a"],
 [.161,-.144,-.121,.012,"303952","394565"],
 [.163,-.136,-.134,.001,"3a465b","424c64"]]
const PROFILES=[HOUSE_CROW,COMMON_MYNA,[],PIGEON,ASIAN_KOEL]
var templates={}
var b=preload("res://craft.gd").new()

func _vertex(p,n,c):
 b.vertices.append(p)
 b.normals.append(n)
 b.colors.append(c)

func _quad(a,bb,c,d,reverse=false):
 if reverse:b.indices.append_array(PackedInt32Array([a,bb,c,a,c,d]))
 else:b.indices.append_array(PackedInt32Array([a,c,bb,a,d,c]))

func _contour(row,t):
 return Vector3(row[3]*sin(t),row[0],lerpf(row[1],row[2],.5-.5*cos(t)))

func _body(kind):
 var rows=PROFILES[kind]
 const N=28
 for j in rows.size():
  var row=rows[j]
  for a in N:
   var t=TAU*a/N
   var p=_contour(row,t)
   var along=_contour(rows[mini(j+1,rows.size()-1)],t)-_contour(rows[maxi(j-1,0)],t)
   var normal=along.cross(_contour(row,t+.02)-_contour(row,t-.02)).normalized()
   var color=Color(row[4]).lerp(Color(row[5]),smoothstep(.14,.84,.5-.5*cos(t)))
   if kind==DOVE:
    var patch=exp(-pow((p.y-.103)/.028,2.))*pow(absf(sin(t)),3.)
    color=color.lerp(Color("1e997f"),.83*patch)
    color=color.lerp(Color("955493"),.51*exp(-pow((p.y-.069)/.017,2.))*sin(t)*sin(t))
   _vertex(p,normal,color)
   if j:
    var k=N*j+a
    var l=N*j+(a+1)%N
    _quad(k-N,k,l,l-N)

# Concentric rings lie on the side of the head instead of projecting spheres.
func _eye(kind,side):
 var p=EYE[kind]
 p.x*=side
 var iris=[Color("563b30"),Color("a16a35"),Color.WHITE,Color("eb6927"),Color("ce251c")][kind]
 var n=Vector3(side,.068,-.216).normalized()
 var h=n.cross(U).normalized()
 var r=[.0098,.0095,0.,.0091,.010][kind]
 var rim=[Color("36333b"),GOLD,Color.WHITE,Color("be9b8f"),Color("632126")][kind]
 var rings=[[1.21,-.003,rim.darkened(.45)],[1.08,.0001,rim],[.91,.001,rim],[.81,.00135,INK],[.739,.0016,iris],[.52,.0021,iris.lightened(.065)],[.44,.0023,INK],[.025,.0026,Color("080a10")]]
 const N=18
 var start=b.vertices.size()
 for j in rings.size():
  for a in N:
   var angle=TAU*a/N
   var dir=U*cos(angle)+h*sin(angle)
   _vertex(p+dir*r*rings[j][0]+n*(rings[j][1]+.002), (n+.27*rings[j][0]*dir).normalized(),rings[j][2])
   if j:
    var k=start+j*N+a
    var l=start+j*N+(a+1)%N
    _quad(k-N,l-N,l,k)
 b.egg(p+n*.0046+U*.0023+F*.0019,Vector3.ONE*.00136,Color("f5fbff"),7,4)
 if kind==MYNA:
  # Bare postorbital skin, tapering into a point behind the eye.
  var points=[[-.013,-.003],[-.005,-.010],[.009,-.015],[.024,-.012],[.037,.002],[.025,.002],[.029,.012],[.012,.015],[-.006,.01]]
  var start_patch=b.vertices.size()
  for q in points:
   var y=p.y+q[1]
   var z=p.z+q[0]
   _vertex(Vector3((_half_width(kind,y,z)+.0017)*side,y,z),n,GOLD)
  _vertex(Vector3(.048*side,p.y,p.z+.007),n,GOLD)
  for j in points.size():
   b.indices.append_array(PackedInt32Array([start_patch+j,start_patch+(j+1)%points.size(),start_patch+points.size()]))

func _bill(kind):
 var tip=TIP[kind]
 var base=Vector3(0,EYE[kind].y-.004,[-.167,-.165,0.,-.176,-.167][kind])
 var depth=[.021,.014,0.,.012,.015][kind]
 var arch=[.010,.0035,0.,.006,.0055][kind]
 var tone=BILL[kind]
 const N=14
 for jaw in [1.,-1.]:
  var first=b.vertices.size()
  for j in 10:
   var t=j/9.
   var center=base.lerp(tip,t)
   center.y+=arch*sin(t*PI)+jaw*.00025
   var breadth=depth*(1.-t)*(.93+.12*sin(t*PI))+.00065
   var high=depth*(1.-pow(t,2.))*(.85 if jaw>0. else .44)+.00044
   for i in N:
    var theta=i*TAU/N
    var co=cos(theta)
    var point=center+X*breadth*sin(theta)+U*jaw*high*maxf(-.03,co)
    var hue=tone.lerp(Color("211b1d"),.48 if co<.16 else 0.)
    if kind==KOEL or kind==MYNA:hue=hue.lerp(Color("98683c"),.43*pow(t,5.))
    _vertex(point,Vector3(sin(theta),jaw*co,-.19).normalized(),hue)
    if j:
     var k=first+j*N+i
     var l=first+j*N+(i+1)%N
     _quad(k-N,k,l,l-N,jaw>0.)
 for side in [-1.,1.]:
  var point=base.lerp(tip,.415)
  if kind==DOVE:
   point+=X*side*.004+U*.0105
   b.egg(point,Vector3(.0063,.0055,.0095),Color("efe3c9"),11,6)
   b.egg(point+X*side*.0056+F*.004,Vector3(.0009,.0014,.0032),Color("7c6556"),7,4)
  else:
   point+=X*side*depth*.56+U*(arch+.24*depth)
   b.egg(point,Vector3(.0015,.0015,.0036),tone.darkened(.76),8,4)

# A curved pennant with a slightly raised shaft, rounded terminal vane and
# darker overlap. Share the same structure for the tail and flight feathers.
func _vane(a,z,width,across,normal,c,tip_color):
 var offset=b.vertices.size()
 var v=across.normalized()*width
 var h=normal.normalized()
 var radius=[.36,.89,1.,.8,.56,.045]
 var fractions=[0.,.25,.64,.895,.978,1.]
 for i in fractions.size():
  var t=fractions[i]
  var base=a.lerp(z,t)+h*width*.36*sin(PI*t)
  var hue=c.lerp(tip_color,smoothstep(.63,.92,t))
  for s in [-1.,0.,1.]:
   var p=base+v*s*radius[i]+h*(.15*width*radius[i]*(1.-absf(s)))
   var edge=.075 if s<0. else (.19 if s>0. else .0)
   _vertex(p,(h+across*s*.21).normalized(),hue.darkened(edge))
   if i and s>-1.:
    var k=b.vertices.size()-1
    _quad(k-4,k-3,k,k-1)

func _tail(kind):
 var col=[Color("253043"),Color("412f2f"),INK,Color("777f8d"),Color("25324c")][kind]
 var end=TAIL[kind]
 var tip=Color("32313b") if kind!=MYNA else Color("f6f2e1")
 var root=Vector3(0,-.017,.066)
 var along=(end-root).normalized()
 var up=along.cross(X).normalized()
 # A shallow, closed fan keeps the overlapping feathers continuous in profile.
 var first=b.vertices.size()
 const N=16
 for j in 8:
  var t=[0.,.19,.48,.65,.81,.9,.95,1.][j]
  var h=lerpf(.019,.002,pow(t,1.25))
  var w=lerpf(.042,.052,t)-.026*pow(t,11.)
  for i in N:
   var angle=i*TAU/N
   var x=sin(angle)
   var y=cos(angle)
   var base=root.lerp(end,t)-along*(.067 if kind==KOEL else .018)*x*x*t
   var color=col.lerp(tip,smoothstep(.69,.93,t)).darkened(.08*(i%2))
   _vertex(base+up*(h*y-.006*x*x)+X*x*w,(X*x*.53+up*y).normalized(),color)
   if j:
    var k=first+j*N+i
    var l=first+j*N+(i+1)%N
    _quad(k-N,k,l,l-N)
 for j in range(-4,5):
  var t=j*.25
  var a=root+X*.037*t+up*(.018-.012*t*t)
  var z=end+X*.048*t+up*(.001-.005*t*t)-along*(.067 if kind==KOEL else .018)*t*t
  _vane(a,z,.009,X,up,col,tip)

# Interpolate the elliptical cross section at the actual surface position.
# Wing bars and the myna's mask must lie over the skin even at the shoulder.
static func _half_width(kind,y,z):
 var rows=PROFILES[kind]
 for i in range(1,rows.size()):
  var hi=rows[i]
  if hi[0]<y:continue
  var lo=rows[i-1]
  var t=clampf(inverse_lerp(lo[0],hi[0],y),0.,1.)
  var f=lerpf(lo[1],hi[1],t)
  var back=lerpf(lo[2],hi[2],t)
  var radial=2.*(z-f)/(back-f)-1.
  return lerpf(lo[3],hi[3],t)*sqrt(maxf(0.,1.-radial*radial))
 return 0.

static func _cover_point(kind,s,u,v):
 var pigeon=kind==DOVE
 var r=sin(PI*u)
 var length=.255 if pigeon else (.224 if kind==MYNA else .26)
 var z=-.09+length*u
 var top=(.071 if pigeon else .064)-.119*u+.033*r
 var bottom=(-.059 if pigeon else -.04)-.013*u-.025*r
 var lift=pow(maxf(0.,r),.38)
 var y=lerpf(top,bottom,.5+(v-.5)*lift)
 var arch=1.-pow(v*2.-1.,2.)
 var outer=.057+.033*lift-.047*pow(u,1.9)-.017*(1.-arch)*lift
 if not pigeon:outer-=.005
 var inner=_half_width(kind,y,z)+.002+.009*arch*lift
 var width=.5*(inner+outer+sqrt(pow(inner-outer,2.)+.000045))
 return Vector3(s*width,y,z)

func _folded(kind,s):
 var col=[Color("273048"),Color("75452d"),INK,Color("e4e9ed"),Color("26304a")][kind]
 var deep=[Color("151e2f"),Color("292330"),INK,Color("555c6a"),Color("1a2134")][kind]
 # Layer the long, narrow primaries under the shorter coverts.
 for i in 7:
  var t=i/6.
  var a=_cover_point(kind,s,.33,.22+.52*t)-X*s*.004
  var z=Vector3(s*(.024+.023*t),-.066-.014*t,.224-.098*t)
  if kind==MYNA:z+=F*.028
  _vane(a,z,.011,Vector3(.17*s,-.83,-.36),Vector3(s,.40,.0),deep.lightened(.10*t),deep)
 const ROWS=15
 const STEPS=32
 var first=b.vertices.size()
 for i in range(ROWS+1):
  var v=i/float(ROWS)
  var seam=.007*sin(v*PI*7.)+.009*(i%2)
  for j in range(STEPS+1):
   var t=float(j)/STEPS
   var u=t-(.207*v+.014*sin(v*PI)-seam)*smoothstep(0.,.5,t)*(1.-smoothstep(.81,1.,t))
   var p=_cover_point(kind,s,u,v)
   var normal=Vector3(s,(.5-v)*2.6,(u-.48)*1.27).normalized()
   var hue=col.lerp(deep,.16*v+.11*u+.60*smoothstep(.72,1.,u))
   if kind==DOVE:
    if j in [18,19,20,24,25,26]:hue=Color("202535").lerp(Color("343a46"),v)
    elif j in [17,23]:hue=hue.darkened(.18)
   elif kind==MYNA:
    if t>.54 or v>.69:hue=deep.lerp(col,.2)
    if t>.535 and t<.74 and v>.25 and v<.66:hue=Color("f8f3e5")
   # Shallow scalloped rows across the folded coverts.
   var sweep=fposmod(t*6.5+v*.5+.17*sin(v*TAU*3.),1.)
   hue=hue.darkened(.055*pow(sweep,4.)+.035*(i%2))
   _vertex(p,normal,hue)
   var k=b.vertices.size()-1
   if i and j:_quad(k-STEPS-2,k-STEPS-1,k,k-1,s<0.)
 # Roll the edge underneath so the wing has volume from the front and rear.
 for row in [0,ROWS]:
  var begin=first+row*(STEPS+1)
  for j in range(STEPS+1):
   var at=begin+j
   var p=b.vertices[at]
   _vertex(Vector3(p.x*.37,p.y+(-.031 if row==0 else .026),p.z-.013),b.normals[at],b.colors[at].darkened(.07))
   var k=b.vertices.size()-1
   if j:_quad(at-1,at,k,k-1,(s<0.)!=(row==0))

func _wing(kind,side):
 var span=SPAN[kind]
 var arm=Vector3(side,0,0)
 var tone=[Color("242b3e"),Color("48312d"),INK,Color("a5b2c0"),Color("252d46")][kind]
 var dark=Color("303747") if kind==DOVE else Color("141b2a")
 # Cambered arm, wrist and hand. Secondary feathers round out the trailing
 # edge. The outer primaries separate near the tip of the hand.
 for i in 16:
  var t=i/15.
  var primary=smoothstep(.48,1.,t)
  var a=arm*span*(.015+.609*t)+F*(.039+.034*sin(PI*t))-.029*U*t
  var extent=lerpf(.086,.71,smoothstep(.0,.76,t))+.285*primary
  var z=arm*span*extent+Vector3(0,-.015-.043*t*t,.157-.128*primary-.018*t)
  if kind==CROW or kind==KOEL:z.y-=.026*primary
  var base=tone.lerp(dark,t*.38)
  if kind==MYNA and t>.45:base=Color("f9f6e9")
  var across=Vector3(side*(1.-.84*primary),0.,-.6-.53*primary).normalized()
  _vane(a,z,.021 if i<10 else .017,across,U,base,dark)
 var first=b.vertices.size()
 for i in 15:
  var t=i/14.
  for j in 9:
   var v=j/8.
   var p=arm*(span*(.767*t-.085))+F*(.086+.047*sin(t*PI)-(.192-.089*t)*v)
   p.y=.012*sin(PI*v)-.026*t*t
   var hue=tone.lerp(dark,.22*v)
   if kind==DOVE and j in [4,6]:hue=dark
   if kind==MYNA and t>.6 and j>4:hue=Color("e6e3db")
   _vertex(p,Vector3(.16*side*t,1.,(v-.5)*.42).normalized(),hue)
   var k=b.vertices.size()-1
   if i and j:_quad(k-10,k-9,k,k-1,side>0.)

func _legs(kind):
 var skin=FOOT[kind]
 for side in [-1.,1.]:
  var foot=Vector3(.028*side,-.143,.004+side*.009)
  var hock=Vector3(.032*side,-.09,.034+side*.005)
  var knee=Vector3(.034*side,-.022,-.018)
  b.rod(knee,hock,.015,skin,.0063,8)
  b.rod(hock,foot,.006,skin,.005,8)
  b.egg(hock,Vector3.ONE*.00655,skin.lightened(.09),8,4)
  for i in 4:
   var t=(i+1.)/5.
   var joint=hock.lerp(foot,t)
   b.rod(joint,joint+U*.0016,.0059,skin.darkened(.17),.0056,6)
  for j in [-1.,0.,1.,2.]:
   var toe=Vector3(.023*j,.0,-.056+.018*absf(j)) if j!=2. else Vector3(-.009*side,0,.031)
   var end=foot+toe
   var knuckle=foot+toe*.52+U*.002
   b.rod(foot,knuckle,.0044,skin,.0032,6)
   b.rod(knuckle,end,.0032,skin.lightened(.07),.0024,6)
   b.rod(end,end+toe.normalized()*.007-U*.0038,.0025,Color("393235"),.0004,6)

# One torso surface. Vertex weights give the head a separate line of sight
# while the neck deforms continuously into the chest. Flight keeps the same
# binding and replaces the folded wing coverts with the two moving fans.
func _torso_mesh(kind,upper,flight_end,folded):
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 var length=b.vertices.size() if folded else flight_end
 var count=b.indices.size() if folded else upper
 data[Mesh.ARRAY_VERTEX]=b.vertices.slice(0,length)
 data[Mesh.ARRAY_NORMAL]=b.normals.slice(0,length)
 data[Mesh.ARRAY_COLOR]=b.colors.slice(0,length)
 data[Mesh.ARRAY_INDEX]=b.indices.slice(0,count)
 var bones=PackedInt32Array()
 var weights=PackedFloat32Array()
 bones.resize(length*4)
 weights.resize(length*4)
 for i in length:
  var p=b.vertices[i]
  var amount=smoothstep(.052,EYE[kind].y-.018,p.y)*smoothstep(.018,.091,-p.z) if i<flight_end else 0.
  bones[i*4+1]=1
  weights[i*4]=1.-amount
  weights[i*4+1]=amount
 data[Mesh.ARRAY_BONES]=bones
 data[Mesh.ARRAY_WEIGHTS]=weights
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.surface_set_material(0,b.material)
 return mesh

func _compile(kind):
 b.anatomical=true
 _body(kind)
 _bill(kind)
 for s in [-1.,1.]:_eye(kind,s)
 _tail(kind)
 var upper=b.indices.size()
 var end=b.vertices.size()
 var open=_torso_mesh(kind,upper,end,false)
 for s in [-1.,1.]:_folded(kind,s)
 var folded=_torso_mesh(kind,upper,end,true)
 b.vertices.clear()
 b.colors.clear()
 b.indices.clear()
 b.normals.clear()
 var parts=[]
 var temp=Node3D.new()
 _legs(kind)
 parts.append(b.flush(temp).mesh)
 for s in [-1.,1.]:
  _wing(kind,s)
  parts.append(preload("res://flight_feathers.gd").joint(b.flush(temp).mesh,SPAN[kind],s))
 temp.free()
 return [folded,open,parts[0],parts[1],parts[2]]

func _attach(parent,mesh):
 var n=MeshInstance3D.new()
 n.mesh=mesh
 parent.add_child(n)
 return n

func make(u,kind):
 if not templates.has(kind):templates[kind]=_compile(kind)
 var meshes=templates[kind]
 var torso=_attach(u,meshes[0])
 var skeleton=Skeleton3D.new()
 skeleton.name="HeadTurn"
 skeleton.add_bone("Chest")
 skeleton.add_bone("Head")
 torso.add_child(skeleton)
 torso.skin=skeleton.create_skin_from_rest_transforms()
 torso.skeleton=NodePath("HeadTurn")
 torso.custom_aabb=AABB(Vector3(-.17,-.14,-.36),Vector3(.34,.44,.81))
 var legs=_attach(u,meshes[2])
 var wings=[]
 for i in 2:
  var w=_attach(u,meshes[3+i])
  w.position=X*(i*2.-1.)*.05+U*.05
  w.hide()
  wings.append(w)
 return {"torso":torso,"legs":legs,"wings":wings,"gaze":skeleton,"neck":null}

func pose(r,t,dip,fly):
 var k=r.kind
 var t0=t*(1.45 if k==DOVE else 1.19)+r.phase
 var watch=(1.-dip)*(1.-fly)
 var look=clampf(2.4*sin(t0)+.32*sin(t0*3.8),-1.,1.)
 var yaw=(.35*look+.11*sin(2.3*t0))*watch
 var pitch=(.048*sin(t0*3.2)-.042)*watch-.52*dip+.41*fly
 var pivot=Vector3(0.,EYE[k].y-.047,-.109)
 var basis=Basis.from_euler(Vector3(pitch,yaw,.052*watch*sin(1.64*t0)))
 var bob=(.009*sin(3.4*t0)*watch if k==DOVE else .0)
 var offset=F*(bob+.03*fly+.028*dip)-U*(.049*dip+.024*fly)
 r.gaze.set_bone_pose(1,Transform3D(basis,pivot-basis*pivot+offset))
 var body=templates[k][int(fly>.18)]
 if r.torso.mesh!=body:r.torso.mesh=body
 # Calibrate the final head-down angle for this bill length. A crow
 # reaches the earth sooner than a pigeon. Keep the toes planted.
 var nod=Basis(X,-.52)
 var reach=pivot+nod*(TIP[k]-pivot)+F*.028-U*.049
 var bow=asin(-.146/reach.length())-atan2(reach.y,-reach.z)
 r.torso.rotation.x=bow*dip-.40*fly+.017*watch*sin(t0*2.2)
 r.legs.scale.y=1.-.44*fly
