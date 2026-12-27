extends RefCounted
# The beat constable and porter use the regular walking rig and village
# wardrobe. Attach equipment to the moving bones rather than a world marker.
const Looks=preload("res://identity.gd")
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const F=Vector3.FORWARD
const BRASS=Color("edbd5c")
const LEATHER=Color("372526")
const KHAKI=Color("b79864")
const PICKUP=Vector3(0.,.08,-.54)
const KNOT=.086
var officer
var porter
var props=preload("res://family_work.gd").new()

func build(g):
 if officer:return
 var saved=g.rng.state
 var p=Looks.preset(0)
 p.merge({"age":43,"hair":3,"shirt":KHAKI,"cloth":Color("9e804f"),"top":5,"bottom":4,
  "footwear":3,"expression":3,"trim":Color("826639"),"manner":3,"wrist":0},true)
 officer=_spawn(g,p)
 _uniform(officer)
 p=Looks.preset(3)
 p.merge({"height":178,"age":32,"bottom":2,"tuck":true,"cloth":Color("3c5662"),
  "towel":true,"towel_color":Color("c45932"),"wrist":3,"footwear":0},true)
 porter=_spawn(g,p)
 g.rng.state=saved

func _spawn(g,p):
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,false,0.,Looks.derive(p))
 m.root.hide()
 m.pedestrian=true
 m.open_hand=m.hands[0].mesh
 m.clasp=props._fist(m,-1.)
 m.writing_hand=m.hands[1].mesh
 m.hold_pen=props._fist(m,1.)
 return m

# Loft the oval crown above the temples, then curve the peak down over
# the brow. The front band sits clear of the crew cut.
func _uniform(m):
 var b=Craft.new()
 var prior=[]
 for row in [[.198,.134,.160,LEATHER],[.217,.137,.164,LEATHER],[.224,.138,.165,BRASS],
   [.248,.139,.165,Color("313338")],[.309,.166,.196,KHAKI],[.318,.164,.190,Color("dcc18a")],
   [.343,.119,.132,KHAKI],[.35,0.,0.,KHAKI]]:
  var ring=[]
  for i in 20:
   var a=TAU*i/20.
   ring.append(Vector3(sin(a)*row[1],row[0]+maxf(row[0]-.249,0.)*.24*cos(a),-.01-row[2]*cos(a)))
  if prior:
   for i in 20:b.face(prior[i-1],prior[i],ring[i],ring[i-1],row[3])
  prior=ring
 var brim=Vector3(0.,.214,-.14)
 b.egg(brim,Vector3(.125,.016,.102),Color("201d1b"),18,4)
 b.egg(brim+F*.048+U*.076,Vector3(.027,.029,.009),BRASS,8,4)
 b.egg(brim+F*.055+U*.077,Vector3(.014,.016,.005),LEATHER,8,4)
 b.box(brim+F*.059+U*.077,Vector3(.009,.021,.005),BRASS)
 var cap=b.flush(m.head)
 cap.name="PeakedCap"
 preload("res://portrait.gd").fit(m.head,cap)
 for s in [-1.,1.]:
  var epaulette=Vector3(s*.151,1.358,0.)
  b.box(epaulette,Vector3(.124,.016,.078),Color("95733f"),Basis(F,s*.28))
  b.egg(epaulette-X*s*.04+U*.02,Vector3(.009,.005,.009),BRASS)
  var pocket=Vector3(s*.096,1.176,-.14)
  var frame=Basis(U,-s*.43)
  b.box(pocket,Vector3(.094,.101,.014),Color("ae8d57"),frame)
  b.box(pocket+U*.036-frame.z*.01,Vector3(.10,.032,.013),KHAKI,frame)
  b.egg(pocket+U*.032-frame.z*.017,Vector3.ONE*.008,BRASS,7,3)
 # Dark name plate, brass numbers and the duty belt with a side pouch.
 b.box(Vector3(.091,1.25,-.152),Vector3(.085,.022,.009),LEATHER,Basis(U,-.43))
 for i in 5:b.box(Vector3(.068+i*.011,1.25,-.17+i*.005),Vector3(.006,.01,.006),BRASS)
 var band=b.vertices.size()
 b.rod(U*.883,U*.935,.208,LEATHER,.209,28)
 for i in range(band,b.vertices.size()):b.vertices[i].z*=.916
 for side in [-1.,1.]:
  b.box(Vector3(side*.092,.908,-.173),Vector3(.023,.061,.015),Color("89633c"),Basis(U,-side*.46))
 b.box(Vector3(-.192,.898,-.046),Vector3(.06,.102,.106),LEATHER)
 b.box(Vector3(-.221,.918,-.046),Vector3(.018,.036,.109),Color("583729"))
 b.box(Vector3(-.23,.906,-.046),Vector3(.008,.021,.023),BRASS)
 b.box(Vector3(0,.909,-.19),Vector3(.066,.044,.011),BRASS)
 b.box(Vector3(0,.909,-.197),Vector3(.045,.026,.007),LEATHER)
 b.flush(m.bodice).name="ServiceKit"

