extends RefCounted
# Local metres. The open front faces +Z. All ornament is batched, including
# the glass, the lamps on the eaves, the paper stars and the altar candles.
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const CREAM=Color("ffecc9")
const LIME=Color("eee2c6")
const STONE=Color("ba9e74")
const PLINTH=Color("686055")
const OAK=Color("693a22")
const TEAK=Color("9d5631")
const DARK=Color("38241c")
const BLUE=Color("284859")
const GOLD=Color("df9c40")
const PINE=Color("165039")
const RED=Color("bc2433")
const LIGHT=Color("ffd976")

static func build(parent:Node3D) -> void:
 var b=Craft.new()
 var trim=Craft.new()
 var fire=Craft.new()
 var inside=Craft.new()
 _nave(b,trim,fire)
 _front(b,trim,fire)
 _sanctuary(inside,fire)
 _festival(trim,fire)
 for group in [[b,"Limewash",135.],[trim,"CarvedTrim",80.],[inside,"Sanctuary",42.],[fire,"StarLanterns",127.]]:
  var mesh=group[0].flush(parent)
  mesh.name=group[1]
  mesh.visibility_range_end=group[2]
  mesh.visibility_range_end_margin=4.
  if group[0]==fire:
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   group[0].material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   group[0].material.emission_enabled=true
   group[0].material.emission=Color.WHITE
   group[0].material.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
   group[0].material.emission_energy_multiplier=.68
 var lamp=OmniLight3D.new()
 lamp.name="SanctuaryLamp"
 lamp.position=Vector3(0,3.52,-4.5)
 lamp.light_color=Color("ffca83")
 lamp.light_energy=2.5
 lamp.omni_range=8.1
 lamp.distance_fade_enabled=true
 lamp.distance_fade_begin=24.
 lamp.distance_fade_length=8.
 parent.add_child(lamp)

static func _v(a):
 return X*cos(a)+Y*sin(a)

# Flat inlaid mouldings, drawn as small strips instead of separate toruses.
static func _rim(b,p,r,w,col,span=TAU,n=28):
 for k in n:
  var a=_v(span*k/n)
  var c=_v(span*(k+1)/n)
  b.face(p+a*r,p+a*(r+w),p+c*(r+w),p+c*r,col)

static func _beam(b,a,c,w,h,col):
 var v=c-a
 b.box((a+c)*.5,Vector3(v.length()+.012,w,h),col,Basis(Z,atan2(v.y,v.x)))

static func _cross(b,p,h,w,col):
 b.box(p,Vector3(w,h,w),col)
 b.box(p+Y*h*.19,Vector3(h*.636,w,w*1.1),col)
 for tip in [Y*h*.5,X*h*.318+Y*h*.19,-X*h*.318+Y*h*.19]:
  b.box(p+tip,Vector3(w*1.28,w*1.28,w*1.28),col,Basis(Z,.7854))

