extends RefCounted
# The event owns these two people. The pedestrian system must not also steer
# their attention or pose their hands while they are greeting or playing.
const Looks=preload("res://identity.gd")
const Craft=preload("res://craft.gd")
const Work=preload("res://family_work.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const F=Vector3.FORWARD
const IVORY=Color("fff2cb")
const GOLD=Color("dfa444")
const ROSE=Color("bb262b")
const LEAF=Color("54702c")
const WOOD=Color("7e3721")
const FLAX=Color("d7b47b")
const SKIN=Vector3(0.,1.049,-.414)
const LENGTH=.273
const TIP=.009
const HANDLE=.095
var actors=[]
var wedding=false
var welcome=-1.

func greet():
 if wedding and welcome<0.:welcome=.25

func build(g,parent:Node3D,kind:String):
 wedding=kind=="wedding"
 var saved=g.rng.state
 var batch=g.b
 g.b=Craft.new()
 var props=Work.new()
 for j in 2:
  var p=Looks.preset(([0,5] if wedding else [3,19])[j])
  p.merge({"footwear":2,"expression":1,"pattern":0,"border":2,"trim":GOLD,
   "chain":wedding,"cloth":IVORY,"shirt":Color("a02d32") if p.female else Color("fff9e6"),
   "top":(4 if p.female else 5) if wedding else 8,"bottom":3 if p.female else 1,
   "tuck":false,"hair":(5 if p.female else 1) if wedding else [2,8][j],
   "beard":0 if p.female else 1,"age":([28,25] if wedding else [41,31])[j],
   "towel":not wedding and j==1,"towel_color":Color("b13f2b"),
   "flower":p.female,"earring":2 if p.female else 0,"bindi":p.female,
   "wrist":2 if p.female else 3},true)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,Looks.derive(p))
  g.cast.pop_back()
  m.root.reparent(parent,false)
  m.root.name=(["Groom","Bride"] if wedding else ["Chenda","Ilathalam"])[j]
  m.root.position=Vector3((2*j-1)*.8,0.,-1.55)
  m.root.rotation.y=PI
  actors.append(m)
  if wedding:_flowers(m)
  else:
   m.tools=[]
   for i in 2:m.hands[i].mesh=props._fist(m,2.*i-1.)
   if j==0:_chenda(m)
   else:_ilathalam(m)
 g.b=batch
 g.rng.state=saved
 tick(g,0.,"prepare",0.,0.)

func _flowers(m):
 var b=Craft.new()
 for sign0 in [-1.,1.]:
  var shoulder=Vector3(sign0*.123,1.368,.023)
  b.rod(shoulder,Vector3(sign0*.119,1.356,-.115),.024,IVORY)
  for j in 19:
   var s=j/19.
   var angle=s*PI*.5
   var x=.137*cos(angle)+.029*sin(angle*2.)
   var z=.108+.103*smoothstep(.0,.32,s)+.024*angle
   var at=Vector3(x*sign0,1.373-.489*sin(angle),-z)
   var dye=IVORY
   if j in [3,4,10,11,16,17,18]:dye=ROSE
   elif j in [5,9,15]:dye=LEAF
   elif j in [6,14]:dye=GOLD
   b.egg(at,Vector3(.031,.032,.028),dye.darkened(.06),7,4)
   for k in 3:
    var a=TAU*k/3.+s*19.
    var petal=at+Vector3(cos(a)*.02,sin(a)*.02,-.017)
    b.egg(petal,Vector3.ONE*.016,dye.lightened(.10*(k%2)),5,3)
 for j in 4:
  var at=Vector3(0.,.875-.029*j,-.246)
  b.egg(at,Vector3.ONE*(.039-.003*j),ROSE if j%2 else GOLD,8,4)
 b.flush(m.bodice).name="Flower garland"

