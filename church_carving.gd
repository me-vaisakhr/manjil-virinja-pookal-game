extends RefCounted
# Painted wood, in metres from the front of the altar cross. Keep every
# detail in the shared sanctuary surface, including the hair and drapery.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const FLESH=Color("de996d")
const SHADE=Color("ac5d40")
const WALNUT=Color("50281d")
const UMBER=Color("301916")
const IVORY=Color("fff1d5")
const BRASS=Color("e9b24d")
const IRON=Color("45312a")
const KEY=Vector3(-.48,.70,.53)
enum {PLAIN, TORSO, DRAPE, FACE}
var b
var frame:Transform3D

func carve(batch,origin):
 b=batch
 frame=Transform3D(Basis.IDENTITY,origin)
 var smooth=b.anatomical
 b.anatomical=true
 _halo(origin)
 _body()
 for side in [-1.,1.]:
  _arm(side)
  _leg(side)
 _linen()
 # Incline the chin towards the right shoulder and turn the face down.
 frame=Transform3D(Basis(Z,.32)*Basis(Y,-.22)*Basis(X,.36),origin+Vector3(-.058,.485,.245))
 _head()
 b.anatomical=smooth

# Sweep elliptical sections along the centreline. Neighbouring rings share
# vertices and their normals follow the changes in width and curvature.
# Section entries are x, y, z, half-width, depth and optional paint value.
func _form(rows,col:Color,n=10,shape=PLAIN,vertical=false):
 var start=b.vertices.size()
 var points=PackedVector3Array()
 for row in rows:points.append(Vector3(row[0],row[1],row[2]))
 for j in rows.size():
  var row=rows[j]
  var dir=Y if vertical else (points[mini(j+1,rows.size()-1)]-points[maxi(0,j-1)]).normalized()
  var across=Vector3(dir.y,-dir.x,0.).normalized()
  if across.length_squared()<.5:across=X
  var out=across.cross(dir)
  for k in n:
   var a=TAU*k/n
   var u=sin(a)
   var w=cos(a)
   var p=points[j]+across*row[3]*u+out*row[4]*w
   var value=row[5] if row.size()>5 else 1.
   if shape==TORSO and w>0.:
    # The sternum divides the chest. A softer central groove continues
    # down the abdomen where the rib cage narrows into the waist.
    var centre=pow(1.-absf(u),5.)
    var chest=smoothstep(.025,.105,p.y)*(1.-smoothstep(.213,.31,p.y))
    var groove=centre*(1.-smoothstep(.23,.30,p.y))
    var ribs=exp(-pow((p.y-.075+.115*absf(u))/.024,2.))
    p.z+=w*(chest*.024-groove*.016-ribs*.012)
    value*=1.-.16*groove-.23*ribs*w
   elif shape==DRAPE:
    var t=float(j)/(rows.size()-1)
    var fold=sin(8.*a+2.*t+.65*sin(3.*a))+.37*sin(13.*a-3.*t)
    p+=(X*u+Z*w)*fold*(.006+.013*(1.-t))
    p.y+=.055*u+.051*u*u+.012*sin(5.*a)*(1.-t)
    value*=.93+.10*fold
   elif shape==FACE and w>0.:
    var socket=exp(-pow((absf(u)-.41)/.25,2.)-pow((p.y+.006)/.022,2.))
    p.z-=socket*.012
    value*=1.-.24*socket
   b.vertices.append(frame*p)
   b.normals.append(Z)
   b.colors.append(Color(col.r*value,col.g*value,col.b*value))
 for j in rows.size():
  var ring=start+j*n
  for k in n:
   var i=ring+k
   var next=ring+(k+1)%n
   var tangent=b.vertices[next]-b.vertices[ring+posmod(k-1,n)]
   var along=b.vertices[i+n if j+1<rows.size() else i]-b.vertices[i-n if j>0 else i]
   var normal=tangent.cross(along).normalized()
   b.normals[i]=normal
   # Warm highlights and carved recesses remain legible in ambient light
   # when the church switches off its sanctuary lamp during the day.
   var shade=clampf(.80+.39*normal.dot(KEY),.48,1.12)
   var c=b.colors[i]
   b.colors[i]=Color(c.r*shade,c.g*shade,c.b*shade)
   if j>0:
    b.indices.append_array(PackedInt32Array([i-n,i,next-n,next-n,i,next]))
 # Seal the two ends, sharing the rim.
 var last=start+(rows.size()-1)*n
 for k in range(1,n-1):
  b.indices.append_array(PackedInt32Array([start,start+k,start+k+1,last,last+k+1,last+k]))