# Polychrome carving on the nave cross, in the same batch as the reredos.
static func _corpus(b,p):
 var skin=Color("c48456")
 var shadow=Color("ac6944")
 var hair=Color("40241c")
 var head=p+Vector3(-.045,.503,.216)
 b.ring(p+Y*.52+Z*.024,X,Y,.24,.016,GOLD)
 b.rod(p+Y*.21+Z*.14,head,.079,shadow)
 b.rod(p-Y*.4+Z*.14,p+Y*.225+Z*.126,.133,skin,.224,14)
 b.egg(p+Y*.21+Z*.122,Vector3(.276,.13,.123),skin,14)
 for side in [-1.,1.]:
  var shoulder=p+Vector3(side*.22,.237,.121)
  var elbow=p+Vector3(side*.523,.402,.084)
  var palm=p+Vector3(side*.875,.625,.029)
  b.egg(shoulder,Vector3(.097,.099,.087),skin)
  b.rod(shoulder,elbow,.093,skin,.054)
  b.egg(elbow,Vector3.ONE*.056,skin)
  b.rod(elbow,palm,.063,skin,.034)
  b.egg(palm,Vector3(.078,.058,.031),skin)
  for j in 4:
   var q=palm+Vector3(side*.04,.016*j-.026,.008)
   b.rod(q,q+Vector3(side*.067,.039,.002),.011,skin,.008,5)
  b.egg(palm+Z*.033,Vector3.ONE*.013,DARK)
  var knee=p+Vector3(.052+side*.086,-.81+side*.027,.293)
  var ankle=p+Vector3(side*.024,-1.246,.082+side*.04)
  b.rod(p+Vector3(side*.093,-.42,.146),knee,.106,skin,.072)
  b.egg(knee,Vector3(.073,.086,.069),skin)
  b.rod(knee,ankle,.075,skin,.039)
  b.rod(ankle,ankle+Vector3(-.034,-.148,.077),.046,skin,.052)
 b.rod(p-Y*.586+Z*.193,p-Y*.325+Z*.137,.231,LIME,.162,14)
 b.rod(p+Vector3(-.16,-.34,.216),p+Vector3(.17,-.48,.28),.053,CREAM,.074)
 b.rod(p+Vector3(.153,-.435,.266),p+Vector3(.256,-.726,.23),.068,CREAM,.027)
 b.egg(head-Z*.061,Vector3(.157,.194,.137),hair,14,8)
 b.egg(head-Y*.091+Z*.047,Vector3(.106,.122,.103),hair,12,7)
 b.egg(head,Vector3(.121,.149,.139),skin,14,8)
 for side in [-1.,1.]:
  b.egg(head+X*side*.123-Y*.065,Vector3(.041,.169,.074),hair)
  var eye=head+Vector3(.043*side,-.036,.128)
  b.rod(eye-X*.023,eye+X*.023+Y*.006*side,.007,hair)
 b.egg(head+Vector3(0,-.061,.132),Vector3(.019,.035,.025),shadow)
 b.ring(head+Y*.059,X,Z,.149,.015,OAK)
 for j in 14:
  var d=X.rotated(Y,j*TAU/14.)
  b.rod(head+d*.15+Y*.06,head+d*.177+Y*(.092 if j%2 else .034),.011,DARK,0.,5)

# A pointed pane, amber border, carved central mullion and crossed lead.
static func _window(b,t,g,p,right,w,h):
 var facing=right.cross(Y)
 var rot=Basis(right,Y,facing)
 var radius=w*.5
 var middle=h-radius*1.42
 var base=p+facing*.012
 for layer in 3:
  var length=radius+[.168,.09,0.][layer]
  var anchor=base+facing*.012*layer
  var shade=[CREAM,DARK,BLUE][layer]
  var tip=anchor+Y*(middle+1.42*length)
  for side in [-1.,1.]:
   var edge=anchor+right*side*length
   b.face(anchor,edge,edge+Y*middle,anchor+Y*middle,shade)
   var shoulder=edge+Y*middle
   var bend=shoulder-right*side*length*.26+Y*length*.765
   b.face(anchor+Y*middle,shoulder,bend,tip,shade)
 base+=facing*.044
 for row in 4:
  for col in 2:
   var a=base+right*((col-1.)*radius+.051)+Y*(.055+row*middle*.25)
   var u=right*(radius-.102)
   var v=Y*(middle*.25-.094)
   var hue=[Color("df5b34"),Color("3eb0b0"),Color("cb3451"),Color("547ed5")][(col+row)%4]
   g.face(a,a+u,a+u+v,a+v,hue)
   var c=a+.5*(u+v)+facing*.013
   g.face(c-v*.34,c+u*.37,c+v*.34,c-u*.37,LIGHT)
 var q=base+Y*middle
 for side in [-1.,1.]:
  g.face(q+right*side*.05,q+right*side*radius*.92,q+right*side*radius*.64+Y*radius*.69,q+Y*radius*1.27,Color("e8802e"))
 t.box(base+Y*h*.39+facing*.02,Vector3(.053,h*.8,.056),GOLD,rot)
 t.box(p-Y*.075,Vector3(w+.55,.162,.38),CREAM,rot)
 t.box(p-Y*.183,Vector3(w+.38,.056,.31),STONE,rot)
 for side in [-1.,1.]:
  t.box(p+right*side*(radius+.14)+Y*middle*.5,Vector3(.081,middle,.23),STONE,rot)
  t.box(p+right*side*(radius+.14)+Y*middle,Vector3(.17,.147,.25),CREAM,rot)

