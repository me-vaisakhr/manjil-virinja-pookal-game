extends RefCounted

# The classroom seats, walking waypoints and furniture use the same anchors.
const Craft=preload("res://craft.gd")
const FONT=preload("res://fonts/board.tres")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const FLOOR=.50
const WALL=Color("edd8ac")
const SKIRT=Color("39706a")
const RED=Color("863e2f")
const TILE=Color("9c402b")
const WOOD=Color("693d26")
const TEAK=Color("47291f")
const IRON=Color("342f26")
const BRASS=Color("ce9144")
const PAPER=Color("fff0c4")
const CHALK=Color("f5e9c9")
const Slate=preload("res://chalk_board.gd")
const SLATE=Slate.BLACK
var duty=Slate.new()
# Keep the original three room IDs. The two junior classes occupy the west end.
const ROOMS=["III","IV","V","II","I"]
const CENTRES=[-30.,-22.,-14.,-38.,-46.]
const BELL=Vector3(-25.39,2.58,-44.48)
const STAFF_X=-40.5
const LESSONS={
 "Maths":["24 + 18 = ?","7 × 8 = ?","3/4 + 1/4 = ?","12 + 6 = ?","2 + 3 = ?"],
 "Malayalam":["മരം    ഇല    പൂവ്","പുഴ ഒഴുകുന്നു","കേരളം എന്റെ നാട്","അമ്മ   ആന   ഇല","അ   ആ   ഇ   ഈ"],
 "English":["a   /   an   /   the","Where is the boat?","write    wrote    written","cat   mat   hat","A   B   C   D"],
 "Science":["Roots and leaves","From seed to flower","Water   •   vapour   •   rain","Sun and rain","A seed"],
 "Social studies":["Our neighbours","Hills and rivers","Districts of Kerala","Our school","My home"],
 "Reading":["The little boat","A day at the fair","Letters from home","The crow","A red hen"],
 "Drawing":["Draw a mango leaf","Draw your home","Light and shadow","Draw a bird","Draw the sun"],
 "Music":["സ  രി  ഗ  മ","പ  ധ  നി  സ","സ  നി  ധ  പ  മ  ഗ  രി  സ","സ  രി  ഗ  രി  സ","സ  രി  സ"]
}
# Subjects taught in a single junior class only.
const JUNIOR={
 "Numbers":"1    2    3    4    5",
 "Stories":"The fox and the crow",
 "Games":"Clap the rhythm",
 "Nature study":"Birds in the garden"
}
var boards=[]
var lunch:MultiMeshInstance3D
var books:MeshInstance3D

var bell_head:MeshInstance3D
var pull:MeshInstance3D
var swing=0.

static func center_x(room:int)->float:return CENTRES[room]
static func approach(room:int)->Vector3:return Vector3(center_x(room),.44,-43.3)
static func door(room:int)->Vector3:return Vector3(center_x(room),FLOOR,-46.4)
static func teacher(room:int)->Vector3:return Vector3(center_x(room),FLOOR,-51.5)
static func aisle(room:int,child:int)->Vector3:
 return Vector3(center_x(room),FLOOR,-49.9 if child<4 else -48.1)
static func seat(room:int,child:int)->Vector3:
 var side=-1. if child%2==0 else 1.
 return aisle(room,child)+X*side*(2.57 if child%4<2 else 1.39)

static func staff_approach()->Vector3:return Vector3(STAFF_X,.44,-39.2)
static func staff_door()->Vector3:return Vector3(STAFF_X,FLOOR,-37.85)
static func staff_aisle(i:int)->Vector3:return Vector3(STAFF_X+(i-2)*2.8,FLOOR,-35.84)
static func staff_seat(i:int)->Vector3:return staff_aisle(i)+Z*1.49
static func staff_notice()->Vector3:return Vector3(STAFF_X-2.06,1.88,-38.03)

func ring():
 swing=2.25

