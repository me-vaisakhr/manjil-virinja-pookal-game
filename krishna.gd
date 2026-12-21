extends RefCounted

# Local +Z faces the worshipper. One shared, opaque mesh for the three shrines.
static var statue:ArrayMesh
const GOLD=Color("df9936")
const EDGE=Color("ffdb76")
const COPPER=Color("995019")
const STONE=Color("435574")
const DARK=Color("161827")
const RED=Color("b6222b")
const CREAM=Color("fff1bc")
const SILK=Color("eea126")
const Y=Vector3.UP
const Z=Vector3.BACK
var b=preload("res://craft.gd").new()

func place(site):
 var node:MeshInstance3D
 if statue==null:
  b.anatomical=true
  _frame()
  _body()
  _face()
  _flute()
  node=b.flush(site)
  statue=node.mesh
 else:
  node=MeshInstance3D.new()
  node.mesh=statue
  site.add_child(node)
 node.name="Krishna"
 node.position=Vector3(0,.75,-.226)
 node.visibility_range_end=46.

# Offset elliptical sections allow the shoulders, waist and drapery to
# follow different curves. Pleats taper down the two folds of the dhoti.
func _form(rows,col,pleats=0.):
 var last=[]
 for row in rows:
  var ring=[]
  for j in 32:
   var a=j*TAU/32.
   var r=1.+pleats*cos(8.*a)
   ring.append(Vector3(row[1]+row[2]*sin(a)*r,row[0],row[3]+row[4]*cos(a)*r))
  if last:
   for j in 32:
    var k=(j+1)%32
    var shade=.5+.5*cos((j+.5)*TAU/32.*8.)
    b.face(last[j],last[k],ring[k],ring[j],col.darkened(pleats*3.*(1.-shade)))
  last=ring

func _frame():
 for row in [[0.,.06,.437,COPPER],[.06,.085,.451,EDGE],[.085,.143,.39,RED],[.143,.165,.414,GOLD]]:
  b.rod(Y*row[0],Y*row[1],row[2],row[3],-1.,32)
 for j in 24:
  var a=j*TAU/24.
  b.egg(Vector3(.379*sin(a),.115,.379*cos(a)),Vector3(.043,.034,.038),GOLD,7,4)
 b.box(Vector3(0,.056,-.074),Vector3(1.13,.112,.18),COPPER)
 b.box(Vector3(0,.138,-.074),Vector3(1.15,.056,.19),GOLD)
 var center=Vector3(0,1.181,-.099)
 for s in [-1,1]:
  var base=Vector3(.495*s,.165,-.099)
  b.rod(base,base+Y*1.016,.03,COPPER)
  for h in [.02,.085,.91,1.]:
   b.rod(base+Y*h,base+Y*(h+.029),.053,GOLD)
 for j in 40:
  var a=PI*j/40.
  var v=Vector3(cos(a),sin(a),0)
  var w=Vector3(cos(a+PI/40.),sin(a+PI/40.),0)
  b.rod(center+v*.495,center+w*.495,.026,GOLD)
  b.rod(center+v*.45,center+w*.45,.009,EDGE)
  if j%2==1:
   b.rod(center+v*.51,center+v*.576,.026,GOLD,.002)
   b.egg(center+v*.493+Z*.025,Vector3.ONE*.016,RED,6,4)

