extends RefCounted
# The clay pot and stool remain when the villagers add a palm-leaf shade.
const Craft=preload("res://craft.gd")
const ORIGIN=Vector3(3.2,0.,5.75)
const CUP=Vector3(.33,.828,.18)
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WOOD=Color("76452b")
const CANE=Color("b99051")
const ROPE=Color("61412a")
const CLAY=Color("b35734")
const PAINT=Color("fcdfa1")
const TIN=Color("b4c3c7")
const GRASS=Color("a98147")

var root:Node3D
var shade:Node3D
var stand:StaticBody3D
var poles:StaticBody3D
var roof:StaticBody3D
var cup:MeshInstance3D
var level=0

func build(_g,parent:Node3D)->Node3D:
 if is_instance_valid(root):return root
 root=Node3D.new()
 root.name="Thanneer panthal"
 parent.add_child(root)
 root.position=ORIGIN
 shade=Node3D.new()
 shade.name="Palm leaf shade"
 root.add_child(shade)
 stand=_body(root)
 poles=_body(shade)
 roof=_body(shade)
 _box(stand,Vector3(0.,.403,0.),Vector3(1.24,.813,.744))
 _box(stand,Vector3(-.187,1.11,0.),Vector3(.576,.62,.576))
 var b=Craft.new()
 _stool(b)
 _pot(b,Vector3(-.187,.81,-.013))
 b.flush(root).name="Man kudam"
 _tumbler(b)
 _panthal(b)
 root.visibility_changed.connect(_visibility)
 update(0)
 return root

func update(value:int):
 level=clampi(value,0,2)
 root.visible=level>0
 shade.visible=level==2
 _visibility()

func _visibility():
 var on=root.is_visible_in_tree()
 stand.collision_layer=4 if on else 0
 poles.collision_layer=4 if on and level==2 else 0
 roof.collision_layer=32 if on and level==2 else 0

func _body(parent):
 var body=StaticBody3D.new()
 parent.add_child(body)
 body.collision_mask=0
 return body

func _box(body,p,size):
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=size
 shape.position=p
 body.add_child(shape)

func _stool(b):
 for k in 5:
  b.box(Vector3(0.,.78,(k-2)*.149),Vector3(1.24,.06,.146),WOOD.lightened(.037*k))
 for s in [-1.,1.]:
  for t in [-1.,1.]:
   var p=Vector3(.515*s,0.,.277*t)
   b.box(p+U*.347,Vector3(.082,.812,.082),WOOD)
   b.rod(p+U*.811,p+U*.813,.009,ROPE,-1.,6)
  for h in [.266,.702]:
   b.box(Vector3(.517*s,h,0.),Vector3(.048,.082,.614),WOOD.darkened(.12))
   b.box(Vector3(0.,h,.279*s),Vector3(1.04,.08,.054),WOOD.darkened(.13))
 # The steel tumbler rests on an enamel tray beside the pot.
 var q=Vector3(.325,.811,.134)
 b.rod(q,q+U*.017,.159,PAINT,.168,18)
 b.ring(q+U*.017,X,Z,.165,.006,Color("23485d"),16)

func _pot(b,p):
 # The potter's rounded shoulder, slipped belly bands and flared mouth.
 var rows=[[.0,.137],[.045,.202],[.14,.262],[.219,.284],[.30,.292],[.322,.291],[.36,.286],[.381,.28],
  [.385,.279],[.405,.273],[.458,.249],[.538,.155],[.58,.133],[.612,.144],[.637,.173]]
 for k in rows.size()-1:
  var a=rows[k]
  var c=rows[k+1]
  var tone=CLAY.darkened(.041*(k%3))
  if k in [4,6,12]:tone=PAINT
  for i in 24:
   var axis=X*cos(TAU*i/24.)+Z*sin(TAU*i/24.)
   var end=axis.rotated(U,-PI/12.)
   b.face(p+U*a[0]+axis*a[1],p+U*c[0]+axis*c[1],p+U*c[0]+end*c[1],p+U*a[0]+end*a[1],tone)
 b.ring(p+U*.637,X,Z,.168,.014,CLAY.lightened(.11),24)
 b.rod(p+U*.638,p+U*.653,.173,ROPE,.173,24)
 b.rod(p+U*.651,p+U*.692,.173,CLAY,.058,24)
 b.rod(p+U*.687,p+U*.716,.033,CLAY.darkened(.2),.044,12)
 # Small brass bib tap. The spout clears the lip of the stand.
 var brass=Color("d6a44d")
 var tap=p+U*.212+Z*.34
 b.rod(tap-Z*.072,tap-Z*.04,.049,ROPE,-1.,12)
 b.rod(tap-Z*.05,tap+Z*.085,.022,brass,-1.,9)
 b.rod(tap+Z*.085+U*.018,tap+Z*.085-U*.073,.024,brass,-1.,9)
 b.rod(tap+Z*.085-U*.072,tap+Z*.085-U*.075,.018,ROPE,-1.,8)
 b.rod(tap,tap+U*.067,.017,brass)
 b.rod(tap+U*.067-X*.052,tap+U*.067+X*.052,.014,brass)