func _chenda(m):
 var b=Craft.new()
 var foot=SKIN-U*.655
 # Jackwood shell, stretched hides, wooden hoops and tension knots.
 b.rod(foot+U*.05,SKIN-U*.05,.157,WOOD,-1.,24)
 for i in 24:
  var a=TAU*i/24.
  var v=X*cos(a)+F*sin(a)
  b.rod(foot+v*.156+U*.053,SKIN+v*.156-U*.053,.003,WOOD.darkened(.31))
 for end in [-1.,1.]:
  var p=SKIN if end>0. else foot
  b.rod(p-U*.057*end,p-U*.01*end,.173,Color("894125"),-1.,32)
  b.rod(p-U*.014*end,p,.1735,Color("edd3a1"),-1.,32)
  b.rod(p-U*.045*end,p-U*.035*end,.174,GOLD,-1.,32)
  b.ring(p-U*.016*end,X,F,.174,.005,WOOD.darkened(.28))
 for i in 14:
  var a=TAU*i/14.
  var top=SKIN+(X*cos(a)+F*sin(a))*.176-U*.037
  for sign0 in [-1.,1.]:
   var k=a+PI*sign0/14.
   var bottom=foot+(X*cos(k)+F*sin(k))*.176+U*.037
   b.rod(top,bottom,.004,FLAX,-1.,5)
  b.egg(top,Vector3(.009,.016,.009),FLAX,6,3)
  var cross=top-U*.133
  b.rod(cross-U*.012,cross+U*.012,.013,Color("523225"))
 for s in [-1.,1.]:
  var a=Vector3(.128*s,1.367,.045)
  var b0=Vector3(.128*s,1.362,-.107)
  var c=SKIN+Vector3(.14*s,-.04,.103)
  b.rod(a,b0,.018,ROSE)
  b.rod(b0,c,.018,ROSE)
  b.rod(b0+F*.017,c+F*.017,.004,GOLD)
  b.ring(c,X,U,.022,.005,FLAX,9)
 b.flush(m.body).name="Laced chenda"
 for i in 2:
  b.rod(-F*.074,F*LENGTH,.012,Color("b57439"),TIP,9)
  b.rod(-F*.059,F*.052,.013,WOOD.darkened(.29))
  b.egg(F*LENGTH,Vector3.ONE*TIP,Color("f8cd77"),7,4)
  m.tools.append(b.flush(m.body))

func _ilathalam(m):
 # The two inner lips meet on the beat. Each convex boss faces the hand.
 var b=Craft.new()
 for j in 2:
  var side=2.*j-1.
  var lip=-X*HANDLE*side
  var rows=[[.106,0.,GOLD],[.105,.008,Color("f9d675")],[.074,.01,GOLD],
   [.066,.014,Color("946022")],[.052,.015,GOLD],[.046,.033,Color("f4c863")],
   [.037,.042,GOLD],[.012,.052,Color("fce09b")]]
  for k in range(1,rows.size()):
   var prev=rows[k-1]
   var row=rows[k]
   for i in 24:
    var a=TAU*i/24.
    var v=U*cos(a)+F*sin(a)
    var w=U*cos(a+TAU/24.)+F*sin(a+TAU/24.)
    var p=lip+X*side*prev[1]
    var q=lip+X*side*row[1]
    b.face(p+v*prev[0],p+w*prev[0],q+w*row[0],q+v*row[0],row[2])
  for s in [-1.,1.]:b.rod(lip+X*side*.047,F*.061*s,.009,ROSE)
  b.rod(F*.065,-F*.065,.009,FLAX)
  m.tools.append(b.flush(m.body))

# Solve both arm segments in the chest frame. Independent wrist roll lets
# a fist follow a striking stick, or two open palms meet flat for namaste.
static func _wrist(g,m,i,at,palm,weight=1.):
 var arm=m.arms[i]
 var shoulder=arm.position
 var joint=g.limb_joint(shoulder,at,Vector3((2*i-1)*.76,-1.,.21),.284,.23)
 var upper=Basis(Quaternion(-U,(joint-shoulder).normalized()))
 var lower=Basis(Quaternion(-U,(at-joint).normalized()))
 arm.basis=arm.basis.slerp(upper,weight)
 m.fore[i].basis=m.fore[i].basis.slerp(upper.transposed()*lower,weight)
 m.hands[i].basis=m.hands[i].basis.slerp(lower.transposed()*palm,weight)

func _hold(g,m,i,grip,axis,y):
 var up=y.slide(axis).normalized()
 var frame=Basis(up.cross(axis),up,axis)
 _wrist(g,m,i,grip-frame*Work.PALM,frame)
 m.tools[i].transform=Transform3D(frame,grip)