func _body():
 # One heel raised across the weight-bearing ankle.
 for s in [-1,1]:
  var ankle=Vector3(.092,.24,-.005) if s>0 else Vector3(.017,.24,.145)
  var knee=Vector3(.113,.47,-.018) if s>0 else Vector3(.013,.38,.142)
  b.rod(ankle,knee,.037,STONE,.06,14)
  b.egg(ankle+Vector3(.023*s,-.036,.046),Vector3(.061,.039,.105),STONE,14,7)
  b.rod(ankle+Y*.012,ankle+Y*.039,.045,GOLD,-1.,14)
 _form([[.314,.092,.062,-.005,.066],[.47,.115,.085,-.018,.092],[.68,.056,.101,0,.1],[.815,.044,.113,0,.104]],SILK,.083)
 _form([[.318,.017,.063,.145,.069],[.49,-.067,.09,.123,.085],[.646,-.077,.095,.062,.097],[.817,-.05,.106,.003,.105]],SILK,.09)
 for p in [Vector3(.092,.314,-.005),Vector3(.017,.318,.145)]:
  b.rod(p,p+Y*.036,.074,RED,.076,16)
  b.rod(p+Y*.011,p+Y*.023,.077,EDGE,-1.,16)
 _form([[.763,.021,.142,0,.099],[.873,.032,.107,0,.087],[.98,.014,.126,0,.098],[1.096,-.018,.169,0,.105],[1.157,-.023,.17,0,.078],[1.207,-.024,.062,0,.061],[1.265,-.024,.062,0,.06]],STONE)
 _form([[.728,.011,.165,.01,.12],[.792,.023,.157,0,.12],[.831,.03,.134,0,.108]],RED,.045)
 _form([[.793,.023,.165,0,.125],[.827,.03,.15,0,.122]],GOLD)
 b.egg(Vector3(.025,.81,.127),Vector3(.036,.035,.012),EDGE)
 b.egg(Vector3(.025,.81,.138),Vector3(.016,.021,.008),RED)
 for j in 19:
  var t=j/18.*2.-1.
  b.egg(Vector3(-.02+.117*t,1.018+.155*t*t,.112-.063*t*t),Vector3.ONE*.014,EDGE,7,4)
 b.egg(Vector3(-.02,.996,.117),Vector3(.029,.039,.015),GOLD)
 # A continuous jasmine and rose mala, curved around the waist.
 for j in 43:
  var a=PI*j/42.
  var p=Vector3(.187*cos(a)-.02*cos(a*2.),1.166-.466*sin(a),.073+.092*sin(a))
  b.egg(p,Vector3.ONE*.029,[CREAM,CREAM,RED,RED,Color("ffa526"),CREAM,CREAM][j%7],8,5)

func _face():
 var h=Vector3(-.034,1.346,.034)
 b.egg(h-Z*.046,Vector3(.152,.17,.129),DARK,20,10)
 b.egg(h,Vector3(.124,.15,.118),Color("566c8d"),24,16)
 for s in [-1,1]:
  for j in 5:
   b.egg(h+Vector3(.13*s,.057-j*.045,-.016),Vector3(.038,.048,.057),DARK)
  var eye=h+Vector3(.049*s,.002,.109)
  b.egg(eye,Vector3(.032,.014,.006),CREAM,14,6)
  b.egg(eye+Z*.006,Vector3(.012,.014,.004),DARK)
  b.rod(eye+Vector3(-s*.031,.025,.005),eye+Vector3(s*.003,.033,0),.005,DARK)
  b.rod(eye+Vector3(s*.003,.033,0),eye+Vector3(s*.038,.022,-.015),.005,DARK,.002)
  b.egg(h+Vector3(.122*s,-.018,.022),Vector3(.021,.041,.02),STONE)
  b.rod(h+Vector3(.122*s,-.034,.022),h+Vector3(.143*s,-.105,.053),.009,GOLD)
  b.ring(h+Vector3(.143*s,-.131,.053),Vector3.RIGHT,Y,.027,.007,EDGE,12)
  b.egg(h+Vector3(.143*s,-.169,.055),Vector3(.018,.024,.017),GOLD)
  b.rod(h+Vector3(.022*s,.08,.096),h+Vector3(0,.039,.115),.006,CREAM,.004)
 b.egg(h+Vector3(0,-.019,.117),Vector3(.016,.03,.015),Color("637995"))
 b.egg(h+Vector3(0,-.063,.109),Vector3(.031,.008,.008),Color("9d4841"))
 b.egg(h+Vector3(0,.064,.108),Vector3(.006,.016,.006),RED)
 for row in [[.079,.151,.116,.164,GOLD],[.116,.167,.138,.166,EDGE],[.138,.162,.214,.121,GOLD],[.214,.132,.234,.129,EDGE],[.234,.119,.292,.048,GOLD]]:
  b.rod(h+Y*row[0],h+Y*row[2],row[1],row[4],row[3],24)
 for j in range(-4,5):
  var p=h+Vector3(sin(j*.32)*.161,.145,cos(j*.32)*.161)
  b.egg(p,Vector3(.018,.031,.013),COPPER)
  b.egg(p+Z*.009,Vector3(.012,.02,.009),RED if j%2==0 else CREAM)
 b.egg(h+Y*.301,Vector3.ONE*.032,EDGE)
 var tip=h+Vector3(.192,.319,.031)
 b.rod(h+Y*.162,tip,.006,EDGE)
 for row in [[.053,.091,"23634c"],[.038,.054,"50ad84"],[.028,.038,"e8ac34"],[.021,.027,"194a89"]]:
  b.egg(tip,Vector3(row[0],row[1],.012),Color(row[2]),14,7)
  tip.z+=.009