func _arc(a:Vector3,via:Vector3,end:Vector3,width:float,col:Color,tip=.001,depth=1.,steps=5):
 var rows=[]
 for i in range(steps+1):
  var t=float(i)/steps
  var q=a.bezier_interpolate(a.lerp(via,.85),via,end,t)
  var r=lerpf(width,tip,t)
  rows.append([q.x,q.y,q.z,r,r*depth])
 _form(rows,col,6)

func _dot(at,size,col):
 b.egg(frame*at,size,col,8,5)

func _body():
 _form([[.015,-.415,.14,.167,.099,.72],[.019,-.319,.16,.173,.122,.88],
  [.028,-.246,.167,.150,.118],[.029,-.189,.171,.141,.115],
  [.025,-.147,.177,.143,.120],[.022,-.125,.18,.15,.115,.9],
  [.015,-.082,.18,.166,.122],[.004,-.03,.175,.181,.119],
  [-.003,.023,.169,.197,.124],[-.01,.084,.155,.21,.129],
  [-.012,.145,.148,.218,.126],[-.012,.19,.143,.221,.115],
  [-.009,.241,.138,.216,.093,.96],[-.006,.267,.139,.183,.084,.84],
  [-.005,.294,.157,.102,.065,.65],[-.006,.328,.17,.071,.065,.62],
  [-.013,.411,.19,.074,.063,.72]],FLESH,28,TORSO,true)
 _dot(Vector3(.027,-.211,.286),Vector3(.008,.011,.004),SHADE)
 for s in [-1.,1.]:
  _arc(Vector3(.17*s,.246,.192),Vector3(.102*s,.258,.229),Vector3(.017*s,.219,.25),.009,Color("e4a576"),.003)
  _dot(Vector3(.116*s-.011,.123,.275),Vector3(.012,.009,.004),Color("b57452"))

func _arm(s):
 # Stretch from the deltoid to the wrist with a slight drop at the elbow.
 _form([[.134*s,.215,.128,.066,.065],[.198*s,.234,.135,.089,.096],
  [.244*s,.255,.129,.094,.099],[.302*s,.287,.122,.078,.081],
  [.369*s,.32,.117,.069,.079],[.443*s,.353,.113,.058,.064],
  [.501*s,.386,.103,.048,.05],[.532*s,.403,.099,.051,.052,.95],
  [.588*s,.437,.083,.056,.062],[.657*s,.48,.066,.048,.051],
  [.776*s,.548,.039,.031,.034],[.81*s,.567,.034,.029,.03],
  [.849*s,.59,.032,.045,.026],[.882*s,.61,.031,.048,.025],
  [.9*s,.622,.028,.036,.021]],FLESH,14)
 for finger in 4:
  var turn=.48+.12*(finger-1.5)
  var along=Vector3(s*cos(turn),sin(turn),0)
  var q=Vector3(s*.89,.615,.029)+Vector3(-.47*s,.88,0.)*(finger-1.5)*.021
  var length=[.078,.09,.098,.086][finger]
  _arc(q,q+along*(length*.65)+Z*.018,q+along*length+Z*.005,.012,FLESH,.008,.92,4)
 _arc(Vector3(s*.835,.602,.034),Vector3(s*.835,.651,.058),Vector3(s*.868,.683,.044),.018,FLESH,.010)
 _dot(Vector3(.863*s,.6,.059),Vector3(.015,.015,.009),IRON)

func _leg(s):
 # Both knees project away from the timber. The feet meet on the post,
 # one in front of the other, with the toes extended downward.
 var front=s>0.
 var k=.058+s*.089
 var lift=.035*s
 var heel=Vector3(s*.023-.009,-1.19+lift*.3,.146 if front else .066)
 var foot=heel+Vector3(-.042 if front else -.018,-.143,.089)
 _form([[foot.x,foot.y-.015,foot.z,.049,.029],
  [foot.x,foot.y+.011,foot.z-.004,.055,.038],
  [heel.x-.017,heel.y-.086,heel.z+.045,.044,.044],
  [heel.x-.009,heel.y-.046,heel.z+.016,.04,.054],
  [heel.x,heel.y,heel.z,.039,.046],
  [lerpf(heel.x,k,.18),-1.11,heel.z+.04,.038,.042],
  [lerpf(heel.x,k,.44),-1.019,heel.z+.09,.051,.058],
  [lerpf(heel.x,k,.72),-.929+lift*.4,.212+s*.037,.065,.074],
  [lerpf(heel.x,k,.92),-.863+lift*.7,.267+s*.038,.069,.073],
  [k,-.799+lift,.306+s*.034,.061,.062,.9],
  [k,-.754+lift,.327+s*.034,.069,.074],
  [k,-.71+lift,.325+s*.034,.071,.077],
  [k,-.66+lift,.298+s*.034,.079,.089],
  [.037+.096*s,-.569,.24+.024*s,.091,.101],
  [.022+.092*s,-.438,.151,.095,.106,.68]],FLESH,14,PLAIN,true)
 for i in 5:
  var q=foot+Vector3(s*(i-2)*.019,-.009+.002*i,.003)
  _arc(q,q-Y*.018+Z*.008,q+Vector3(-.008,-.04+i*.004,.016),.013-i*.001,FLESH,.009-i*.0008,1.35,3)
 if front:_dot(foot+Vector3(0,.029,.029),Vector3(.014,.014,.009),IRON)