func _tumbler(b):
 b.rod(Vector3.ZERO,U*.01,.044,TIN,-1.,16)
 for j in 16:
  var left=X.rotated(U,TAU*j/16.)
  var right=X.rotated(U,TAU*(j+1)/16.)
  var shine=TIN.lightened(.28*absf(sin(j*1.22)))
  b.face(.044*left,.044*right,.056*right+U*.146,.056*left+U*.146,shine)
 b.ring(U*.147,X,Z,.056,.004,TIN.lightened(.38),16)
 b.rod(U*.123,U*.124,.053,TIN.darkened(.38),-1.,16)
 cup=b.flush(root,CUP)
 cup.name="Steel tumbler"

func _panthal(b):
 for s in [-1.,1.]:
  var foot=Vector3(s*.87,0.,-.05)
  _box(poles,foot+U*1.227,Vector3(.17,2.454,.17))
  b.rod(foot-U*.05,foot+U*2.68,.069,CANE,.051,8)
  for h in [.31,.88,1.47,2.01,2.267,2.56]:
   b.rod(foot+U*h,foot+U*(h+.037),.072,ROPE,-1.,6)
  b.rod(foot+U*2.065,foot+U*2.265-X*s*.27,.033,CANE)
  b.rod(Vector3(.87*s,2.282,-.59),Vector3(.87*s,2.282,.59),.045,CANE)
  b.rod(Vector3(-1.036,2.27,.5*s),Vector3(1.036,2.27,.5*s),.04,CANE)
  for x in [-.87,0.,.87]:b.rod(Vector3(x,2.28,s*.566),Vector3(x,2.685,0.),.044,CANE)
  # Four overlapping courses of split coconut leaf, from eaves to ridge.
  for row in 4:
   var start=Vector3(-1.123,2.285+row*.105,s*(.586-.1465*row))
   var up=Vector3(0.,.117,-s*.154)
   for j in 32:
    var p=start+X*(.07*j)
    var q=p+X*.07
    var a=p+Z*(s*.017)-U*(.026+.024*cos(j*8.+row))
    var c=q+Z*(s*.017)-U*(.025+.018*cos(j*4.+row))
    var tint=GRASS.lightened(.098+.09*sin(j*3.78+row))
    b.face(a,c,q+up,p+up,tint)
    b.face(a,a+X*.011+U*.006,p+up+X*.011,p+up,tint.lightened(.27))
    if not row:b.face(a-U*.074,c-U*(.055+.04*sin(j)),c,a,tint.darkened(.27))
 b.rod(Vector3(-1.14,2.702,0.),Vector3(1.14,2.702,0.),.046,GRASS)
 _box(roof,Vector3(0.,2.4,0.),Vector3(2.25,.366,1.234))
 var plate=Vector3(0.,2.036,.343)
 for s in [-1.,1.]:
  b.rod(plate+X*.386*s,plate+X*.386*s+U*.252,.011,ROPE,-1.,4)
 b.box(plate,Vector3(1.094,.266,.044),PAINT)
 b.box(plate+Z*.023,Vector3(1.054,.226,.019),Color("155141"))
 b.flush(shade).name="Tied coconut thatch"
 var nameplate=Label3D.new()
 shade.add_child(nameplate)
 nameplate.font=preload("res://fonts/board.tres")
 nameplate.language="ml"
 nameplate.text="കുടിവെള്ളം"
 nameplate.font_size=48
 nameplate.outline_size=0
 nameplate.modulate=PAINT
 nameplate.pixel_size=.0029
 nameplate.position=plate+Z*.039
 nameplate.visibility_range_end=35.