func tick(dt:float):
 if swing<=0. or not bell_head:return
 swing=maxf(0.,swing-dt)
 var t=2.25-swing
 var decay=pow(swing/2.25,2.)
 bell_head.rotation.z=.53*sin(t*15.)*decay
 pull.rotation.z=-.76*sin(t*15.-.48)*decay

static func _sign(root,pos:Vector3,words:String,width:float,scale:float,ink:Color,language="en"):
 var label=Label3D.new()
 label.font=FONT if language=="ml" else ThemeDB.fallback_font
 label.language=language
 label.text=words
 label.font_size=52
 label.outline_size=0
 label.double_sided=false
 label.pixel_size=minf(scale,width/maxf(1.,label.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,52).x))
 label.modulate=ink
 label.position=pos
 label.visibility_range_end=38.
 root.add_child(label)
 return label

func update_boards(subjects:Array,stage:String):
 var in_class=stage=="Lessons"
 if lunch:lunch.visible=stage=="Lunch"
 if books:books.visible=in_class or stage=="Break"
 for i in boards.size():
  var title=str(subjects[i]) if in_class and i<subjects.size() else stage
  var example=LESSONS[title][i] if LESSONS.has(title) else JUNIOR.get(title,"")
  if title in ["Malayalam","Music"]:title="മലയാളം" if title=="Malayalam" else "സംഗീതം"
  boards[i].lesson("" if stage=="Closed" else (title+"\n"+example if example!="" else title))

func build(g):
 var root=Node3D.new()
 root.name="Kadavu school • classroom wing"
 g.add_child(root)
 var frame=Craft.new()
 var detail=Craft.new()
 var notes=Craft.new()
 var desks=[]
 var places=[]
 _floor(g,frame,-50.,-10.,-53.,-44.4,false)
 # Door and central aisle run uninterrupted from the yard to the board.
 for x in [-49.9,-42.,-34.,-26.,-18.,-10.1]:
  _paint(frame,Vector3(x,FLOOR,-49.65),.2,6.6)
  g.solid(x,-49.65,.2,6.6,3.1,FLOOR)
 for i in ROOMS.size():
  var cx=center_x(i)
  _front(g,root,frame,cx,i)
  _rear(g,frame,detail,cx)
  _board(root,frame,detail,cx,i)
  for j in [0,1,4,5]:
   # Neighbours share a single wide wooden bench and desk.
   var at=seat(i,j).lerp(seat(i,j+2),.5)
   g.solid(at.x,at.z-.271,2.36,.85,.67,FLOOR)
   desks.append(at)
   for k in [j,j+2]:
    places.append(seat(i,k))
    _book(notes,seat(i,k),i*8+k)
  _shelf(g,detail,cx,i)
 _veranda(g,root,frame,detail)
 _roof(g,frame,Vector3(-30.,3.583,-48.65),40.8,9.9,2.14)
 _staff(g,root,frame,detail)
 var shell=frame.flush(root)
 shell.material_override=g.plaster
 shell.visibility_range_end=122.
 var supplies=detail.flush(root)
 supplies.material_override=g.plaster
 supplies.visibility_range_end=53.
 books=notes.flush(root)
 books.visibility_range_end=26.
 var furniture=Craft.new()
 _desk(furniture)
 _repeat(root,furniture,desks,46.).material_override=g.plaster
 _tiffin(furniture)
 lunch=_repeat(root,furniture,places,26.)
 update_boards([],"Closed")

# The quarter-step lip always meets the level yard on the entrance side.
static func _floor(g,c,left:float,right:float,north:float,south:float,faces_north:bool):
 var front=north if faces_north else south
 var back=south if faces_north else north
 var a=Vector3(right if faces_north else left,FLOOR,front)
 var b=Vector3(left if faces_north else right,FLOOR,front)
 var run=Z*(-.4 if faces_north else .4)-U*.06
 var depth=Z*(back-front)
 c.box((a+b+depth)*.5-U*.095,Vector3(right-left,.19,south-north),RED)
 g.slope_piece(a+run,b+run,b,a)
 g.slope_piece(a,b,b+depth,a+depth)
 c.face(a+run,b+run,b,a,Color("a45339"))