func _linen():
 # A slanted hem, soft folds across the pelvis and a knotted hanging end.
 _form([[.028,-.604,.226,.228,.134,.81],[.027,-.587,.226,.229,.136],
  [.024,-.536,.204,.221,.153],[.02,-.482,.18,.209,.161],
  [.018,-.427,.168,.201,.156,.88],[.018,-.38,.165,.195,.146],
  [.019,-.329,.162,.186,.135,.87],[.021,-.315,.162,.183,.133]],
  IVORY,36,DRAPE,true)
 for i in 3:
  _arc(Vector3(-.156,-.318-.034*i,.225),Vector3(.01,-.426-.079*i,.37+.023*i),
   Vector3(.195,-.24-.013*i,.236),.027+.006*i,[IVORY,Color("f3dfbf"),IVORY][i],.019,.86,12)
 _form([[.351,-.71,.231,.008,.014],[.306,-.668,.252,.044,.028],
  [.272,-.606,.278,.052,.045],[.279,-.519,.298,.046,.042],
  [.238,-.427,.28,.06,.036],[.21,-.346,.251,.043,.052],
  [.186,-.292,.219,.031,.038]],Color("f5e5c7"),12)
 _arc(Vector3(.191,-.3,.27),Vector3(.322,-.569,.361),Vector3(.342,-.698,.246),.022,IVORY,.005)
 _form([[.158,-.34,.253,.029,.025],[.189,-.297,.243,.065,.071],
  [.198,-.255,.245,.058,.046],[.176,-.229,.223,.029,.024]],IVORY,10)

