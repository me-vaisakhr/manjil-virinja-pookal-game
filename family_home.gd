extends RefCounted
# All marks are in the house frame. Only final poses lift the pelvis onto
# furniture. The walking solver always gets a point on the floor.
const Craft=preload("res://craft.gd")
const Rooms=preload("res://house_rooms.gd")
const Nuance=preload("res://nuance.gd")
const Portrait=preload("res://portrait.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const MAT=.368
const STEEL=Color("bac3bc")
const LEAF=Color("65943d")
const RICE=Color("fff5db")
const INDIGO=Color("285977")
const PASTIMES=["","Reading the paper","Reading a book","Drinking tea","Fanning"]
var meshes={}

static func station(h,slot:int,task:String)->Vector3:
 var side=1. if slot%2 else -1.
 match task:
  "Sleeping":
   if slot<2:return Vector3(-h.k*2.14,.35,-1.93 if slot==0 else -.98)
   return Vector3(side*.67,.35,-.91)
  "Resting","Studying":
   if slot<2:return Vector3(side*.54,.35,-2.09)
   # Sit at the back corners of the reed mat looking towards the
   # veranda. Keep the cross-hall corridor and both door handles clear.
   return Vector3(side*.96,.35,-1.32)
 return Vector3(side*.475,.35,-1.73 if slot<2 else -.21)

# One batched mesh for each kind of prop, shared across homes. The food
# and books are set out only once their owner has reached the mat.
static func _leaf(b):
 var p=Vector3(0.,0.,-.537)
 b.box(p,Vector3(.446,.006,.279),LEAF)
 b.box(p+U*.004,Vector3(.452,.005,.011),Color("b3c85a"))
 for side in [-1.,1.]:
  for j in range(-3,4):
   b.box(p+Vector3(.054*j,.004,.07*side),Vector3(.004,.002,.126),LEAF.lightened(.16),Basis(U,.24*side))
 b.egg(p+U*.028,Vector3(.098,.043,.082),RICE,9,4)
 b.egg(p+U*.056,Vector3(.065,.021,.051),Color("d78c32"),8,3)
 b.egg(p+Vector3(-.151,.02,-.072),Vector3(.046,.029,.038),Color("c95529"),7,3)
 b.egg(p+Vector3(-.071,.02,-.103),Vector3(.052,.027,.028),Color("93ab4d"),7,3)
 b.rod(p+Vector3(.141,.007,.024),p+Vector3(.141,.016,.024),.062,Color("ecc36d"),.066,9)
 var cup=p+X*.289-Z*.078
 b.rod(cup,cup+U*.13,.04,STEEL,.051,9)
 b.rod(cup+U*.13,cup+U*.132,.044,Color("536f71"),.044,9)

static func _curry(b):
 b.rod(Vector3.ZERO,U*.137,.104,Rooms.CLAY,.164,12)
 b.rod(U*.137,U*.159,.17,Rooms.DARK,.171,12)
 b.rod(U*.159,U*.162,.149,Color("ad6327"),.15,12)
 b.rod(U*.158,U*.323+X*.179,.011,Rooms.COIR)
 b.egg(U*.166+X*.024,Vector3(.038,.009,.046),Rooms.TEAK,6,3)
 var jug=-Z*.265
 b.rod(jug,jug+U*.173,.069,Rooms.BRASS,.088,10)
 b.rod(jug+U*.173,jug+U*.207,.088,Rooms.BRASS,.058,10)
 b.rod(jug+U*.207,jug+U*.24,.058,Rooms.BRASS,.068,10)
 b.rod(jug+U*.24,jug+U*.242,.06,Rooms.DARK,.06,10)

static func _mat(b):
 b.box(Vector3.ZERO,Vector3(.682,.016,2.017),Rooms.COIR)
 for x in range(-5,6):
  b.box(X*.059*x+U*.009,Vector3(.014,.003,2.012),Rooms.COIR.darkened(.15))
 for j in [-1.,1.]:
  for d in [.91,.945]:
   b.box(Z*(j*d)+U*.012,Vector3(.681,.005,.019),INDIGO)
 b.egg(-Z*.718+U*.063,Vector3(.247,.068,.168),Rooms.MILK,9,5)

static func _book(b):
 var p=Vector3(0.,.247,-.358)
 # The board sits across the knees. The child's right hand works down
 # the lines, the left hand keeps the page flat.
 b.box(p,Vector3(.537,.019,.315),Rooms.TEAK)
 b.box(p+U*.014,Vector3(.413,.008,.264),INDIGO)
 b.box(p+U*.026,Vector3(.403,.016,.251),RICE)
 b.box(p+U*.035,Vector3(.006,.002,.251),Color("ceae84"))
 for j in range(-3,4):
  for side in [-1.,1.]:
   b.box(p+Vector3(side*.104,.035,j*.03),Vector3(.159,.002,.003),Color("a8bfbd"))
  b.box(p+Vector3(.093,.036,j*.03-.005),Vector3(.118,.002,.004),Color("3b555d"))

static func _reading(b,paper):
 # A folded broadsheet and a small cloth-bound storybook both open
 # towards the reader. Use a printed masthead and columns on the back.
 var w=.272 if paper else .164
 var height=.365 if paper else .216
 var thick=.005 if paper else .018
 var ink=Color("4c5251")
 var cover=Color("9b3d2d")
 for side in [-1.,1.]:
  var axis=Basis(U,-side*(.25 if paper else .45))
  var p=axis.x*(side*w*.5)
  b.box(p,Vector3(w,height,thick),Color("e0d7bc") if paper else RICE,axis)
  var front=p-axis.z*(thick*.5+.002)
  if not paper:
   b.box(front,Vector3(w+.005,height+.012,.005),cover,axis)
   for y in [-.086,.086]:
    b.box(front+U*y-axis.z*.003,Vector3(.143,.006,.002),Rooms.BRASS,axis)
   b.box(front-axis.z*.004,Vector3(.079,.079,.002),Rooms.BRASS,axis*Basis(Z,PI*.25))
  for face in ([-1.,1.] if paper else [1.]):
   var sheet=p+axis.z*face*(thick*.5+.001)
   b.box(sheet+U*height*.39,Vector3(w*.82,height*.072,.002),cover if paper else INDIGO,axis)
   for j in 9:
    var row=sheet+U*height*(.285-.083*j)
    if paper:
     if j==0:b.box(row-U*.031-axis.x*.06,Vector3(.105,.071,.002),INDIGO,axis)
     if j>=3:b.box(row-axis.x*.06,Vector3(.1,.004,.002),ink,axis)
     b.box(row+axis.x*.06,Vector3(.104,.004,.002),ink,axis)
    else:b.box(row,Vector3(.126,.003,.002),ink,axis)

static func _palm_fan(b):
 # A woven palm-leaf visari, edged with a narrow red binding.
 b.rod(-U*.091,U*.22,.012,Rooms.COIR,.008,7)
 var base=U*.084
 var prev=base
 for i in 11:
  var angle=(i-5)*.141
  var tip=base+Vector3(sin(angle),cos(angle),0.)*(.253-.0021*(i-5)*(i-5))
  if i>0:
   b.face(base,prev,tip,base,Color("d2ae6e") if i%2 else Color("efd38b"))
   b.rod(prev,tip,.006,Color("a04d2e"),.006,5)
  b.rod(base,tip,.003,Rooms.COIR,.003,5)
  prev=tip

func _piece(g,h,kind,slot):
 var key=kind+str(slot)
 if not h.has("home_props"):h.home_props={}
 if h.home_props.has(key):return h.home_props[key]
 var node
 if meshes.has(kind):
  node=MeshInstance3D.new()
  node.mesh=meshes[kind]
  g.add_child(node)
 else:
  var b=Craft.new()
  match kind:
   "Curry":_curry(b)
   "Leaf":_leaf(b)
   "Mat":_mat(b)
   "Book":_book(b)
   "Reading the paper","Reading a book":_reading(b,kind=="Reading the paper")
   "Fanning":_palm_fan(b)
   "Drinking tea":
    b.rod(-U*.069,U*.057,.038,STEEL,.051,12)
    b.rod(U*.054,U*.062,.054,Rooms.MILK,.053,12)
    b.rod(U*.062,U*.063,.048,Color("995632"),.048,12)
   "Pencil":
    b.rod(U*.011,U*.175,.008,Color("ec9e32"),.008,6)
    b.rod(Vector3.ZERO,U*.011,.002,Rooms.DARK,.008,6)
  node=b.flush(g)
  meshes[kind]=node.mesh
 node.name="Family "+key
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 h.home_props[key]=node
 return node

static func clear(h):
 for node in h.get("home_props",{}).values():node.queue_free()
 h.erase("home_props")
 h.erase("home_layout")

static func _frame(h,a):
 var root=station(h,a.slot,a.task)
 root.y=MAT
 var yaw=PI if a.slot<2 or a.task!="Eating" else 0.
 return h.frame*Transform3D(Basis(U,yaw).scaled(Vector3.ONE*a.m.root.scale.y),root)

func props(g,h,meal:bool,sleeping:bool):
 var layout=0
 for a in h.family:
  if not a.m or not a.queue.is_empty():continue
  if meal and a.task=="Eating":layout|=1<<a.slot
  elif sleeping and a.task=="Sleeping" and a.slot>=2:layout|=16<<a.slot
  elif a.task=="Studying":layout|=256<<a.slot
  elif a.task=="Resting":layout|=PASTIMES.find(a.get("pastime",""))<<(12+a.slot*3)
 if layout==h.get("home_layout",0):return
 h.home_layout=layout
 if h.has("home_props"):
  for node in h.home_props.values():node.hide()
 if layout&15:
  var curry=_piece(g,h,"Curry",0)
  curry.transform=h.frame*Transform3D(Basis.IDENTITY,Vector3(0.,MAT,-.955))
  curry.show()
 for a in h.family:
  var slot=a.slot
  if layout&(1<<slot):
   var leaf=_piece(g,h,"Leaf",slot)
   leaf.transform=_frame(h,a)
   leaf.show()
  elif layout&(16<<slot):
   var mat=_piece(g,h,"Mat",slot)
   mat.transform=h.frame*Transform3D(Basis.IDENTITY,Vector3(station(h,slot,a.task).x,MAT+.011,-1.13))
   mat.show()
  elif layout&(256<<slot):
   var book=_piece(g,h,"Book",slot)
   book.transform=_frame(h,a)
   book.show()
   var pencil=_piece(g,h,"Pencil",slot)
   pencil.transform=book.transform.translated_local(Vector3(-.103,.286,-.36))
   pencil.show()
  elif layout&(7<<(12+slot*3)):
   _piece(g,h,a.pastime,slot).show()

# Place the crossed shins in two slightly staggered rows. Work in the
# root basis so that leaning forward to pick up rice cannot move the knees.
static func _fold(m,lean):
 m.body.rotation=Vector3(lean,0.,0.)
 m.body.position=U*.13-m.body.basis*U*.79
 for i in 2:
  var side=2.*i-1.
  var thigh=Basis(Quaternion(Vector3.DOWN,Vector3(side*.268,.02,-.232).normalized()))
  var calf=Basis(Quaternion(Vector3.DOWN,Vector3(-side*.316,-.055,-.062-.125*i).normalized()))
  m.legs[i].basis=m.body.basis.transposed()*thigh
  m.knees[i].basis=thigh.transposed()*calf
  m.feet[i].basis=calf.transposed()*Basis(U,side*1.3)*Basis(X,.15)

static func _eat(g,m,t):
 var cycle=fposmod(t*.274,1.)
 var lift=smoothstep(.21,.42,cycle)-smoothstep(.54,.82,cycle)
 m.food_lift=lift
 var glance=smoothstep(.55,.73,cycle)-smoothstep(.78,.99,cycle)
 _fold(m,lerpf(-.686,-.207,maxf(lift,glance)))
 m.head.rotation=Vector3(-.23+.255*glance,.29*glance*sin(t*.63),0.)
 var food=Vector3(-.046+.025*sin(8.*t),.067,-.522+.018*cos(8.*t))
 var mouth=m.head.to_global(Vector3(-.033,.069,-.163))
 g.reach_hand(m,0,m.root.to_global(food).lerp(mouth,lift))
 g.reach_hand(m,1,m.root.to_global(Vector3(.288,.237,-.204)))

static func _study(g,h,a,t):
 var m=a.m
 _fold(m,-.342+.034*sin(t*2.))
 var row=fposmod(t*.543,7.)
 var write=fposmod(row,1.)
 var tip=Vector3(-.166+.136*smoothstep(.03,.86,write),.286,-.448+floorf(row)*.03)
 tip.y+=.021*smoothstep(.8,.94,write)
 var pen=Basis(X,.37+.086*sin(t*17.))*Basis(Z,.58)
 var pencil=_piece_key(h,a.slot)
 if pencil:pencil.transform=m.root.transform*Transform3D(pen,tip)
 m.head.rotation=Vector3(-.58,.14-.18*write,0.)
 g.reach_hand(m,0,m.root.to_global(tip+pen.y*.055))
 g.reach_hand(m,1,m.root.to_global(Vector3(.154,.316,-.357)))

static func _piece_key(h,slot):
 if not h.has("home_props"):return null
 return h.home_props.get("Pencil"+str(slot))

func _pastime(g,h,a,dt,t):
 var m=a.m
 var kind=a.get("pastime","")
 if kind=="":return
 var occupied=a.greet>0. or a.has("exchange")
 m.pause_rest=move_toward(m.get("pause_rest",0.),float(occupied),dt*2.65)
 var free=1.-smoothstep(0.,1.,m.pause_rest)
 var prop=_piece(g,h,kind,a.slot)
 var pose=Transform3D.IDENTITY
 if kind=="Drinking tea":
  var phase=fposmod(t*.105,1.)
  var sip=(smoothstep(.22,.37,phase)-smoothstep(.49,.65,phase))*free
  var tip=(smoothstep(.37,.43,phase)-smoothstep(.44,.49,phase))*free
  m.head.rotation=Vector3(-.091+.214*tip,.147*sin(t*.71)*(1.-sip),0.)
  var lips=m.root.to_local(m.head.to_global(Vector3(-.016,.069,-.164)))
  pose.basis=Basis(X,.76*tip)
  pose.origin=Vector3(-.192,.351+.009*cos(t*2.),-.321).lerp(lips-pose.basis*Vector3(0.,.062,.045),sip)
  g.reach_hand(m,0,m.root.to_global(pose.origin-X*.041))
 elif kind=="Fanning":
  var beat=sin(t*7.7)*free
  pose.basis=Basis(U,-.58)*Basis(X,-.34+.63*beat)*Basis(Z,-.25)
  pose.origin=Vector3(-.306,.329+.154*free+.018*beat,-.325-.054*beat)
  g.reach_hand(m,0,m.root.to_global(pose.origin))
 else:
  var paper=kind=="Reading the paper"
  var glance=smoothstep(.73,.92,sin(t*.68))
  var read=free*(1.-glance)
  var scan=sin(t*1.93)
  m.head.rotation=Vector3(-.088-.421*read,lerpf(.25*sin(t*.51),.134*scan,read),0.)
  pose.basis=Basis(X,-.96+.441*read)*Basis(Z,.034*scan)
  pose.origin=Vector3(0.,.367+.155*read+.006*sin(t*2.),-.455 if paper else -.397)
  for i in 2:
   var grip=Vector3((i*2.-1.)*(.218 if paper else .124),-.046,.058)
   g.reach_hand(m,i,m.root.to_global(pose*grip))
 prop.transform=m.root.transform*pose

const Sleep=preload("res://family_sleep.gd")

static func sleep_task(a,task,snap,clock):
 return Sleep.task(a,task,snap,clock)

static func _sleep(g,h,a,dt,t):
 Sleep.resident(g,h,a,dt,t)

func pose(g,h,a,dt,clock):
 var m=a.m
 var t=clock*(.94+.024*(m.profile.seed%7))+a.slot*1.27+h.index*.631
 if a.task=="Sleeping":
  _sleep(g,h,a,dt,t)
 else:
  m.root.transform=_frame(h,a)
  m.pedestrian=true
  g.pose(m,dt,0.,2)
  if a.task=="Resting" and a.slot<2:
   m.root.position=h.frame*Vector3(a.p.x,.84,-2.342)
   m.head.rotation=Vector3(-.08,.196*sin(t*.74),0.)
   g.rest_lap(m)
  elif a.task=="Studying":_study(g,h,a,t)
  elif a.task=="Eating":_eat(g,m,t)
  else:
   _fold(m,-.108)
   m.head.rotation=Vector3(-.1,.28*sin(t*.61),0.)
   for i in 2:g.reach_hand(m,i,m.root.to_global(Vector3((2*i-1)*.287,.245,-.193)))
  if a.task=="Resting":_pastime(g,h,a,dt,t)
  var talking=a.get("greet",0.)>0.
  Nuance.tick(g,m,dt,talking,talking and (a.task!="Eating" or m.food_lift<.65),false)
 g.finish_clothes(m)