static func _paint(c,base:Vector3,w:float,d:float):
 c.box(base+U*.07,Vector3(w,.14,d),RED*.64)
 c.box(base+U*.54,Vector3(w,.80,d),SKIRT)
 c.box(base+U*.97,Vector3(w,.06,d),PAPER)
 c.box(base+U*2.04,Vector3(w,2.08,d),WALL)

# Open barred windows with painted timber shutters. A clear central passage
# lines up with the end of the footpath and runs right up to the board.
static func _front(g,root,c,cx,i):
 var base=door(i)
 for side in [-1.,1.]:
  var p=base+X*(side*2.49)
  g.solid(p.x,p.z,3.02,.19,3.06,FLOOR)
  c.box(p+U*.07,Vector3(3.,.14,.2),RED*.64)
  c.box(p+U*.54,Vector3(3.,.80,.2),SKIRT)
  c.box(p+U*.97,Vector3(3.,.06,.2),PAPER)
  c.box(p+U*2.665,Vector3(3.,.83,.2),WALL)
  for edge in [-1.,1.]:
   c.box(p+U*1.625+X*(1.255*edge),Vector3(.49,1.25,.2),WALL)
   c.box(p+U*1.625+X*(1.01*edge),Vector3(.09,1.32,.26),TEAK)
   c.box(p+U*1.625+X*(1.238*edge)+Z*.135,Vector3(.36,1.15,.05),SKIRT*.81)
   for y in [1.23,2.02]:
    c.box(p+U*y+X*(1.238*edge)+Z*.175,Vector3(.37,.07,.04),SKIRT)
  for k in range(-4,5):c.box(p+U*1.625+X*(.204*k),Vector3(.033,1.25,.033),IRON)
  for y in [1.0,2.25]:c.box(p+U*y,Vector3(2.22,.096,.33),WOOD)
  c.box(base+U*1.115+X*(side*.96),Vector3(.13,2.23,.28),TEAK)
 c.box(base+U*2.665,Vector3(2.03,.83,.20),WALL)
 c.box(base+U*2.23,Vector3(2.22,.14,.29),TEAK)
 g.solid(cx,-46.4,2.02,.25,.9,FLOOR+2.16)
 c.box(base+U*2.55+Z*.14,Vector3(1.72,.42,.083),TEAK)
 c.box(base+U*2.55+Z*.19,Vector3(1.64,.35,.03),Color("214c40"))
 _sign(root,base+U*2.55+Z*.217,"STD   "+ROOMS[i],1.44,.0052,PAPER)

# Two high windows beside each blackboard let light in from the maidan.
static func _rear(g,c,detail,cx):
 var wall=Vector3(cx,FLOOR,-52.9)
 _paint(c,wall,4.92,.2)
 g.solid(cx,wall.z,8.,.2,3.08,FLOOR)
 for side in [-1.,1.]:
  var p=wall+X*3.08*side
  _paint(c,wall+X*3.85*side,.3,.2)
  c.box(p+U*.07,Vector3(1.24,.14,.2),RED*.64)
  c.box(p+U*.54,Vector3(1.24,.8,.2),SKIRT)
  c.box(p+U*.97,Vector3(1.24,.06,.2),PAPER)
  c.box(p+U*1.245,Vector3(1.24,.49,.2),WALL)
  c.box(p+U*2.84,Vector3(1.24,.48,.2),WALL)
  for end in [-1.,1.]:
   c.box(p+U*2.045+X*.588*end,Vector3(.072,1.13,.26),TEAK)
   c.box(p+U*(2.045+.555*end),Vector3(1.37,.092,.32),WOOD)
  for k in range(-2,3):detail.box(p+U*2.045+X*k*.195,Vector3(.036,1.11,.036),IRON)
  c.box(p+U*2.726-Z*.22,Vector3(1.55,.065,.49),TILE,Basis(X,-.26))

