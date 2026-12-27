extends RefCounted
const Finish=preload("res://building_finish.gd")
# Fixed joinery, batched with the shell. Local +Z faces the garden.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const LIME=Color("e8d4aa")
const TEAK=Color("965835")
const REBATE=Color("3e261e")

# The outside edge of a scooped timber knee, measured down from its beam.
# Extrude only the visible cheeks and the underside. The upper and inner
# edges finish inside solid timber, including at the narrower square posts.
const KNEE=[Vector2(.045,.49),Vector2(.15,.49),Vector2(.175,.385),
 Vector2(.245,.258),Vector2(.35,.16),Vector2(.486,.093),
 Vector2(.588,.083),Vector2(.64,.047)]
static func _knee(c,p:Vector3,side:float,scale:float,tint:Color):
 var depth=Z*.052*side
 var a=p+Vector3(side*KNEE[0].x,-KNEE[0].y,0.)*scale
 for j in range(1,KNEE.size()):
  var b=p+Vector3(side*KNEE[j].x,-KNEE[j].y,0.)*scale
  var h=Vector3(a.x,p.y,a.z)
  var k=Vector3(b.x,p.y,b.z)
  c.face(a+depth,b+depth,k+depth,h+depth,tint)
  c.face(b-depth,a-depth,h-depth,k-depth,tint)
  c.face(a-depth,b-depth,b+depth,a+depth,tint.darkened(.36))
  a=b
 c.face(a+depth,a-depth,Vector3(a.x,p.y,a.z)-depth,Vector3(a.x,p.y,a.z)+depth,tint)

# Plinth courses flare towards the floor. A smaller throat, set on the
# shaft side of each course, gives the timber foot a recessed shadow line.
static func _course(c,foot:Vector3,wide:float,narrow:float,h:float,tint:Color):
 var a=Vector3(-1,0,1)
 for j in 4:
  var b=Vector3(a.z,0,-a.x)
  c.face(foot+a*wide,foot+b*wide,foot+b*narrow+Y*h,foot+a*narrow+Y*h,tint)
  a=b

static func _frame(c,wood:Color,outer:float,inner:float,z:float,beam:float,scale:float,shop:bool,remote:bool):
 var polished=wood.lerp(TEAK,.46)
 var head=Vector3(0,beam,z)
 Finish.board(c,head+Y*.078,Vector3(outer*2.+.73,.166,.168),wood.darkened(.12))
 Finish.board(c,head+Y*.015,Vector3(outer*2.+.76,.039,.198),polished)
 for x in [-outer,-inner,inner,outer]:
  var top=head+X*x
  var toe=top-Y*(.49*scale)
  var start=c.vertices.size()
  _knee(c,top,-signf(x),scale,polished)
  if absf(x)==inner and not shop:_knee(c,top,signf(x),scale,polished)
  Finish.mark(c,start,Finish.TEAK)
  c.box(toe,Vector3(.235,.055,.204),wood.darkened(.25))
  _course(c,toe-Y*.056,.076 if remote else .093,.116,.034,polished)
  _course(c,top-Y*.149,.076 if remote else .093,.154,.112,polished)
  c.box(top-Y*.041,Vector3(.337,.046,.314),wood.darkened(.32))
  # The left shop post is mortised directly into the counter.
  if shop and x==-inner and not remote:continue
  var foot=Vector3(x,.585 if remote else .34,z)
  var shoulder=foot+Y*(.22 if remote else .36)
  var half=.144 if remote else .186
  start=c.vertices.size()
  _course(c,foot,half+.02,half-.023,.069,LIME.darkened(.37))
  c.box(shoulder,Vector3(2.*half,.05,2.*half),LIME.darkened(.19))
  _course(c,shoulder+Y*.024,half,.103,.063,LIME)
  Finish.mark(c,start,Finish.PLINTH,foot.y)
  c.box(shoulder+Y*.101,Vector3(.227,.045,.227),wood.darkened(.28))
  c.box(shoulder+Y*.137,Vector3(.213,.03,.213),polished)

# Small timber transom above the jamb. The dark backing sits proud of the
# wall but behind the lattice. Shutter leaves swing below the head moulding.
static func _transom(c,lift:float):
 var p=Vector3(0,2.612+lift,1.641)
 c.box(p,Vector3(1.59,.193,.068),REBATE.darkened(.54))
 Finish.board(c,p+Y*.108,Vector3(1.739,.046,.159),TEAK.darkened(.32))
 for side in [-1.,1.]:
  c.box(p+X*(.778*side),Vector3(.069,.199,.117),TEAK.darkened(.12))
 for j in 8:
  var at=p+X*((j-3.5)*.187)+Z*.042
  for side in [-1.,1.]:
   var h=Y*.091*side
   var w=X*.095
   var d=Y*.011
   c.face(at-w-d,at+h-d,at+h+d,at-w+d,TEAK)
   c.face(at+h-d,at+w-d,at+w+d,at+h+d,TEAK.darkened(.22))

# Projecting drip caps and a painted splash course on the solid side walls.
# The tea shop's longer serving window has folding shutters of its own.
static func _public_sides(c,kind:String):
 var band=Color("874638") if kind=="POST OFFICE" else Color("43665f")
 for side in [-1.,1.]:
  var p=Vector3(4.215*side,.646,-.77)
  c.box(p,Vector3(.03,.618,4.68),band)
  c.box(p+Y*.308,Vector3(.043,.043,4.694),LIME)
  var garden=kind=="CHAYA" and side<0.
  for z in ([-.77] if garden else [-1.95,.21]):
   var cap=Vector3(side*4.365,2.539,z)
   var length=3.48 if garden else 1.79
   c.box(cap,Vector3(.367,.092,length),LIME,Basis(Z,-side*.104))
   c.box(cap+Vector3(.145*side,-.069,0),Vector3(.058,.042,length),band)
   if garden:continue
   c.box(Vector3(side*4.287,1.112,z),Vector3(.214,.085,1.698),LIME)
   for jamb in [-.742,.742]:
    c.box(Vector3(side*4.289,1.817,z+jamb),Vector3(.138,1.353,.077),REBATE)

static func local_house(b,kind:String,paint:Color,wood:Color):
 var home=kind in ["HOME",""]
 # The chayakada has its own braces and roll-down blinds.
 if kind!="CHAYA":
  var scale=1. if kind=="HOME" else (.91 if home and paint.r>.7 else .79)
  _frame(b,wood,4.15,1.74,3.,2.674,scale,not home,false)
 if home:
  if kind=="HOME" or paint.r>.8:_transom(b,0.)
 else:_public_sides(b,kind)

static func remote_house(c,variant:int,paint:Color,wood:Color):
 var shop=variant==2
 _frame(c,wood,3.94,1.53,2.91,2.857,.92 if variant==3 else .78,shop,true)
 if shop:return
 if variant in [0,3]:_transom(c,.245)
 # Keep the visible stone seat on the existing low verandah wall.
 for side in [-1.,1.]:
  c.box(Vector3(2.71*side,.983,2.99),Vector3(2.452,.058,.362),paint.darkened(.44))