func _head():
 # Keep the forehead, cheekbones, nose and beard in the bowed head's frame.
 _form([[0,-.127,.04,.042,.043,.82],[0,-.093,.024,.075,.074,.94],
  [0,-.065,.014,.086,.086],[0,-.035,.012,.097,.096],
  [0,-.019,.009,.104,.104],[0,-.005,.008,.105,.106],
  [0,.014,.007,.106,.11],[0,.038,.005,.107,.112],
  [0,.073,.003,.11,.106],[0,.116,.001,.087,.085],[0,.14,0,.043,.05]],
  FLESH,24,FACE,true)
 _form([[0,-.055,.111,.018,.012,.72],[0,-.047,.12,.021,.023],
  [0,-.038,.122,.016,.021],[0,-.01,.11,.012,.014],[0,.023,.102,.017,.014]],
  FLESH,10,PLAIN,true)
 _form([[.005,-.18,.071,.01,.016],[.003,-.165,.068,.044,.031],
  [0,-.14,.062,.066,.049],[0,-.105,.039,.084,.073],
  [0,-.084,.027,.089,.074],[0,-.072,.013,.092,.067]],
  WALNUT,16,PLAIN,true)
 _arc(Vector3(-.031,-.071,.1),Vector3(0,-.077,.117),Vector3(.031,-.071,.1),.005,Color("a45444"),.004)
 _arc(Vector3(-.028,-.072,.104),Vector3(0,-.072,.12),Vector3(.028,-.072,.104),.002,UMBER,.002)
 # The hair falls behind the neck and turns forward beside the cheeks.
 _form([[.015,-.205,-.083,.075,.029],[0,-.125,-.065,.129,.069],
  [0,-.014,-.039,.132,.101],[0,.061,-.02,.131,.11],
  [0,.094,-.009,.121,.122],[0,.132,-.007,.096,.099],
  [0,.16,-.003,.059,.067],[0,.169,0,.019,.026]],UMBER,18,PLAIN,true)
 for s in [-1.,1.]:
  _arc(Vector3(.015*s,.02,.116),Vector3(.048*s,.031,.108),Vector3(.081*s,.008,.078),.005,WALNUT,.002)
  _arc(Vector3(.021*s,-.004,.104),Vector3(.044*s,-.013,.099),Vector3(.073*s,-.003,.084),.006,Color("cd8963"),.004)
  _arc(Vector3(.019*s,-.008,.108),Vector3(.044*s,-.016,.104),Vector3(.073*s,-.005,.088),.002,UMBER,.0014)
  _arc(Vector3(.01*s,-.052,.108),Vector3(.017*s,-.05,.125),Vector3(.023*s,-.047,.108),.004,SHADE)
  _arc(Vector3(.005*s,-.058,.112),Vector3(.037*s,-.056,.11),Vector3(.062*s,-.1,.088),.009,WALNUT,.006,1.18)
  _arc(Vector3(.097*s,-.01,.032),Vector3(.083*s,-.092,.071),Vector3(.018*s,-.16,.085),.014,WALNUT,.018)
  _arc(Vector3(.043*s,-.092,.096),Vector3(.048*s,-.145,.103),Vector3(.01*s,-.174,.094),.008,UMBER)
  _arc(Vector3(.093*s,.07,.04),Vector3(.129*s,-.09,.002),Vector3(.12*s,-.237,-.053),.042,UMBER,.026,1.75)
  _arc(Vector3(.018*s,.127,.068),Vector3(.129*s,.065,.098),Vector3(.106*s,-.076,.052),.034,WALNUT,.017)
  _arc(Vector3(.11*s,.031,.063),Vector3(.1*s,-.121,.032),Vector3(.139*s,-.184,.077),.024,WALNUT,.004)
  _arc(Vector3(.113*s,.044,.08),Vector3(.095*s,-.113,.045),Vector3(.128*s,-.166,.078),.006,Color("884725"))
  _arc(Vector3(.134*s,.037,.014),Vector3(.172*s,-.098,-.036),Vector3(.098*s,-.234,-.013),.018,WALNUT,.002)
  _arc(Vector3(.009*s,.142,.073),Vector3(.089*s,.13,.112),Vector3(.117*s,.025,.071),.012,Color("6b3825"),.004)
 # Two interlaced thorn branches sit just above the brow.
 for s in [-1.,1.]:
  var last
  for i in 25:
   var a=TAU*i/24.
   var v=Vector3(sin(a),0,cos(a))
   var p=v*(.143+.004*s*cos(6.*a))+X*.014*v.x+Y*(.072+.011*s*sin(6.*a)+.007*v.x)
   if i:
    b.rod(frame*last,frame*p,.007,Color("91562b") if s>0. else Color("593316"),-1.,4)
    if s>0. and i%2:
     b.rod(frame*p,frame*(p+v*.023+Y*(.025 if i%4==1 else -.028)+Vector3(v.z,0,-v.x)*.015),.006,Color("ad773e"),.0006,4)
   last=p

func _halo(origin):
 var centre=origin+Vector3(-.053,.501,.036)
 for i in 40:
  var a=TAU*i/40.
  var v=X*cos(a)+Y*sin(a)
  var w=X*cos(a+TAU/40.)+Y*sin(a+TAU/40.)
  b.face(centre+v*.219,centre+v*.235,centre+w*.235,centre+w*.219,BRASS)
  b.face(centre+v*.235,centre+v*.24-Z*.006,centre+w*.24-Z*.006,centre+w*.235,Color("a96528"))
 # Painted inscription on a narrow gilt-edged tablet.
 var p=origin+Vector3(0,1.042,.01)
 b.box(p,Vector3(.5,.196,.057),BRASS)
 b.box(p+Z*.03,Vector3(.464,.166,.011),IVORY)
 for x in [-.153,-.086,-.006,.045,.152]:
  b.box(p+Vector3(x,0,.037),Vector3(.014,.11,.004),UMBER)
  for s in [-1,1]:
   b.box(p+Vector3(x,s*.054,.037),Vector3(.042,.008,.004),UMBER)
 b.box(p+Vector3(-.046,0,.037),Vector3(.013,.134,.004),UMBER,Basis(Z,.64))
 b.box(p+Vector3(.083,-.026,.037),Vector3(.013,.071,.004),UMBER,Basis(Z,.67))
 for i in 6:
  var a=PI*i/6.
  var c=Vector3(.045+.056*sin(a),.027+.027*cos(a),.037)
  var d=Vector3(.045+.056*sin(a+PI/6.),.027+.027*cos(a+PI/6.),.037)
  b.face(p+c-Y*.005,p+d-Y*.005,p+d+Y*.005,p+c+Y*.005,UMBER)