static func _nave(b,t,g):
 b.box(Vector3(0,-.083,-1.13),Vector3(11.55,.258,13.37),PLINTH)
 b.box(Vector3(0,2.79,-7.31),Vector3(11.36,5.6,.28),LIME)
 for side in [-1.,1.]:
  var x=side*5.55
  b.box(Vector3(x,2.76,-1.12),Vector3(.30,5.52,12.68),LIME)
  b.box(Vector3(x,.32,-1.12),Vector3(.41,.64,12.69),PLINTH)
  b.box(Vector3(x,.688,-1.12),Vector3(.46,.116,12.69),STONE)
  for k in 4:
   var z=-5.85+2.35*k
   _window(b,t,g,Vector3(5.71*side,1.36,z),-Z*side,1.01,3.1)
   _window(b,t,g,Vector3(5.39*side,1.36,z),Z*side,1.01,3.1)
   b.box(Vector3(5.77*side,2.77,z+1.18),Vector3(.31,5.47,.32),CREAM)
   b.box(Vector3(5.77*side,.47,z+1.18),Vector3(.57,.89,.55),STONE)
  # Course lines, tile ridges and timber bargeboards on the long roof.
  var peak=Y*8.22
  var eave=Vector3(side*6.38,5.24,0)
  b.face(peak-Z*7.91,eave-Z*7.91,eave+Z*5.07,peak+Z*5.07,Color("a64c30"))
  b.face(peak-Z*7.45,eave-Z*7.45,Vector3(0,5.24,-7.45),peak-Z*7.45,LIME)
  b.box(eave-Z*1.42,Vector3(.114,.216,12.99),DARK)
  for k in 23:
   var edge=peak.lerp(eave,(k+1)/23.)
   var upper=peak.lerp(eave,(k+.83)/23.)
   t.face(edge-Z*7.91+Y*.009,edge+Z*5.05+Y*.009,upper+Z*5.05+Y*.009,upper-Z*7.91+Y*.009,Color("73331f"))
  for i in 63:
   var a=Z*(-7.83+.206*i)
   var ds=Z*.029
   var line=peak+a
   var end=eave+a
   t.face(line-ds,line+Y*.043,end+Y*.043,end-ds,Color("cd7141"))
   t.face(line+ds,line+Y*.043,end+Y*.043,end+ds,Color("8f3f2b"))
  for k in 5:
   var at=Z*(-6.69+2.34*k)
   _beam(b,peak+at-Y*.102,eave+at-Y*.102,.208,.212,OAK)
   _beam(t,at+Vector3(5.45*side,4.47,0),at+eave-Y*.115,.109,.13,TEAK)
   b.box(Vector3(0,5.29,at.z),Vector3(5.53,.15,.133),OAK)
 b.rod(Vector3(0,8.22,-7.96),Vector3(0,8.22,5.05),.121,Color("b95730"))

static func _tower(b,t,g,x):
 var c=Vector3(x,0,4.23)
 b.box(c+Y*3.88,Vector3(2.54,7.78,2.60),LIME)
 b.box(c+Y*.315,Vector3(2.685,.63,2.74),PLINTH)
 for row in [[.69,.117,2.74,STONE],[4.49,.18,2.74,CREAM],[4.67,.081,2.86,STONE],[7.64,.17,2.74,STONE],[7.81,.18,2.89,CREAM],[7.95,.133,2.74,GOLD],[10.18,.18,2.43,STONE],[10.31,.151,2.61,CREAM],[10.445,.146,2.7,OAK]]:
  b.box(c+Y*row[0],Vector3(row[2],row[1],row[2]),row[3])
 for i in [-1.,1.]:
  var pilaster=c+X*(i*1.04)+Z*1.341
  t.box(pilaster+Y*3.97,Vector3(.248,7.16,.193),CREAM)
  for y in [.91,4.24,4.95,7.45]:
   t.box(pilaster+Y*y,Vector3(.383,.223,.296),STONE)
  for j in [-1.,1.]:
   var foot=c+X*.869*i+Z*.869*j
   b.rod(foot+Y*7.97,foot+Y*10.14,.192,CREAM,.142,10)
   t.box(foot+Y*8.09,Vector3(.44,.202,.44),STONE)
   t.box(foot+Y*9.972,Vector3(.46,.245,.46),CREAM)
 _window(b,t,g,c+Y*1.24+Z*1.306,X,1.09,2.73)
 _window(b,t,g,c+Y*5.11+Z*1.306,X,.93,2.03)
 var side=signf(x)
 _window(b,t,g,c+X*side*1.281+Y*1.24,-Z*side,1.11,2.73)
 _window(b,t,g,c+X*side*1.281+Y*5.11,-Z*side,.93,2.03)
 for j in [-1.,1.]:
  _rim(b,c+Y*9.168+Z*(.93*j),.722,.224,CREAM,PI,15)
  _rim(t,c+Y*9.168+Z*(.945*j),.723,.058,GOLD,PI,15)
 # Flared bronze bell under an octagonal tiled cap.
 b.box(c+Y*9.86,Vector3(1.81,.173,.231),DARK)
 b.rod(c+Y*9.22,c+Y*9.89,.052,DARK)
 for datum in [[9.52,9.33,.165,.306],[9.33,8.94,.307,.396],[8.94,8.76,.397,.57],[8.76,8.71,.584,.584]]:
  b.rod(c+Y*datum[0],c+Y*datum[1],datum[2],GOLD,datum[3],16)
 b.rod(c+Y*8.57,c+Y*8.75,.089,DARK)
 b.rod(c+Y*10.49,c+Y*10.97,1.84,Color("ad4f2a"),1.122,8)
 b.rod(c+Y*10.964,c+Y*12.964,1.123,Color("983926"),.075,8)
 for i in 8:
  var r=X*cos(TAU*i/8.)+Z*sin(TAU*i/8.)
  _beam_cap(t,c,r)
 b.rod(c+Y*12.94,c+Y*13.13,.103,GOLD,.139)
 _cross(b,c+Y*13.62,1.06,.102,GOLD)
 _cross(g,c+Y*13.62+Z*.064,1.02,.041,LIGHT)

