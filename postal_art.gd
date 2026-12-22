extends RefCounted
# The office uses the same slab and raised threshold as the other shops.
# All furniture is measured in metres from the centre of the slab.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const RED=Color("a12c24")
const GOLD=Color("d4a052")
const OAK=Color("804427")
const TEAK=Color("5c3323")
const EBONY=Color("261e1b")
const ENAMEL=Color("f5e2b8")
const INK=Color("243539")
const GREEN=Color("34584f")
const SKY=Color("abccce")
const IRON=Color("3f4042")
const REST=Vector3(-1.78,1.294,-1.276)
var root
var stamp
var fan

func _type(p,words,width,height,colour=ENAMEL,angle=0.,ml=false):
 var text=Label3D.new()
 text.text=words
 text.font_size=52
 text.outline_size=0
 text.font=preload("res://fonts/board.tres") if ml else ThemeDB.fallback_font
 if ml:text.language="ml"
 text.modulate=colour
 text.double_sided=false
 text.position=p
 text.rotation.y=angle
 text.pixel_size=minf(height/52.,width/maxf(1.,text.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1.,52).x))
 text.visibility_range_end=45. if height>.14 else 17.
 root.add_child(text)
 return text

func _plate(b,p,w,h):
 b.box(p,Vector3(w,h,.078),TEAK)
 b.box(p+Z*.043,Vector3(w-.032,h-.035,.018),ENAMEL)
 b.box(p+Z*.055,Vector3(w-.054,h-.06,.009),RED)

func _front(b):
 var p=Vector3(0.,2.608,3.25)
 _plate(b,p,4.26,.622)
 _type(p+Vector3(.08,.097,.067),"കടവ് തപാൽ ഓഫീസ്",3.25,.245,ENAMEL,0.,true)
 _type(p+Vector3(.08,-.137,.067),"K A D A V U    •    P O S T   O F F I C E",3.21,.144)
 for s in [-1.,1.]:
  var mark=p+X*1.83*s+Z*.071
  b.ring(mark,X,U,.128,.011,GOLD,22)
  b.box(mark,Vector3(.186,.111,.012),ENAMEL)
  for i in [-1.,1.]:b.rod(mark+Vector3(i*.088,.052,.009),mark+Z*.009,.007,TEAK)
  var sill=Vector3(s*2.85,1.74,1.644)
  for d in [-1.,1.]:
   var edge=sill+X*.782*d
   b.box(edge,Vector3(.082,1.34,.15),TEAK)
   var blind=edge+X*.212*d
   b.box(blind,Vector3(.384,1.26,.078),GREEN)
   for i in 10:b.box(blind+Vector3(0.,-.536+.12*i,.046),Vector3(.323,.088,.05),GREEN.lightened(.08),Basis(X,.2))
  b.box(sill+U*.684,Vector3(1.85,.093,.278),TEAK)
  # Worn lower band on the lime-washed front wall.
  b.box(Vector3(s*2.555,.645,1.58),Vector3(3.08,.6,.024),RED.darkened(.29))
 var sign=Vector3(1.294,1.85,1.616)
 _plate(b,sign,.599,.939)
 _type(sign+U*.291+Z*.066,"HOURS",.48,.102)
 _type(sign+U*.105+Z*.066,"9 AM – 5 PM",.51,.074)
 _type(sign-U*.09+Z*.066,"DELIVERY",.49,.088)
 _type(sign-U*.273+Z*.066,"10 AM • 3:30 PM",.505,.068)
 # A cast-iron pillar box on the public veranda, clear of the steps.
 var base=Vector3(-2.78,.34,2.87)
 b.rod(base,base+U*.126,.388,EBONY,.354,18)
 b.rod(base+U*.126,base+U*1.24,.308,RED,.308,20)
 for ring in [.158,.199,1.133,1.207,1.26]:
  b.rod(base+U*ring,base+U*(ring+.034),.333,RED.darkened(.16),.33,20)
 b.rod(base+U*1.288,base+U*1.365,.36,RED,.23,20)
 b.rod(base+U*1.363,base+U*1.438,.23,RED,.056,20)
 b.egg(base+U*1.448,Vector3(.054,.059,.054),RED,10,5)
 var face=base+Z*.303
 b.box(face+U*1.012,Vector3(.42,.14,.082),RED.darkened(.25))
 b.box(face+U*1.012+Z*.043,Vector3(.338,.055,.017),EBONY)
 b.box(face+U*1.089+Z*.043,Vector3(.454,.033,.108),RED,Basis(X,.14))
 b.box(face+U*.51,Vector3(.341,.527,.045),RED.darkened(.25))
 b.box(face+U*.51+Z*.024,Vector3(.31,.491,.018),RED)
 b.box(face+U*.592+Z*.04,Vector3(.272,.183,.021),ENAMEL)
 _type(face+U*.845+Z*.02,"LETTERS",.36,.071)
 _type(face+U*.624+Z*.055,"10 AM",.223,.05,INK)
 _type(face+U*.554+Z*.055,"3:30 PM",.223,.05,INK)
 b.box(face+Vector3(.11,.382,.038),Vector3(.051,.081,.04),GOLD)
 b.rod(face+Vector3(.11,.39,.055),face+Vector3(.11,.39,.061),.011,EBONY)