func _play(g,m,j,t,playing):
 for i in 2:
  var s=2.*i-1.
  if j==0:
   # Hands alternate every quarter second, with the right hand leading.
   var beat=fposmod(2.*t+(1-i)*.5,1.)
   var arc=sin(PI*beat)
   var lift=arc*arc if playing else .29+.06*sin(t*1.7+i)
   var tilt=.42-.95*lift
   var shaft=Vector3(-s*.675*cos(tilt),-sin(tilt),-.738*cos(tilt)).normalized()
   var tip=SKIN+Vector3(s*(.053+.038*lift),TIP+.351*lift,-.022-.026*lift)
   _hold(g,m,i,tip-shaft*LENGTH,-shaft,Vector3(-.42*s,-.46,1.))
  else:
   var lift=pow(sin(TAU*t),2.) if playing else .35
   var grip=Vector3(s*(HANDLE+.159*lift),1.152+.055*lift+.023*sin(t*PI),-.387+.036*lift)
   var rotation=Basis(F,s*.34*lift)
   _hold(g,m,i,grip,-F,rotation*Vector3(s,-.37,0.))
   m.tools[i].basis=rotation

func _pulse(t,a,b):
 return smoothstep(a,a+.69,t)*smoothstep(0.,.69,b-t)

func _receive(g,m,j,stage,progress,t):
 var side=2.*j-1.
 var time=fposmod(t+float(j)*.43,8.)
 var greet=_pulse(time,.3,4.2) if stage in ["gather","main"] else 0.
 var converse=_pulse(time,4.35,7.95) if stage in ["main","meal"] else 0.
 if stage=="prepare":converse=smoothstep(0.,.21,progress)
 var bow=greet*_pulse(time,1.,3.31)
 var wave=_pulse(time,.11,3.78) if stage=="leave" else 0.
 var invite=_pulse(time,.28,4.28) if stage=="meal" else 0.
 # A visitor can thank the couple while they are looking at one another.
 # Ease both actors in and out, without restarting the ambient animation.
 if welcome>=0.:
  var age=welcome+.09*j
  var weight=_pulse(age,.18,4.62)
  greet=lerpf(greet,_pulse(age,.39,4.33),weight)
  bow=lerpf(bow,_pulse(age,1.14,3.38),weight)
  converse*=1.-weight
  wave*=1.-weight
  invite*=1.-weight
 var look=side*converse
 var nod=.095*converse*sin(time*6.+j)
 _stand(g,m,Vector3(-.24*bow,look*.29,side*.026*sin(t*1.76)),bow)
 m.head.rotation=Vector3(-.14*bow+nod,look*.75+.09*sin(t*.97),side*.08*converse)
 for i in 2:
  var s=2.*i-1.
  if i==j:
   if wave>0.:
    var angle=.31*sin(8.*t)
    var at=Vector3(s*.32,1.465,-.311)
    _wrist(g,m,i,at,Basis(F,angle)*Basis(X,PI-.34)*Basis(U,s*PI*.5),wave)
   elif invite>0.:
    g.grasp(m,i,m.body.to_global(Vector3(s*.467,1.092,-.389)),invite)
  elif converse>0.:
   var offer=Vector3(-side*.333,1.157+.066*sin(time*5.7),-.325)
   g.grasp(m,i,m.body.to_global(offer),converse)
  if greet>0.:
   _wrist(g,m,i,Vector3(.029*s,1.186+.043*bow,-.36),Basis(X,PI-.19),greet)
 return (converse>.6 and ((time<6.1)==(j==0))) or greet>.85

static func _stand(g,m,angle,weight):
 m.body.rotation=angle
 m.body.position=U*(.758-.015*weight)-m.body.basis*m.hips.position
 for i in 2:
  var s=2.*i-1.
  var ankle=m.root.to_global(Vector3(.124*s,.061,-.039*s))
  g.plant(m,i,ankle,m.root.global_basis*(F+X*.093*s))

func tick(g,dt:float,stage:String,progress:float,seconds:float):
 for j in actors.size():
  var m=actors[j]
  g.pose(m,dt,0.)
  var speaking=false
  if wedding:speaking=_receive(g,m,j,stage,progress,seconds)
  else:
   var playing=stage=="main"
   var pulse=cos(TAU*seconds*2.) if playing else 0.
   var glance=(2.*j-1.)*_pulse(fposmod(seconds,7.),1.,4.) if not playing else 0.
   _stand(g,m,Vector3(-.044-.032*pulse,glance*.21,.04*sin(PI*seconds)),.48+.46*pulse)
   m.head.rotation=Vector3(-.083-.077*pulse,glance*.55,.03*sin(seconds*2.4))
   _play(g,m,j,seconds,playing)
   speaking=glance>.34
  g.small_motion(m,dt,true,speaking,false)
  g.finish_clothes(m)
 if welcome>=0.:
  welcome+=dt
  if welcome>=4.62:welcome=-1.