static func _beam_cap(t,c,r):
 t.rod(c+Y*10.51+r*1.82,c+Y*11.01+r*1.096,.033,TEAK,-1.,5)
 t.rod(c+Y*10.98+r*1.11,c+Y*12.96+r*.071,.037,Color("d68041"),-1.,5)

static func _rose(b,t,g,p):
 # Radial stone tracery surrounds roundels of ruby, cobalt and amber.
 _rim(b,p,.0,1.227,BLUE,TAU,48)
 _rim(b,p+Z*.011,1.155,.224,CREAM,TAU,48)
 _rim(t,p+Z*.026,1.175,.054,GOLD,TAU,48)
 _rim(t,p+Z*.032,1.358,.084,STONE,TAU,48)
 for i in 12:
  var a=TAU*i/12.
  var inner=_v(a)
  var wide=_v(a+PI*.5)
  var q=p+Z*.047
  var h=Color("3b89cf") if i%2 else Color("d94039")
  var lower=q+inner*.341
  var upper=q+inner*1.131
  var middle=q+inner*.795
  g.face(lower,middle-wide*.162,upper,middle+wide*.162,h)
  g.face(lower+inner*.12,middle-wide*.072+Z*.012,upper-inner*.146,middle+wide*.072+Z*.012,LIGHT)
  _beam(t,q+_v(a+.24)*.316,q+_v(a+.24)*1.161,.051,.05,CREAM)
 _rim(t,p+Z*.047,.267,.084,GOLD,TAU,24)
 _rim(g,p+Z*.081,0.,.268,LIGHT,TAU,24)
 _cross(t,p+Z*.113,.414,.065,RED)