func _board(root,c,detail,cx,i):
 var board=Vector3(cx,FLOOR+1.56,-52.735)
 c.box(board,Vector3(4.56,1.69,.103),WOOD)
 c.box(board+Z*.061,Vector3(4.43,1.56,.036),SLATE)
 detail.box(board-U*.82+Z*.085,Vector3(4.6,.075,.24),WOOD)
 detail.box(board+Vector3(1.6,-.74,.129),Vector3(.21,.08,.122),Color("ba8859"))
 for k in 3:detail.box(board+Vector3(-1.75+.17*k,-.769,.128),Vector3(.108,.024,.022),CHALK)
 var writing=Slate.new()
 writing.mount(root,board+Z*.091,0.,Vector2(4.41,1.54),"Standard "+ROOMS[i])
 boards.append(writing)
 # Locally made abacus, with five coloured beads on each horizontal rail.
 var frame=board+X*3.05-U*.66
 detail.box(frame,Vector3(1.04,.96,.055),PAPER)
 for side in [-1.,1.]:detail.box(frame+X*(.488*side)+Z*.05,Vector3(.07,.96,.072),WOOD)
 for row in 4:
  var rod=frame+U*(.3-.2*row)+Z*.059
  detail.box(rod,Vector3(.92,.016,.018),IRON)
  for col in 5:
   var shift=.259 if col>row else 0.
   detail.egg(rod+X*(-.365+.119*col+shift),Vector3(.051,.068,.049),[RED,BRASS,SKIRT][(row+i)%3],6,3)

# A shared desk and a shared tiffin keep 20 benches and 40 lunches out
# of the generated triangle buffers. Exercise books vary from seat to seat.
static func _repeat(root,c,anchors:Array,cutoff:float):
 var prototype=c.flush(root)
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=prototype.mesh
 prototype.free()
 mm.instance_count=anchors.size()
 for i in anchors.size():mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,anchors[i]))
 var batch=MultiMeshInstance3D.new()
 batch.multimesh=mm
 batch.visibility_range_end=cutoff
 root.add_child(batch)
 return batch

static func _desk(c):
 var top=U*.64-Z*.475
 var stain=Color("935c32")
 # Worn wood, re-used slats, nail heads and old pen scratches.
 var grain=RandomNumberGenerator.new()
 grain.seed=723
 for row in 5:
  var center=top+Z*(row-1)*.155 if row<3 else U*.326+Z*(row-3.5)*.155
  var tone=(stain if row<3 else WOOD)*grain.randf_range(.89,1.04)
  c.box(center,Vector3(2.36,.068,.153),tone)
  for j in 9:
   var p=center+Vector3(grain.randf_range(-.96,.96),.0347,grain.randf_range(-.065,.065))
   var line=X*grain.randf_range(.013,.095)+Z*grain.randf_range(-.008,.008)
   c.face(p-line,p+Z*.004,p+line,p-Z*.002,tone.darkened(.26) if j%2 else tone.lightened(.16))
  for end in [-1.,1.]:
   var head=center+X*.996*end+U*.034
   c.rod(head,head+U*.001,.007,IRON,-1,5)
 c.box(top-U*.154-Z*.19,Vector3(2.26,.261,.046),WOOD)
 for side in [-1.,1.]:
  var foot=X*(side*.996)
  c.box(foot+U*.301-Z*.51,Vector3(.102,.60,.104),WOOD)
  c.box(foot+U*.15,Vector3(.102,.30,.114),WOOD)
  c.box(foot+U*.032-Z*.23,Vector3(.123,.064,.77),TEAK)

static func _book(notes,at:Vector3,serial:int):
 var top=at+U*.64-Z*.475
 # Keep the two desk states mutually exclusive so the pupil can clear
 # the books before opening a tiffin tin in the same spot.
 var book=top+U*.048
 notes.box(book,Vector3(.435,.024,.292),[RED,SKIRT,BRASS][serial%3])
 notes.box(book+U*.015,Vector3(.419,.012,.278),PAPER)
 notes.box(book+U*.023,Vector3(.006,.004,.28),Color("bfad89"))
 for k in 4:notes.box(book+Vector3(-.109,.023,-.083+.047*k),Vector3(.145,.004,.006),Color("7a7e74"))
 notes.box(book+Vector3(.274,.0,.023),Vector3(.016,.013,.171),Color("d49832"),Basis(U,.18))