func pouch(_g,parent:Node3D)->Node3D:
 var b=Craft.new()
 b.egg(Vector3(0,-.015,0),Vector3(.104,.065,.076),Color("b63722"),12,6)
 b.rod(U*.014,U*.081,.079,Color("ce4829"),.03,12)
 b.rod(U*.077,U*.102,.028,Color("b63722"),.047,10)
 b.rod(U*.066,U*.082,.044,BRASS,.04,12)
 for side in [-1.,1.]:
  var tie=Vector3(side*.073,.029,-.067)
  b.rod(U*.073+F*.038,tie,.005,BRASS)
  b.egg(tie,Vector3(.009,.018,.009),BRASS,6,3)
 var item=b.flush(parent)
 item.name="MoneyPouch"
 return item

func hand(m)->Vector3:
 return m.hands[0].to_global(Vector3.DOWN*.052)-U*KNOT

func _carry(g,m,bend,weight):
 # Grip sits on the tied neck of the pouch, not through its centre.
 var target=m.body.transform*Vector3(-.219,1.04,-.342)
 target=target.lerp(PICKUP+U*KNOT,bend)
 g.grasp(m,0,m.root.to_global(target),weight)

func _inspect(g,m,t):
 var bend=smoothstep(.04,.75,t)-smoothstep(.81,1.4,t)
 var weight=smoothstep(.0,.34,t)
 var feet=[m.feet[0].global_transform,m.feet[1].global_transform]
 var hip=m.body.transform*m.hips.position
 m.body.rotation=m.body.rotation.lerp(Vector3(-1.155,-.12,-.044),bend)
 m.body.position=hip.lerp(Vector3(.014,.399,.114),bend)-m.body.basis*m.hips.position
 for i in 2:
  g.plant(m,i,feet[i].origin,-feet[i].basis.z)
  m.feet[i].global_basis=feet[i].basis
 m.head.rotation.x=-.32*bend
 g.grasp(m,1,m.root.to_global(Vector3(.24,.415,-.192)),bend)
 _carry(g,m,bend,weight)

func _write(g,m,t):
 # Reuse the post office ledger and pencil. Lift the tip and arc back to
 # the left margin between lines instead of snapping across the paper.
 var book=props._piece(m,0,"Office clerk")
 var pen=props._piece(m,1,"Pencil")
 book.transform=Transform3D(Basis(X,.28),Vector3(-.04,1.047,-.344))
 var row=t*.76
 var u=fposmod(row,1.)
 var lift=smoothstep(.78,1.,u)
 var across=u/.78 if u<.78 else 1.-lift
 var line=lerpf(floori(row)%5,(floori(row)+1)%5,lift)
 var tip=Vector3(.098-.196*across,.028+.029*sin(PI*lift),.074-.029*line+.005*sin(t*32.))
 var shaft=Basis(F,.55)*Basis(X,.48)
 pen.transform=Transform3D(shaft,book.transform*tip+shaft.y*.018)
 g.grasp(m,0,book.to_global(Vector3(-.135,-.026,0)),1.)
 # The fingers curl about the pencil. Solve to the wrist while preserving
 # the orientation of the pencil shaft between the thumb and forefinger.
 var axis=pen.global_basis.y
 var toward=(m.root.global_basis*Vector3(.62,-.37,.54)).slide(axis).normalized()
 var hand_frame=Basis(toward.cross(axis),toward,axis)
 var wrist=pen.to_global(U*.054)+toward*.052
 var shoulder=m.arms[1].global_position
 var elbow=g.limb_joint(shoulder,wrist,m.root.global_basis*Vector3(1.,-1.,.51),.284,.23)
 g.aim_down(m.arms[1],elbow-shoulder,1.)
 g.aim_down(m.fore[1],wrist-elbow,1.)
 m.hands[1].global_basis=hand_frame
 m.head.rotation=Vector3(-.47,.16*(across-.5),0.)

func play(g,m,dt:float,speed:float,action:String,t:float):
 g.pose(m,dt,speed)
 # The same occupied-hand flag suppresses idle gestures and umbrellas.
 m.holding_cup=action!=""
 m.replying=action in ["warn","talk"]
 m.attention=0. if action in ["inspect","write","carry"] else 1.
 var clasp=action=="carry" or (action=="inspect" and t>=.76)
 var mesh=m.clasp if clasp else m.open_hand
 if m.hands[0].mesh!=mesh:m.hands[0].mesh=mesh
 mesh=m.hold_pen if action=="write" else m.writing_hand
 if m.hands[1].mesh!=mesh:m.hands[1].mesh=mesh
 if action!="write" and m.get("work_count",0)>0:props.hide_tools({"m":m})
 match action:
  "inspect":_inspect(g,m,t)
  "carry":_carry(g,m,0.,1.)
  "write":_write(g,m,t)
  "warn":
   var lift=smoothstep(0.,.36,t)
   g.grasp(m,0,m.root.to_global(Vector3(-.256,1.381+.012*sin(t*5.),-.414)),lift)
   var palm=m.root.global_basis*Basis(F,-U,-X)
   m.hands[0].global_basis=m.hands[0].global_basis.slerp(palm,lift)
  "talk":
   var gesture=smoothstep(0.,.42,t)*(.57+.34*sin(t*3.7))
   g.grasp(m,1,m.root.to_global(Vector3(.264,1.097,-.39)),gesture)
   m.head.rotation.x=.052*sin(t*5.)