static func _front(b,t,g):
 for side in [-1.,1.]:
  _tower(b,t,g,side*4.72)
  b.box(Vector3(side*2.5,2.46,5.12),Vector3(2.1,4.92,.395),LIME)
  b.box(Vector3(side*2.5,.286,5.12),Vector3(2.1,.572,.431),PLINTH)
  # Main pilaster with fluted engaged shafts and projecting capitals.
  var p=Vector3(side*3.044,0,5.356)
  b.box(p+Y*4.18,Vector3(.538,8.36,.287),CREAM)
  for v in [[.51,1.02,.72,STONE],[1.073,.153,.83,CREAM],[4.72,.23,.742,STONE],[5.033,.126,.685,CREAM],[7.456,.27,.784,STONE],[7.695,.115,.82,CREAM],[8.229,.233,.93,CREAM]]:
   t.box(p+Y*v[0],Vector3(v[2],v[1],.436),v[3])
  for j in [-1.,1.]:
   t.rod(p+X*j*.122+Z*.126+Y*1.09,p+X*j*.122+Z*.126+Y*7.43,.12,LIME,.102,8)
  var cusp=p+Y*8.28
  b.rod(cusp,cusp+Y*.63,.314,STONE,.066)
  b.egg(cusp+Y*.719,Vector3.ONE*.135,GOLD,8,4)
  _window(b,t,g,Vector3(2.23*side,1.17,5.336),X,.621,2.48)
  _window(b,t,g,Vector3(2.24*side,5.494,5.336),X,.49,1.678)
  # Open folding teak leaves sit against the inside face of the doorway.
  var leaf=Vector3(1.428*side,1.597,4.337)
  b.box(leaf,Vector3(.112,3.1,1.329),DARK)
  for k in 3:
   for j in [-1.,1.]:
    var panel=leaf+Y*.946*(k-1)+Z*.308*j
    t.box(panel,Vector3(.138,.832,.514),TEAK)
    t.box(panel,Vector3(.163,.707,.419),OAK)
  t.rod(leaf-X*.09*side-Z*.473-Y*.21,leaf-X*.09*side-Z*.473+Y*.2,.042,GOLD)
  var door=X*(side*1.518)+Z*5.365
  b.box(door+Y*1.64,Vector3(.16,3.28,.263),DARK)
  t.box(door+X*(side*.119)+Y*1.638,Vector3(.092,3.276,.207),STONE)
  t.box(door+Y*3.212,Vector3(.41,.162,.387),CREAM)
 # Extrados of the arch closes the space above the curved doorway.
 var centre=Vector3(0,3.25,5.32)
 for i in 24:
  var a=centre+_v(i*PI/24.)*1.45
  var d=centre+_v((i+1)*PI/24.)*1.45
  var u=Vector3(a.x,4.92,a.z)
  var v=Vector3(d.x,4.92,d.z)
  var depth=Z*.397
  b.face(a,u,v,d,LIME)
  b.face(a-depth,d-depth,v-depth,u-depth,LIME)
  b.face(a,d,d-depth,a-depth,OAK)
 _rim(b,centre+Z*.018,1.45,.135,DARK,PI,24)
 _rim(t,centre+Z*.03,1.585,.127,STONE,PI,24)
 _rim(t,centre+Z*.04,1.56,.043,GOLD,PI,24)
 b.box(Vector3(0,6.385,5.12),Vector3(7.06,2.95,.394),LIME)
 for row in [[5.07,.123,6.77,.54,STONE],[5.188,.112,6.89,.62,CREAM],[7.98,.26,6.854,.56,STONE],[8.147,.142,6.986,.669,CREAM]]:
  b.box(Vector3(0,row[0],5.129),Vector3(row[2],row[1],row[3]),row[4])
 _rose(b,t,g,Vector3(0,6.599,5.34))
 # Stepped, whitewashed gable with curved shoulders above the nave.
 for side in [-1.,1.]:
  var last=Vector3(side*3.257,8.187,5.32)
  for i in range(1,17):
   var u=i/16.
   var p=Vector3(side*3.257*(1.-u),8.187+2.06*smoothstep(0.,.81,u)+1.086*maxf(0.,(u-.73)/.27),5.32)
   var a=Vector3(last.x,8.132,5.32)
   var c=Vector3(p.x,8.132,5.32)
   var d=Z*.392
   b.face(a,c,p,last,LIME)
   b.face(c-d,a-d,last-d,p-d,LIME)
   _beam(b,p-Z*.127,last-Z*.127,.209,.59,CREAM)
   _beam(t,p-Y*.17+Z*.04,last-Y*.17+Z*.04,.063,.093,STONE)
   last=p
  _rim(t,Vector3(side*1.372,8.713,5.356),.142,.057,GOLD)
  t.box(Vector3(side*.861,9.31,5.356),Vector3(.152,1.451,.116),CREAM)
 _window(b,t,g,Vector3(0,8.588,5.35),X,.755,1.769)
 b.box(Vector3(0,11.30,5.12),Vector3(.76,.311,.69),CREAM)
 b.box(Vector3(0,11.49,5.12),Vector3(.921,.143,.782),GOLD)
 _cross(b,Vector3(0,12.588,5.12),2.134,.196,DARK)
 _cross(g,Vector3(0,12.588,5.234),2.09,.108,LIGHT)