static func _tiffin(tins):
 var top=U*.64-Z*.475
 var chrome=Color("abb9ba")
 var pot=top+U*.034
 tins.rod(pot,pot+U*.093,.114,chrome)
 tins.egg(pot+U*.093,Vector3(.108,.035,.108),PAPER,7,4)
 tins.egg(pot+U*.109+X*.048,Vector3(.051,.025,.055),Color("c08225"),6,3)
 tins.rod(pot+X*.277,pot+X*.277+U*.021,.112,chrome)
 tins.rod(pot-X*.255,pot-X*.255+U*.157,.046,chrome,.061)

static func _shelf(g,c,cx,i):
 var base=Vector3(cx-3.035,FLOOR,-52.5)
 g.solid(base.x,base.z,1.24,.49,1.42,FLOOR)
 c.box(base+U*.71-Z*.208,Vector3(1.23,1.42,.064),TEAK)
 for side in [-1.,1.]:c.box(base+X*(.59*side)+U*.71,Vector3(.056,1.42,.464),WOOD)
 for level in 4:c.box(base+U*(.10+.434*level),Vector3(1.24,.046,.46),WOOD)
 for level in 3:
  var row=base+U*(.123+.434*level)
  for k in range(6,10):
   var h=.217+.023*((k*3+level+i)%6)
   c.box(row+X*(.098*k-.463)+U*(h*.5),Vector3(.093,h,.311),[SKIRT,RED,PAPER,BRASS][(i+k+level)%4])
  for k in range(2+(level+i)%3):
   c.box(row-X*.249+U*(.038+k*.067),Vector3(.462,.066,.303),PAPER if k%2 else RED)
 # Earthen water pot and tumbler.
 var pot=base+X*.051+U*1.455
 c.rod(pot,pot+U*.259,.135,RED,.235,10)
 c.rod(pot+U*.259,pot+U*.45,.235,TILE,.108,10)
 c.rod(pot+U*.45,pot+U*.488,.108,RED,.142,10)
 c.rod(pot+U*.488,pot+U*.522,.147,WOOD)
 c.rod(pot-X*.4,pot-X*.4+U*.159,.05,Color("acb4ae"),.066)

