extends RefCounted
const Looks=preload("res://identity.gd")
const Craft=preload("res://craft.gd")
const Work=preload("res://family_work.gd")
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const BRASS=Color("dcc080")
const INK=Color("393635")
const KHAKI=Color("bc9c6f")
const HIDE=Color("7c442a")
const EDGE=Color("4e291b")
const PAPER=Color("fff1cf")
const RED=Color("9f3525")
const SLOT=Vector3(0.,1.172,-.507)
var envelopes
var satchel
var release=0.

# The slot sits on the road side of a *fixed gatepost*. Neither leaf of
# the gate can swing it out from under the postman's hands.
func letter_boxes(g,stops):
 var b=Craft.new()
 for row in stops:
  var base=row.point+Basis(U,row.yaw)*(SLOT+F*.06)
  b.box(Vector3(0.,-.126,0.),Vector3(.338,.391,.125),RED)
  b.box(Vector3(0.,.08,.005),Vector3(.38,.03,.167),EDGE,Basis(X,.09))
  b.box(Vector3(0.,.022,.077),Vector3(.283,.014,.044),HIDE,Basis(X,.14))
  b.box(Vector3(0.,0.,.065),Vector3(.261,.031,.008),Color("231910"))
  b.box(Vector3(0.,-.177,.064),Vector3(.293,.231,.015),Color("832c1f"))
  b.box(Vector3(0.,-.116,.076),Vector3(.195,.075,.01),PAPER)
  for side in [-1.,1.]:
   b.egg(Vector3(.086*side,-.115,.081),Vector3(.007,.007,.005),BRASS,6,3)
  var latch=Vector3(0.,-.235,.08)
  b.rod(latch,latch-F*.018,.025,BRASS)
  b.box(latch-F*.019,Vector3(.006,.022,.003),INK)
  var obj=b.flush(g,base,row.yaw)
  obj.name="Letter box "+row.who
  obj.visibility_range_end=42.
  var plate=Label3D.new()
  plate.text="LETTERS"
  plate.modulate=INK
  plate.font_size=35
  plate.pixel_size=.00088
  plate.outline_size=0
  plate.position=Vector3(0.,-.115,.083)
  plate.visibility_range_end=9.
  obj.add_child(plate)

func build(g):
 var saved=g.rng.state
 var batch=g.b
 g.b=Craft.new()
 var p=Looks.preset(0)
 p.merge({"age":45,"height":178,"hair":3,"beard":1,"shirt":KHAKI,"cloth":Color("947548"),
  "top":5,"bottom":4,"footwear":1,"expression":1,"tuck":true,"pattern":0,"manner":0,
  "wrist":1,"trim":Color("957345")},true)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,false,0.,Looks.derive(p))
 g.cast.pop_back()
 g.b=batch
 g.rng.state=saved
 m.root.name="Kadavu postman"
 m.root.hide()
 m.pedestrian=true
 m.open=m.hands[1].mesh
 m.grip=Work.new()._fist(m,1.)
 _clothes(m)
 _bag(m)
 _envelope(m)
 return m

func _clothes(m):
 var b=Craft.new()
 # Soft khaki cloth cap, piped brim, enamel badge and shirt pocket.
 b.egg(U*.249,Vector3(.154,.08,.184),KHAKI,16,6)
 b.rod(U*.217,U*.252,.143,Color("806342"),.152,20)
 b.egg(U*.222+F*.139,Vector3(.144,.012,.114),Color("927142"),16,5)
 b.egg(U*.261+F*.175,Vector3(.031,.021,.009),RED,10,4)
 _seal(b,U*.262+F*.185,.24)
 var cap=b.flush(m.head)
 cap.name="Postman's cap"
 preload("res://portrait.gd").fit(m.head,cap)
 var pocket=Vector3(.101,1.184,-.136)
 var plane=Basis(U,-.47)
 b.box(pocket,Vector3(.102,.098,.016),Color("a8875d"),plane)
 b.box(pocket+U*.034-plane.z*.009,Vector3(.108,.031,.009),KHAKI,plane)
 b.egg(pocket+U*.032-plane.z*.015,Vector3.ONE*.008,BRASS,7,4)
 b.box(pocket+U*.083,Vector3(.083,.02,.013),RED,plane)
 var strap=[Vector3(-.158,1.276,.11),Vector3(-.147,1.364,.052),Vector3(-.133,1.382,-.027),
  Vector3(-.121,1.367,-.101),Vector3(-.073,1.27,-.17),Vector3(.075,1.083,-.181),
  Vector3(.142,.99,-.156),Vector3(.224,.906,-.085)]
 for i in range(1,strap.size()):
  var delta=strap[i]-strap[i-1]
  var basis=Basis(Quaternion(U,delta.normalized()))
  b.box((strap[i]+strap[i-1])*.5,Vector3(.043,delta.length()+.014,.017),EDGE,basis)
 b.box(Vector3(.028,1.144,-.191),Vector3(.05,.043,.013),BRASS,Basis(F,-.66))
 b.box(Vector3(.028,1.144,-.2),Vector3(.034,.021,.007),HIDE,Basis(F,-.66))
 b.rod(strap[0],Vector3(.035,1.08,.177),.019,EDGE)
 b.rod(Vector3(.035,1.08,.177),Vector3(.222,.907,.126),.019,EDGE)
 b.flush(m.bodice).name="Cross body strap"