func _sorting(b):
 # Deep pigeonholes with tied stacks, folded blue letters and inland cards.
 b.box(Vector3(0,1.511,-2.802),Vector3(7.21,2.14,.125),EBONY)
 for i in 6:
  b.box(Vector3(0.,.489+i*.407,-2.605),Vector3(7.18,.036,.414),OAK)
  if i==5:break
  for j in 10:
   var k=i*10+j
   var center=Vector3((j-4.5)*.713,.513+i*.407,-2.605)
   b.box(center+X*.354+U*.182,Vector3(.03,.398,.423),TEAK)
   b.box(center+Z*.216-U*.026,Vector3(.226,.05,.012),GOLD)
   b.box(center+Z*.224-U*.026,Vector3(.174,.033,.008),ENAMEL)
   if k%4==2:continue
   var n=.042+(.161*fposmod(k*.687,1.))
   var stack=center+Vector3(.082*sin(17.*k),n*.5,.034)
   b.box(stack,Vector3(.346,n,.293),SKY if k%3 else ENAMEL)
   for y in [-.3,0.,.3]:b.box(stack+Z*.148+U*n*y,Vector3(.347,.007,.004),Color("947557"))
   b.box(stack,Vector3(.016,n+.012,.303),OAK)
 b.box(Vector3(-3.566,1.51,-2.605),Vector3(.05,2.09,.42),TEAK)
 b.box(Vector3(0.,2.681,-2.63),Vector3(7.17,.226,.243),GREEN)
 for i in 5:_type(Vector3((i-2.)*1.42,2.68,-2.501),["KADAVU","EAST BANK","SCHOOL","JETTY","OUTWARD"][i],1.12,.112)

func _parcel(b,p,size0):
 b.box(p,size0,Color("bc884e"))
 b.box(p,Vector3(.013,size0.y+.007,size0.z+.006),ENAMEL)
 b.box(p,Vector3(size0.x+.006,size0.y+.006,.013),ENAMEL)
 b.box(p+U*(size0.y*.5+.004)-X*.101,Vector3(.132,.004,.08),ENAMEL)