func _veranda(g,root,c,detail):
 var beam=Vector3(-30.,3.406,-44.68)
 c.box(beam,Vector3(39.95,.266,.246),TEAK)
 for x in [-49.82,-42.,-34.,-26.,-18.,-10.18]:
  var foot=Vector3(x,FLOOR,beam.z)
  g.solid(x,foot.z,.38,.38,3.,FLOOR)
  c.box(foot+U*.226,Vector3(.395,.452,.395),WALL)
  c.box(foot+U*.056,Vector3(.417,.112,.417),RED)
  c.box(foot+U*.48,Vector3(.345,.078,.345),TEAK)
  c.box(foot+U*1.632,Vector3(.205,2.25,.205),SKIRT*.77)
  c.box(foot+U*2.727,Vector3(.335,.1,.335),WOOD)
  for side in [-1.,1.]:
   if x+side>-50. and x+side<-10.:
    c.box(foot+U*2.466+X*(side*.37),Vector3(.139,.93,.127),WOOD,Basis(Z,-side*PI*.25))
 var sign=Vector3(-30.,3.36,-43.61)
 g.solid(sign.x,sign.z,6.08,.25,.927,sign.y-.46)
 c.box(sign,Vector3(6.08,.927,.157),TEAK)
 c.box(sign+Z*.083,Vector3(5.984,.835,.032),BRASS)
 c.box(sign+Z*.108,Vector3(5.916,.765,.028),Color("163e38"))
 _sign(root,sign+U*.136+Z*.138,"കടവ് വിദ്യാലയം",5.52,.0075,CHALK,"ml")
 _sign(root,sign-U*.189+Z*.138,"KADAVU   •   PRIMARY SCHOOL",5.51,.0037,PAPER)
 # Bell and clapper swing around separate suspension points. Only the
 # two small meshes move; beams and suspension stay in the static batch.
 var pivot=BELL+U*.48
 detail.rod(pivot,pivot+U*.34,.023,IRON)
 detail.ring(pivot,X,U,.062,.016,IRON,9)
 var metal=Craft.new()
 metal.rod(Vector3.ZERO,-U*.13,.024,BRASS,.042)
 metal.rod(-U*.13,-U*.21,.042,BRASS,.119,12)
 metal.rod(-U*.21,-U*.363,.119,BRASS,.141,12)
 metal.rod(-U*.363,-U*.444,.141,BRASS,.193,12)
 metal.rod(-U*.444,-U*.467,.193,PAPER,.196,12)
 metal.rod(-U*.467,-U*.473,.186,TEAK,.182,12)
 bell_head=metal.flush(root,pivot)
 bell_head.name="School bell"
 metal.rod(Vector3.ZERO,-U*.298,.015,IRON)
 metal.egg(-U*.307,Vector3(.047,.072,.047),IRON,8,4)
 metal.rod(-U*.37,-U*1.24,.012,PAPER)
 metal.ring(-U*1.31,X,U,.075,.014,PAPER,12)
 pull=metal.flush(bell_head,-U*.19)
 pull.name="Clapper and pull cord"

# Mangalore tile roof. Offset rows overlap at the eaves. The hip ends
# share the same strip builder, with a single vertex at each ridge tip.
static func _roof(g,c,mid:Vector3,width:float,depth:float,rise:float):
 c.box(mid-U*.067,Vector3(width,.143,depth),TEAK)
 g.solid(mid.x,mid.z,width,depth,.143,mid.y-.143)
 var beams=roundi(width/1.48)
 for i in beams:
  c.box(mid+X*((i+.5)*width/beams-width*.5)-U*.168,Vector3(.12,.106,depth-.015),WOOD)
 var ridge=mid+U*rise
 var west=ridge-X*(width-depth)*.5
 var east=ridge+X*(width-depth)*.5
 var nw=mid-X*width*.5-Z*depth*.5
 var ne=mid+X*width*.5-Z*depth*.5
 var sw=mid-X*width*.5+Z*depth*.5
 var se=mid+X*width*.5+Z*depth*.5
 _tile(c,sw,se,west,east)
 _tile(c,ne,nw,east,west)
 _tile(c,nw,sw,west,west)
 _tile(c,se,ne,east,east)
 for pair in [[nw,west],[sw,west],[ne,east],[se,east],[west,east]]:
  c.rod(pair[0],pair[1],.114,TILE*1.11,-1,7)

static func _tile(c,a,b,top_left,top_right):
 var n=roundi(a.distance_to(b)/.235)
 var step=(b-a)/n
 var cap=(top_right-top_left)/n
 for i in n:
  var left=a+step*i
  var right=left+step
  var high=top_left+cap*i
  var high_r=high+cap
  var shade=TILE*(.91+.03*((i*i+3*i)%9))
  var m=(left+right)*.5+U*.045
  var tip=(high+high_r)*.5+U*.045
  c.face(left,m,tip,high,shade)
  c.face(m,right,high_r,tip,shade*.91)
 for k in range(1,15):
  var p=k/15.
  var near=a.lerp(top_left,p)+U*.05
  var far=b.lerp(top_right,p)+U*.05
  c.face(near,far,far+U*.018,near+U*.018,RED*.83)