func _seal(b,p,scale0,frame=Basis.IDENTITY):
 b.box(p,Vector3(.143,.088,.006)*scale0,BRASS,frame)
 for side in [-1.,1.]:
  b.rod(p+frame*F*.005*scale0,p+frame*Vector3(.071*side,.041,-.005)*scale0,.006*scale0,RED)

func _bag(m):
 var b=Craft.new()
 # Slung to the right hip, flap on the outer face, letters standing inside.
 b.box(Vector3.ZERO,Vector3(.118,.265,.325),EDGE)
 b.box(Vector3(.019,0.,0.),Vector3(.106,.234,.309),HIDE)
 for i in 4:
  var at=Vector3(.021*i-.026,.121,.009*i)
  b.box(at,Vector3(.017,.108-i*.012,.226),PAPER.darkened(.045*i),Basis(X,.02*i))
 b.box(Vector3(.073,.074,0.),Vector3(.013,.117,.309),Color("975334"))
 b.box(Vector3(.081,.044,0.),Vector3(.005,.069,.15),RED)
 _seal(b,Vector3(.085,.044,0.),.63,Basis(U,-PI*.5))
 for side in [-1.,1.]:
  var at=Vector3(.084,-.015,.093*side)
  b.box(at,Vector3(.017,.154,.031),EDGE)
  b.box(at,Vector3(.021,.032,.041),BRASS)
  b.box(at+X*.01,Vector3(.007,.015,.027),HIDE)
 satchel=b.flush(m.body,Vector3(.234,.765,-.021))
 satchel.name="Leather mailbag"

func _envelope(m):
 var b=Craft.new()
 b.box(Vector3.ZERO,Vector3(.181,.007,.115),PAPER)
 b.box(Vector3(.069,.005,-.034),Vector3(.03,.003,.035),Color("6e8c71"))
 b.box(Vector3(.069,.007,-.034),Vector3(.016,.002,.023),PAPER)
 for i in 3:b.box(Vector3(.005,.006,-.004+.014*i),Vector3(.076-.01*i,.002,.004),INK)
 for s in [-1.,1.]:b.rod(-U*.005,Vector3(.089*s,-.005,-.055),.0018,HIDE)
 envelopes=b.flush(m.root)
 envelopes.name="Stamped letter"
 envelopes.hide()

func pose(g,m,dt,speed,t):
 g.pose(m,dt,speed)
 satchel.rotation.x=sin(m.phase*TAU)*.11*m.stride
 var at_gate=speed==0.
 # Turn to the gate, reach into the satchel, check the address, slide
 # the envelope into the box and withdraw the empty hand.
 var take=smoothstep(-3.76,-2.96,t)
 var raise_letter=smoothstep(-2.95,-2.22,t)
 var reach=smoothstep(-1.33,-.32,t)
 var insert=smoothstep(-.42,0.,t)
 release=smoothstep(-.69,-.32,t)
 var weight=take*(1.-smoothstep(.16,.92,t)) if at_gate else 0.
 var lifting=at_gate and t>=-2.96 and t<0.
 envelopes.visible=lifting
 m.hands[1].mesh=m.grip if lifting else m.open
 m.head.rotation.x=(-.362+.22*reach)*weight
 m.head.rotation.y=-.28*weight*(1.-raise_letter)
 if weight>0.:
  var carry=m.body.transform*Vector3(.237,.956,-.056)
  var read=Vector3(.081,1.132,-.368)
  var end=SLOT+F*lerpf(-.129,.054,insert)
  var paper=carry.lerp(read,raise_letter).lerp(end,reach)
  var basis=Basis(X,-1.42*(1.-raise_letter)-.28*raise_letter*(1.-reach))
  envelopes.transform=Transform3D(basis,paper)
  var grip=paper+basis*Vector3(.068,.008,.051)
  g.grasp(m,1,m.root.to_global(grip),weight)
 g.small_motion(m,dt,at_gate,at_gate and t>.12 and t<1.4,false)
 g.finish_clothes(m)

func after_space(m,point):
 if release<=0. or not envelopes.visible:return
 var offset=point-m.root.global_position
 if offset.length_squared()<.000001:return
 # A sidestep can put the slot beyond arm's reach. Give the envelope
 # a short flick from the hand instead of stretching the wrist or
 # moving the feet back onto the visitor when the letter is released.
 var flick=smoothstep(.09,.54,offset.length())
 envelopes.global_position+=offset*release+U*(.068*flick*sin(PI*release))
 if flick>.5 and release>.12:m.hands[1].mesh=m.open