static func _sanctuary(t,g):
 # Red oxide aisle with brass edge strips and a row of timber kneelers.
 t.box(Vector3(0,.05,.56),Vector3(2.316,.008,9.483),Color("942732"))
 for side in [-1.,1.]:
  for j in [1.026,1.083]:
   t.box(Vector3(side*j,.057,.562),Vector3(.026,.004,9.469),GOLD)
  for k in 6:
   var p=Vector3(2.705*side,0,-2.7+1.15*k)
   t.box(p+Y*.436,Vector3(2.77,.088,.402),TEAK)
   t.box(p+Y*.783+Z*.226,Vector3(2.77,.242,.071),OAK)
   t.box(p+Y*.901+Z*.225,Vector3(2.77,.058,.102),TEAK)
   t.box(p+Y*.159-Z*.235,Vector3(2.59,.069,.087),OAK)
   for s in [-1.,1.]:
    t.box(p+X*s*1.286+Y*.241,Vector3(.123,.447,.481),OAK)
    t.box(p+X*s*1.286+Y*.601+Z*.209,Vector3(.119,.625,.119),OAK)
 t.box(Vector3(0,.084,-5.721),Vector3(10.69,.168,3.051),STONE)
 t.box(Vector3(0,.203,-5.94),Vector3(10.69,.078,2.575),CREAM)
 t.box(Vector3(0,.74,-5.403),Vector3(2.73,1.01,.821),OAK)
 t.box(Vector3(0,1.27,-5.403),Vector3(3.094,.133,1.03),CREAM)
 t.box(Vector3(0,.997,-4.944),Vector3(2.822,.562,.064),LIME)
 t.box(Vector3(0,.94,-4.897),Vector3(.518,.77,.042),RED)
 _cross(t,Vector3(0,.94,-4.854),.435,.054,GOLD)
 var p=Vector3(0,3.086,-7.041)
 t.box(p,Vector3(3.23,5.73,.135),DARK)
 t.box(p+Z*.075,Vector3(2.95,5.59,.064),Color("84223b"))
 for i in 36:
  var r=_v(TAU*i/36.)
  _beam(t,p+Z*.152+r*.546+Y*.431,p+Z*.152+r*(1.106+(i%2)*.23)+Y*.431,.034,.04,GOLD)
 _rim(t,p+Y*.431+Z*.187,.57,.087,GOLD)
 _cross(t,p+Z*.21,3.33,.244,OAK)
 _corpus(t,p+Z*.35)
 for side in [-1.,1.]:
  for k in 2:
   var pos=Vector3(side*(1.75+.57*k),.232,-6.77)
   t.rod(pos,pos+Y*5.142,.227,CREAM,.19,12)
   for y in [.12,.39,4.722,4.988]:
    t.rod(pos+Y*y,pos+Y*(y+.126),.292,GOLD,.301,12)
  for k in 3:
   var base=Vector3(side*(1.719+.264*k),.232,-5.43)
   var h=1.074+.285*k
   t.rod(base,base+Y*.121,.137,GOLD,.069)
   t.rod(base+Y*.12,base+Y*h,.048,GOLD)
   t.rod(base+Y*h,base+Y*(h+.134),.048,GOLD,.128)
   t.rod(base+Y*(h+.134),base+Y*(h+.466),.051,CREAM)
   g.egg(base+Y*(h+.534),Vector3(.034,.082,.034),LIGHT,6,4)
  for j in 3:
   var q=Vector3(side*3.542,2.823,-4.58+j*3.265)
   t.rod(q+Y*.41,q+Y*2.803,.016,DARK)
   t.rod(q+Y*.285,q+Y*.483,.244,GOLD,.057,12)
   g.egg(q+Y*.125,Vector3(.149,.227,.149),Color("ffe1a1"),12,6)
   t.rod(q-Y*.16,q-Y*.077,.063,GOLD,.137,12)

# Folded paper lanterns. The crease reflects differently on either side.
static func _star(t,g,p,r,hue):
 var tip=p+Z*r*.258
 for k in 5:
  var a=PI*.5+k*TAU/5.
  var nose=p+_v(a)*r
  for side in [-1.,1.]:
   var corner=p+_v(a+side*PI*.2)*r*.425
   var tint=hue if side>0 else hue.lerp(Color("ff9f29"),.57)
   g.face(tip,nose,corner,tip,tint)
   t.face(p-Z*r*.229,corner,nose,p-Z*r*.229,RED)
   var inset=tip.lerp(corner,.75)
   t.face(tip.lerp(nose,.87)+Z*.006,inset+Z*.006,corner+Z*.006,corner+Z*.006,RED)
   for j in 2:
    var point=tip.lerp(nose,.27+.227*j)+_v(a+PI*.5)*side*r*.057+Z*.018
    t.face(point+Y*r*.03,point+X*r*.03,point-Y*r*.03,point-X*r*.03,RED)
 g.egg(tip+Z*.03,Vector3.ONE*.088*r,Color("fff9db"),8,4)