# The staff room opens on the opposite side of the quadrangle. It shares
# the wing's finish and geometry batches, including the little staff desks.
func _staff(g,root,c,detail):
 _floor(g,c,-49.,-32.,-37.95,-30.85,true)
 _roof(g,c,Vector3(STAFF_X,3.583,-34.4),17.6,8.,1.82)
 for side in [-1.,1.]:
  var side_x=STAFF_X+side*8.4
  _paint(c,Vector3(side_x,FLOOR,-34.4),.2,7.1)
  g.solid(side_x,-34.4,.2,7.1,3.08,FLOOR)
  var wall=staff_door()+X*side*4.75
  g.solid(wall.x,wall.z,7.5,.2,3.08,FLOOR)
  _paint(c,staff_door()+X*side*2.14,2.28,.2)
  for i in 2:_staff_window(c,detail,wall+X*side*(2.61*i-.165))
  c.box(staff_door()+U*1.135+X*side,Vector3(.135,2.27,.26),TEAK)
  # Doors open inward against each jamb.
  var panel=staff_door()+X*side*.99+Z*.555+U*1.11
  c.box(panel,Vector3(.094,2.205,.963),WOOD)
  for h in [-.505,.505]:
   c.box(panel+U*h-X*side*.053,Vector3(.036,.872,.77),TEAK)
   c.box(panel+U*h-X*side*.071,Vector3(.032,.79,.694),WOOD*.86)
  detail.egg(panel-X*side*.114+Z*.358,Vector3(.052,.054,.044),BRASS,7,4)
  g.solid(panel.x,panel.z,.125,1.,2.2,FLOOR)
 var lintel=staff_door()+U*2.665
 c.box(lintel,Vector3(2.,.83,.2),WALL)
 c.box(lintel-U*.4,Vector3(2.2,.13,.26),TEAK)
 g.solid(STAFF_X,lintel.z,2.,.23,.89,FLOOR+2.19)
 c.box(lintel-Z*.164,Vector3(3.15,.56,.122),WOOD)
 c.box(lintel-Z*.231,Vector3(3.05,.49,.039),SLATE)
 _sign(root,lintel-Z*.263+U*.076,"അധ്യാപക മുറി",2.86,.0054,PAPER,"ml").rotation.y=PI
 _sign(root,lintel-Z*.263-U*.137,"STAFF ROOM",2.86,.00295,PAPER).rotation.y=PI
 var cork=staff_notice()
 c.box(cork+Z*.03,Vector3(1.64,1.23,.1),TEAK)
 c.box(cork-Z*.029,Vector3(1.55,1.14,.037),Color("915636"))
 _sign(root,cork-Z*.06+U*.414,"അറിയിപ്പ്",1.38,.0039,PAPER,"ml").rotation.y=PI
 for k in 3:
  var page=cork+X*(k-1)*.474-Z*.055-U*(.09+.049*(k%2))
  detail.box(page,Vector3(.405,.626,.009),PAPER if k!=1 else Color("bbcebc"))
  detail.egg(page-Z*.012+U*.264,Vector3.ONE*.019,RED,5,3)
  for row in 6:detail.box(page-Z*.006+U*(.158-.066*row),Vector3(.252+.024*(row%3),.009,.003),WOOD)
 var rear=Vector3(STAFF_X,FLOOR,-30.95)
 _paint(c,rear,17.,.2)
 g.solid(rear.x,rear.z,17.,.2,3.08,FLOOR)
 # Rear cupboard, bundles of exercise books and a staff duty board.
 for i in 5:
  var at=staff_seat(i)
  _teacher_desk(g,detail,at,i)
  if i==2:continue
  var p=Vector3(at.x,FLOOR,-31.18)
  c.box(p+U*.964,Vector3(2.14,1.928,.55),TEAK)
  g.solid(p.x,p.z,2.14,.55,1.928,FLOOR)
  for side in [-1.,1.]:
   var shutter=p+U*.976+X*side*.528-Z*.29
   c.box(shutter,Vector3(1.02,1.806,.049),WOOD)
   detail.box(shutter-Z*.032-U*.373,Vector3(.86,.82,.025),WOOD*.76)
   detail.box(shutter-Z*.032+U*.444,Vector3(.86,.632,.025),WOOD*.76)
   detail.rod(shutter-Z*.082-X*side*.43,shutter-Z*.082-X*side*.43+U*.156,.017,BRASS)
   for n in (4+i)%3+1:
    detail.box(p+X*side*.41+U*(1.992+n*.109),Vector3(.458,.101,.365),PAPER if n%2 else Color("ab8a5f"))
 var board=rear+U*1.56-Z*.154
 c.box(board,Vector3(2.69,1.394,.097),WOOD)
 c.box(board-Z*.058,Vector3(2.58,1.284,.029),SLATE)
 duty.mount(root,board-Z*.084,PI,Vector2(2.56,1.26),"Staff room")
 duty.lesson("ഡ്യൂട്ടി\n09.10    Assembly\n12.30    Lunch\n15.30    Games")