func _finger(root,knuckle,tip,r):
 b.rod(root,knuckle,r,STONE,r*.87)
 b.egg(knuckle,Vector3.ONE*r*.88,STONE,7,4)
 b.rod(knuckle,tip,r*.87,STONE,r*.74)
 b.egg(tip,Vector3.ONE*r*.75,STONE,7,4)

func _flute():
 # The lip hole sits against the lower lip. Angle the free end out
 # from the face so the two forearms can approach from opposite sides.
 var lip=Vector3(-.034,1.279,.156)
 var axis=Vector3(1.,-.113,.32).normalized()
 var front=axis.cross(Y).normalized()
 var up=front.cross(axis)
 b.rod(lip-axis*.071,lip+axis*.497,.013,EDGE,-1.,16)
 for u in [-.068,.071,.285,.422,.477]:
  b.rod(lip+axis*u,lip+axis*(u+.009),.014,COPPER)
 b.egg(lip+up*.012,Vector3(.006,.002,.005),DARK)
 for s in [-1,1]:
  var shoulder=Vector3(-.023+.154*s,1.125,0)
  var elbow=Vector3(-.212,1.025,.211) if s<0 else Vector3(.35,1.052,.114)
  var grip=lip+axis*(.207 if s<0 else .338)
  var palm=grip+front*(-s*.035)-up*.032
  var wrist=palm+axis*(s*.038)-up*.039
  b.egg(shoulder,Vector3.ONE*.062,STONE)
  b.rod(shoulder,elbow,.059,STONE,.04,14)
  b.egg(elbow,Vector3.ONE*.041,STONE)
  b.rod(elbow,wrist,.041,STONE,.026,14)
  b.rod(shoulder.lerp(elbow,.35),shoulder.lerp(elbow,.49),.057,GOLD,.054,12)
  b.rod(elbow.lerp(wrist,.74),elbow.lerp(wrist,.85),.036,EDGE,.035,12)
  b.rod(wrist,palm,.026,STONE,.033,12)
  b.egg(palm,Vector3(.045,.029,.022),STONE,12,6)
  # Thumb braces the underside. Three curved fingers cover tone holes
  # while a relaxed little finger sits outside each set.
  _finger(palm,grip+axis*(s*.024)-up*.029,grip-up*.018,.01)
  for j in 3:
   var hole=grip+axis*((j-1)*.031)
   b.egg(hole+up*.012,Vector3(.006,.002,.005),DARK)
   var lift=.014 if (s>0 and j==1) else 0.
   var base=palm+axis*((j-1)*.025)
   var joint=hole-front*(s*.03)+up*(.024+lift-j*.002)
   _finger(base,joint,hole+up*(.017+lift)+front*.007,.009)
  _finger(palm+axis*(s*.031),grip+axis*(s*.058)-front*(s*.032),grip+axis*(s*.067)-front*(s*.018)+up*.012,.007)