func _counter(b):
 var center=Vector3(-1.91,.797,-.95)
 b.box(center,Vector3(3.726,.91,.803),TEAK)
 b.box(center+U*.452,Vector3(3.88,.082,.92),OAK)
 for i in 5:
  var front=center+X*(i-2)*.726+Z*.404
  b.box(front,Vector3(.665,.718,.028),OAK)
  b.box(front+Z*.018,Vector3(.59,.611,.02),TEAK)
 b.box(center+U*.412+Z*.435,Vector3(3.83,.036,.041),GOLD)
 _plate(b,Vector3(-1.389,.914,-.493),1.64,.283)
 _type(Vector3(-1.389,.914,-.423),"LETTERS   •   PARCELS",1.46,.133)
 # Narrow iron grilles at both ends leave an open exchange hatch.
 for x in [-3.74,-2.54,-.543,-.105]:
  b.box(Vector3(x,1.901,-.735),Vector3(.065,1.227,.071),TEAK)
 for ends in [[-3.74,-2.54],[-.543,-.105]]:
  var n=roundi((ends[1]-ends[0])/.143)
  for k in range(1,n):
   var a=Vector3(lerpf(ends[0],ends[1],k/float(n)),1.29,-.734)
   b.rod(a,a+U*1.177,.014,IRON)
 b.box(Vector3(-1.92,2.49,-.735),Vector3(3.757,.116,.112),OAK)
 _plate(b,Vector3(-1.554,2.438,-.672),1.912,.268)
 _type(Vector3(-1.554,2.438,-.601),"POSTMASTER",1.63,.14)
 # Bound register, ink pad and envelopes.
 var ledger=Vector3(-.793,1.302,-.955)
 b.box(ledger,Vector3(.433,.023,.306),GREEN)
 for s in [-1.,1.]:
  var page=ledger+X*.103*s+U*.018
  b.box(page,Vector3(.198,.022,.287),ENAMEL)
  for j in 9:b.box(page+U*.012+Z*(j-4)*.027,Vector3(.163,.002,.003),INK)
  b.box(page+X*.046+U*.013,Vector3(.002,.002,.263),RED)
 b.box(ledger+U*.04,Vector3(.014,.013,.242),RED,Basis(U,.31))
 b.box(REST-X*.218,Vector3(.152,.027,.111),EBONY)
 b.box(REST-X*.218+U*.015,Vector3(.14,.006,.097),Color("512750"))
 for k in 5:
  var env=Vector3(-2.332,1.297+.011*k,-.924+.007*k)
  b.box(env,Vector3(.204,.012,.141),SKY if k%2 else ENAMEL,Basis(U,.03*k))
 # Brass balance. The shallow pans hang independently from three chains.
 var foot=Vector3(-3.2,1.29,-1.025)
 b.rod(foot,foot+U*.053,.143,TEAK,.119,14)
 b.rod(foot+U*.052,foot+U*.596,.024,GOLD,.018)
 b.rod(foot-X*.277+U*.546,foot+X*.277+U*.546,.015,GOLD)
 b.egg(foot+U*.593,Vector3.ONE*.038,GOLD,9,5)
 for s in [-1.,1.]:
  var pan=foot+X*.241*s+U*.137
  b.rod(pan,pan+U*.044,.063,GOLD,.144,14)
  b.rod(pan+U*.044,pan+U*.048,.14,Color("93693a"),.138,14)
  for k in 3:
   var rim=pan+U*.045+(X*cos(k*TAU/3.)+Z*sin(k*TAU/3.))*.133
   b.rod(rim,pan+U*.41,.0037,GOLD,-1.,4)
 for k in 3:
  var p=foot+X*(k*.073-.08)+Z*.298
  b.rod(p,p+U*(.064-.012*k),.03,IRON,.026)
  b.rod(p+U*(.064-.012*k),p+U*(.081-.012*k),.013,GOLD)
 # The cancellation stamp is separate from the desk and follows her wrist.
 var tool=Craft.new()
 tool.rod(Vector3.ZERO,U*.031,.052,IRON,-1,14)
 tool.rod(U*.031,U*.093,.021,OAK,.015)
 tool.egg(U*.119,Vector3(.036,.052,.036),TEAK)
 stamp=tool.flush(root,REST)
 stamp.name="Date stamp"

func _desk(b,p,w,d):
 b.box(p,Vector3(w,.074,d),OAK)
 for s in [-1.,1.]:
  for t in [-1.,1.]:
   var foot=p+Vector3(s*(w-.12)*.5,0.,t*(d-.12)*.5)
   b.box(foot-U*.45,Vector3(.068,.89,.068),TEAK)