static func _staff_window(c,d,p:Vector3):
 c.box(p+U*.07,Vector3(2.61,.14,.2),RED*.64)
 c.box(p+U*.54,Vector3(2.61,.8,.2),SKIRT)
 c.box(p+U*.97,Vector3(2.61,.06,.2),PAPER)
 c.box(p+U*2.675,Vector3(2.61,.81,.2),WALL)
 for side in [-1.,1.]:
  c.box(p+U*1.635+X*side*1.1,Vector3(.41,1.27,.2),WALL)
  c.box(p+U*1.635+X*side*.9,Vector3(.09,1.27,.26),TEAK)
  c.box(p+U*(1.635+side*.635),Vector3(1.964,.097,.316),WOOD)
  c.box(p+U*1.635+X*side*1.102-Z*.143,Vector3(.297,1.152,.068),SKIRT*.88)
 for k in range(-4,5):d.box(p+U*1.635+X*.18*k,Vector3(.031,1.27,.031),IRON)

static func _teacher_desk(g,d,at:Vector3,i:int):
 var desk=at+U*.64+Z*.51
 d.box(desk,Vector3(1.71,.068,.706),WOOD)
 d.box(desk+Z*.291-U*.158,Vector3(1.67,.28,.054),TEAK)
 d.box(desk+X*.574-U*.145-Z*.041,Vector3(.467,.225,.544),WOOD*.86)
 d.box(desk+X*.574-U*.145-Z*.331,Vector3(.441,.194,.045),WOOD)
 d.egg(desk+X*.574-U*.145-Z*.363,Vector3.ONE*.043,BRASS,6,3)
 for side in [-1.,1.]:
  for end in [-1.,1.]:
   d.box(desk+X*.776*side+Z*.279*end-U*.339,Vector3(.079,.608,.079),TEAK)
   d.box(at+X*.172*side+Z*.154*end+U*.17,Vector3(.05,.319,.05),WOOD)
 d.box(at+U*.329,Vector3(.455,.062,.422),TEAK)
 g.solid(at.x,at.z+.51,1.71,.706,.674,FLOOR)
 g.solid(at.x,at.z,.455,.419,.36,FLOOR)
 # Attendance register open on the blotter, marked pages and ink bottle.
 var book=desk+U*.047-Z*.079
 d.box(book,Vector3(.614,.026,.386),SKIRT)
 d.box(book+U*.02,Vector3(.592,.021,.353),PAPER)
 for side in [-1.,1.]:
  for k in 6:d.box(book+X*(.149*side)+U*.032+Z*(-.14+.052*k),Vector3(.233,.003,.005),Color("728389"))
 var ink=desk-X*.557+U*.035+Z*.133
 d.rod(ink,ink+U*.093,.06,Color("1b2a42"),.052)
 d.rod(ink+U*.093,ink+U*.128,.035,IRON)
 d.rod(ink+U*.08,ink+U*.265-X*.091,.011,TEAK)
 for k in 2+i%3:
  var p=desk+X*.593+Z*.102+U*(.063+.055*k)
  d.box(p,Vector3(.239,.045,.353),PAPER)
  d.box(p+U*.023,Vector3(.252,.009,.356),[SKIRT,TILE,BRASS][(k+i)%3])