static func _bulb(g,p,r,col):
 # A short octahedron reads as a bulb from the square and from the lane.
 for j in 4:
  var lo=p+(_v(j*PI*.5)*r)
  var hi=p+(_v((j+1)*PI*.5)*r)
  g.face(lo,p+Z*r,hi,p-Z*r,col)

static func _wreath(t,g,p,r):
 for j in 22:
  var a=TAU*j/22.
  var c=p+_v(a)*r
  var pos=p+_v(a+TAU/22.)*r
  t.rod(c,pos,.192*r,PINE,.229*r,5)
  var sprig=c+Z*.101*r
  for side in [-1.,1.]:
   var dest=sprig+_v(a+PI*.5+side*.594)*r*.424
   var q=_v(a)*r*.112
   t.face(sprig,(sprig+dest)*.5+q,dest,(sprig+dest)*.5-q,Color("297346") if j%2 else Color("175a3b"))
  _bulb(g,c+Z*r*.23,r*.049,LIGHT)
  if j%2==0:t.egg(c+Z*r*.196,Vector3.ONE*.135*r,RED,6,4)
 var q=p-Y*r+Z*r*.276
 for side in [-1.,1.]:
  var c=q+X*side*r*.43
  t.face(q,c+Y*r*.276,c-Y*r*.213,q,RED)
  var end=q+X*side*r*.36-Y*r*.56
  t.face(q,q+X*side*r*.213,end+X*side*r*.186,end,Color("ad1932"))
 t.egg(q+Z*r*.041,Vector3.ONE*r*.168,RED,8,4)

static func _strand(t,g,start,end,sag,n,foliage):
 var prev=start
 for j in n+1:
  var u=float(j)/n
  var p=start.lerp(end,u)-Y*(sag*4.*u*(1.-u))
  if j>0:
   var col=(PINE if j%2 else Color("236640")) if foliage else DARK
   t.rod(prev,p,.067 if foliage else .012,col,-1.,5)
  var light=(LIGHT if j%5!=1 else Color("ff742b")) if foliage else Color("ffe298")
  _bulb(g,p+Z*(.084 if foliage else .024),.049,light)
  if foliage and j%4==1:
   var q=p-Y*.139
   t.egg(q,Vector3.ONE*.091,GOLD if j%8==1 else RED,6,4)
  prev=p

static func _festival(t,g):
 # Strings accentuate the two bell lofts, gable and arch at dusk.
 for s in [-1.,1.]:
  var x=4.72*s
  var front=Vector3(x,4.67,5.815)
  _strand(t,g,Vector3(0,5.362,5.827),front,.58,19,true)
  _strand(t,g,Vector3(0,11.39,5.54),Vector3(x,7.98,5.694),.97,22,false)
  for side in [-1.,1.]:
   var foot=X*(x+side*1.164)+Z*5.778
   _strand(t,g,foot+Y*.652,foot+Y*7.86,.0,29,false)
   _strand(t,g,foot+Y*10.52,X*x+Z*4.39+Y*12.965,0.,12,false)
  _strand(t,g,X*(x-1.35)+Y*10.414+Z*5.657,X*(x+1.35)+Y*10.414+Z*5.657,.18,11,false)
  t.rod(front,front-Y*.51,.016,DARK,-1.,5)
  _star(t,g,front-Y*.911,.626,Color("fc6452"))
  _wreath(t,g,Vector3(x,6.04,5.729),.581)
  # Veranda garlands follow the tiled eave back around the sides.
  for j in 3:
   var a=Vector3(6.36*s,5.222,2.737-j*3.508)
   _strand(t,g,a,a-Z*3.508,.514,14,false)
 t.rod(Vector3(0,5.442,5.8),Vector3(0,4.429,5.8),.013,DARK)
 _star(t,g,Vector3(0,4.491,5.836),.913,Color("ffe290"))
 for j in 25:
  var a=PI*j/24.
  _bulb(g,Vector3(0,3.25,5.483)+_v(a)*1.611,.043,LIGHT)