func _writing(b):
 _desk(b,Vector3(1.414,1.244,-2.304),1.12,.326)
 _desk(b,Vector3(3.836,1.244,.31),.318,1.38)
 # Black rotary desk phone at the end of the writing ledge.
 var tel=Vector3(3.824,1.32,-.097)
 b.box(tel,Vector3(.212,.089,.278),EBONY)
 b.rod(tel+U*.038,tel+U*.067,.087,IRON,.08,14)
 b.ring(tel+U*.069,X,Z,.041,.005,GOLD,13)
 for j in 10:
  var a=j*TAU/12.
  var at=tel+U*.066+(X*cos(a)+Z*sin(a))*.061
  b.rod(at,at+U*.004,.012,ENAMEL,-1.,6)
 b.rod(tel-X*.065+U*.134-Z*.125,tel-X*.065+U*.134+Z*.125,.023,EBONY)
 for k in [-1.,1.]:
  var ear=tel+Z*.125*k-X*.065
  b.rod(ear+U*.055,ear+U*.144,.044,EBONY,.031)
 for i in 3:_parcel(b,Vector3(.12, .457+.234*i,-2.12),Vector3(.514,.23,.333))
 # A wall-mounted writing shelf with inland letter sheets and a stamp book.
 _desk(b,Vector3(2.652,1.244,-1.787),1.303,.674)
 for i in 9:
  var at=Vector3(2.317,1.289+.006*i,-1.807)
  b.box(at,Vector3(.312,.006,.408),SKY,Basis(U,.016*i))
  b.box(at+U*.004,Vector3(.278,.002,.004),GREEN)
 var book=Vector3(2.9,1.291,-1.834)
 b.box(book,Vector3(.319,.018,.338),TEAK)
 b.box(book+U*.012,Vector3(.297,.01,.326),ENAMEL)
 for j in 4:
  for k in 4:b.box(book+U*.019+X*(k-1.5)*.069+Z*(j-1.5)*.073,Vector3(.058,.003,.059),RED if j%2 else GREEN)
 _type(Vector3(2.66,1.69,-2.361),"INLAND LETTERS",1.18,.103)
 _plate(b,Vector3(2.66,1.69,-2.438),1.242,.204)

func build(g,origin,turn,loc,barrier):
 root=Node3D.new()
 root.name="Kadavu Post Office"
 g.add_child(root)
 root.transform=Transform3D(turn,origin)
 var b=Craft.new()
 _front(b)
 b.flush(root).name="Enamel board and pillar box"
 _sorting(b)
 _counter(b)
 _writing(b)
 var ceiling=Vector3(.153,2.855,-.598)
 b.rod(ceiling,ceiling-U*.307,.025,IRON)
 var interior=b.flush(root)
 interior.name="Sorting room and writing desks"
 interior.visibility_range_end=39.
 b.rod(-U*.069,U*.068,.097,TEAK,.128,14)
 for i in 3:
  var arm=Basis(U,i*TAU/3.)
  b.box(arm*X*.412,Vector3(.631,.023,.135),Color("654030"),arm*Basis(X,.067))
 fan=b.flush(root,ceiling-U*.306)
 fan.visibility_range_end=22.
 g.interiors["Mail"]=loc.call(-1.12,-.58)
 g.interiors["Postbox"]=loc.call(2.66,-1.39)
 barrier.call(.12,-2.12,.514,.333,1.05)
 barrier.call(-1.91,-.95,3.83,.92,1.33)
 barrier.call(2.65,-1.78,1.3,.676,1.27)
 barrier.call(0,-2.69,7.1,.49,2.57)
 barrier.call(3.836,.31,.318,1.38,1.27)
 barrier.call(1.414,-2.304,1.12,.326,1.27)
 barrier.call(-2.78,2.87,.62,.62,1.78)

func tick(dt,opened):
 if opened and fan.is_visible_in_tree():fan.rotate_y(dt*4.15)
