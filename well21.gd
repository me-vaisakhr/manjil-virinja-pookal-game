extends RefCounted

# Spatial measurements are local to the centre of the stonework. The two
# vertical lines define the tangencies of a single, slightly skewed pulley.
const Craft=preload("res://craft.gd")
const Umbrella=preload("res://umbrella.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const REST=Vector3(.19,.745,.964)
const DROP=Vector3(.19,0.,.605)
const LINE=Vector3(-.133,0.,1.132)
const LEVEL=.37
const LOW=.073
const HIGH=.812
const KNOT=.389
const AXLE=2.16
const STAND=Vector3(.076,0.,1.54)
const HAUL=2.06
const BEAT=.49
const TOP=HAUL+3.*BEAT
const END=TOP+1.38
const CORD=Color("c18e52")
const OAK=Color("69442a")
const IRON=Color("384346")
const STEEL=Color("9badb1")
const SHINE=Color("d7e6dc")
const FOAM=Color("bde9e6")
var hub=(LINE+DROP)*.5+U*AXLE
var radius=LINE.distance_to(DROP)*.5
var along=(LINE-DROP).normalized()
var axis=U.cross(along)
var base:Node3D
var pail:Node3D
var fill:Node3D
var wheel:Node3D
var load_line:Node3D
var bindings=[]
var glints=[]
var spray=[]
var busy=false
var elapsed=0.
var route=[]
var hands=[]
var targets=[Vector3.ZERO,Vector3.ZERO]
var full=false
var strokes=0
var last_skin=Color.TRANSPARENT

func setup(g,p:Vector3):
 base=Node3D.new()
 base.name="CourtyardWell"
 g.add_child(base)
 base.position=p
 var b=Craft.new()
 # Four courses with staggered joints. The broad capstones support the
 # bucket. Keep the same random samples as the original yard masonry.
 for i in 18:
  for k in 4:
   var a=TAU*(i+.5*k)/18.
   var size=Vector3(.354,.178,.25) if k<3 else Vector3(.358,.19,.292)
   b.box(Vector3(sin(a),.1+.183*k,cos(a)),size,Color("897860")*g.rr(.65,1.08),Basis(U,a))
 b.rod(U*.015,U*(LEVEL-.009),.88,Color("163430"),.88,36)
 b.rod(U*(LEVEL-.01),U*LEVEL,.87,Color("29736e"),.87,48)
 for i in 18:
  var c=Vector3(.65*sin(5.98*i),LEVEL+.001,.63*cos(3.89*i))
  b.rod(c,c+X*(.025+.039*sin(i)),.003,Color("589d91"))
 # Braced gantry. The axle follows the wheel normal.
 for s in [-1.,1.]:
  var foot=Vector3(.861*s,0.,.46)
  var top=foot+U*(AXLE+.15)
  var end=hub+axis*s*.58
  b.rod(foot,top,.073,OAK)
  b.rod(foot+U*1.78,end,.046,OAK)
  b.rod(top-U*.15,end,.058,OAK)
  b.rod(top-U*.23,top-U*.16,.078,IRON)
  b.rod(end,end-axis*s*.044,.08,IRON)
 b.rod(hub-axis*.6,hub+axis*.6,.038,IRON)
 b.ring(hub,along,U,radius-.015,.021,OAK,36)
 var prev=hub-along*radius
 for i in range(1,25):
  var ang=PI*i/24.
  var point=hub+radius*(U*sin(ang)-along*cos(ang))
  b.rod(prev,point,.015,CORD)
  prev=point
 b.rod(LINE+U*AXLE,LINE+U*.036,.013,CORD)
 for i in 5:
  b.ring(LINE-X*.14+U*(.022+i*.014),X,Z,.14-i*.006,.012,CORD,18)
 b.flush(base)
 g.solid(p.x,p.z,2.,2.,.745)
 for i in 6:
  var v=radius*(U*cos(i*PI/3.)+along*sin(i*PI/3.))
  b.rod(Vector3.ZERO,v*.93,.018,OAK)
 for s in [-1.,1.]:
  b.ring(axis*s*.026,along,U,radius-.008,.015,IRON,36)
  b.rod(axis*s*.023,axis*s*.085,.066,Color("c59b55"))
 wheel=b.flush(base,hub)
 b.rod(Vector3.ZERO,U,.013,CORD)
 load_line=b.flush(base)
 # Dark whipping on the working end makes the direction of travel legible
 # even when the wheel is above the camera.
 for i in 4:
  b.rod(-U*.015,U*.015,.015,Color("7d472b"),.015)
  b.rod(U*.003,U*.009,.016,Color("f1c17b"),.016)
  bindings.append(b.flush(base))
 _vessel()
 # Reuse all the water geometry. Nothing is allocated per drop or stroke.
 for i in 3:
  b.ring(Vector3.ZERO,X,Z,1.,.014,Color("8bcac4"),28)
  glints.append(b.flush(base))
 for i in 12:
  b.egg(Vector3.ZERO,Vector3(.009,.018,.009),FOAM,6,4)
  spray.append(b.flush(base))
 _rig(0.)

func _vessel():
 var b=Craft.new()
 b.material.roughness=.38
 b.material.metallic=.32
 # Rolled lip, tapered open shell, dark interior and hinged iron bail.
 b.rod(U*.003,U*.015,.117,IRON,.117,28)
 for i in 28:
  var a=X.rotated(U,TAU*i/28.)
  var c=X.rotated(U,TAU*(i+1)/28.)
  b.face(a*.115,c*.115,c*.147+U*.235,a*.147+U*.235,STEEL)
  b.face(c*.111,a*.111,a*.142+U*.235,c*.142+U*.235,Color("63787c"))
 for h in [.032,.186,.221,.235]:
  b.ring(U*h,X,Z,.115+.137*h,.007 if h==.235 else .004,SHINE,28)
 for s in [-1.,1.]:
  b.rod(U*.225+X*.135*s,U*.225+X*.166*s,.018,IRON)
  b.rod(U*.225+X*.157*s,U*.264+X*.157*s,.007,IRON)
 var prev=X*.157+U*.264
 for j in range(1,19):
  var a=PI*j/18.
  var next=X*.157*cos(a)+U*(.264+.125*sin(a))
  b.rod(prev,next,.007,IRON)
  prev=next
 b.rod(U*(KNOT-.015),U*(KNOT+.042),.023,CORD)
 for h in [.381,.396,.411]:b.ring(U*h,X,Z,.023,.005,Color("9b6333"),10)
 pail=b.flush(base)
 pail.name="GalvanisedPail"
 b=Craft.new()
 b.material.roughness=.17
 b.rod(-U*.006,Vector3.ZERO,.138,Color("439999"),.138,32)
 b.ring(Vector3.ZERO,X,Z,.129,.003,FOAM,28)
 for i in 3:
  var at=Vector3(-.07+i*.04,.001,.032*sin(3.9*i))
  b.rod(at,at+X*.039,.002,FOAM)
 fill=b.flush(pail)
 fill.name="WaterSurface"

func _rig(t:float):
 var out=smoothstep(.54,.96,t)-smoothstep(TOP+.055,TOP+.56,t)
 var hoist=smoothstep(.34,.57,t)-smoothstep(TOP+.54,TOP+.78,t)
 var lower=smoothstep(.96,1.72,t)
 var rise=0.
 for j in 3:
  var at=HAUL+j*BEAT
  rise+=smoothstep(at,at+.42,t)/3.
 var dip=lower-rise
 var angle=sin(7.*(t-1.33))*.055*dip+.23*(smoothstep(1.33,1.64,t)-smoothstep(1.75,2.15,t))
 var anchor=REST.lerp(DROP,out)
 anchor.y=REST.y+(HIGH-REST.y)*hoist-(HIGH-LOW)*dip
 anchor.x+=.028*sin(t*6.)*dip
 pail.transform=Transform3D(Basis(Z,angle),anchor)
 var knot=pail.transform*(U*KNOT)
 var length=(DROP+U*AXLE)-knot
 var tangent=length.cross(Z).normalized()
 load_line.transform=Transform3D(Basis(tangent,length,tangent.cross(length).normalized()),knot)
 var paid=length.length()-(AXLE-KNOT-HIGH)
 wheel.basis=Basis(axis,-paid/radius)
 for i in bindings.size():
  bindings[i].position=LINE+U*(.21+.38*i+paid)
 var amount=smoothstep(1.54,1.91,t)
 if full:amount=maxf(amount,1.-smoothstep(.08,.41,t))
 fill.visible=amount>.01
 fill.position=U*lerpf(.019,.201,amount)
 fill.scale=Vector3.ONE*lerpf(.8,1.,amount)
 fill.rotation.z=-angle+.026*sin(t*17.)*rise*(1.-smoothstep(TOP,TOP+.74,t))
 for j in 3:
  var q=(t-1.37-.19*j)/.86
  if j==2:q=(t-2.61)/.77
  var ring=glints[j]
  ring.visible=q>0. and q<1.
  if ring.visible:
   var r=.103+.281*q
   ring.position=DROP+U*(LEVEL+.003+j*.001)-Z*q*.198
   ring.scale=Vector3(r,.27,r)
 for i in spray.size():
  var drop=spray[i]
  var a=TAU*i/12.
  var radial=Vector3(sin(a),0.,cos(a))
  var age=t-(1.35+.011*i)
  var at=DROP+U*LEVEL+radial*(.135+.36*age)+U*age*(1.32+.47*sin(7.*i)-4.905*age)
  if t>2.2:
   age=t-(2.66+.079*i)
   at=anchor+radial*.113-U*age*(4.905*age+.27)
  drop.visible=age>0. and age<.47 and at.y>LEVEL
  if drop.visible:drop.position=at

func start(g):
 if busy or g.mode!="foot" or not g.board.is_empty():return
 busy=true
 elapsed=0.
 strokes=0
 g.hand_anim=0.
 g.call_gesture=0.
 g.actor.velocity=Vector3.ZERO
 g.active=""
 g.prompt=""
 var m=g.hero
 if last_skin!=m.profile.skin:
  for mesh in hands:mesh.queue_free()
  hands.clear()
  last_skin=m.profile.skin
  for i in 2:
   var mesh=g.umbrellas._hand(base,last_skin)
   mesh.visible=false
   hands.append(mesh)
 # Walk around the collision box to the rope instead of teleporting or
 # reaching through the opposite wall. The corners clear the capsule.
 route.clear()
 var here=base.to_local(g.actor.global_position)
 var side=1. if here.x>=0. else -1.
 if here.z<1.318:
  if here.z<-.99 and absf(here.x)<1.32:route.append(Vector3(side*1.36,0.,-1.36))
  route.append(Vector3(side*1.36,0.,1.36))
 route.append(Vector3(-.034,0.,1.36).lerp(STAND,smoothstep(.63,1.,m.profile.height/178.)))
 g.message("Drawing water",1.3)

func cancel(g):
 busy=false
 route.clear()
 g.speed=0.
 g.actor.velocity=Vector3.ZERO
 for i in hands.size():
  hands[i].visible=false
  g.hero.hands[i].visible=true
 _rig(0.)

func step(g,dt:float):
 if not busy:return
 if g.mode!="foot" or not g.board.is_empty():
  cancel(g)
  return
 var m=g.hero
 var p=g.actor.position
 if not route.is_empty():
  var at=base.to_global(route.front())
  at.y=p.y
  var movement=at-p
  var rate=2.28*clampf(m.profile.height/178.,.81,1.)
  p=p.move_toward(at,dt*rate)
  p.y=g.surface_height(p.x,p.z)+.004
  g.actor.position=p
  if movement.length()>.01:m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-movement.x,-movement.z),dt*11.)
  g.speed=minf(rate,movement.length()/maxf(.001,dt))
  if movement.length()<=dt*rate+.0001:route.pop_front()
  return
 g.speed=0.
 m.root.rotation.y=rotate_toward(m.root.rotation.y,0.,dt*13.)
 var last=elapsed
 elapsed+=dt
 _rig(elapsed)
 if last<1.37 and elapsed>=1.37:g.contacts.emit(g,"splash",base.to_global(DROP+U*LEVEL),-3.)
 if last<2.68 and elapsed>=2.68:g.contacts.emit(g,"wet",pail.global_position,-6.)
 for j in 3:
  var at=HAUL+j*BEAT
  if last<at and elapsed>=at:
   strokes+=1
   g.contacts.emit(g,"pull",hub+base.position,-7.)
 if last<TOP+.72 and elapsed>=TOP+.72:g.contacts.emit(g,"wood",pail.global_position,-5.)
 if elapsed>=END:
  full=true
  cancel(g)
  g.flags["water"]=true
  g.stamina=minf(100.,g.stamina+16.)
  g.finished("You drew cool water. Water the hibiscus by the veranda.")

func _pose_hand(g,i:int,point:Vector3,weight:float,clasp:bool):
 var m=g.hero
 var side=2.*i-1.
 var size0=m.profile.height/178.
 var frame=Basis.IDENTITY.scaled(Vector3(side,1.,1.)*size0)
 var wrist=m.hands[i].global_position.lerp(point+frame*Umbrella.WRIST,weight)
 var arm=m.arms[i]
 # A little shoulder protraction at full reach keeps the forearm rigid.
 var offset=wrist-arm.global_position
 arm.global_position+=offset.normalized()*clampf(offset.length()-.508*size0,0.,.056*size0)*weight
 var elbow=g.limb_joint(arm.global_position,wrist,Vector3(.76*side,-1.,.43),.284*size0,.23*size0)
 g.aim_down(arm,elbow-arm.global_position,size0,weight)
 g.aim_down(m.fore[i],wrist-elbow,size0,weight)
 var curled=hands[i]
 curled.visible=clasp and weight>.86
 m.hands[i].visible=not curled.visible
 curled.global_transform=Transform3D(frame,m.hands[i].global_position-frame*Umbrella.WRIST)
 targets[i]=point

func animate(g,_dt):
 if not busy:return
 var m=g.hero
 if m.has("umbrella"):
  m.umbrella.node.visible=false
  m.umbrella.lift=0.
  m.hands[1].visible=true
 if g.carry:g.carry.visible=false
 if elapsed<=0.:return
 var t=elapsed
 var mix0=smoothstep(.095,.35,t)*(1.-smoothstep(TOP+.92,END,t))
 if mix0<.0001:return
 var size0=m.profile.height/178.
 var adult=smoothstep(.69,.95,size0)
 var guide=smoothstep(.12,.4,t)-smoothstep(.76,1.19,t)+smoothstep(TOP-.2,TOP+.18,t)-smoothstep(TOP+.76,TOP+1.04,t)
 var cycle=clampf((t-HAUL)/BEAT,0.,3.)
 var beat=mini(2,floori(cycle))
 var progress=smoothstep(0.,.42/BEAT,cycle-beat)
 var pull=sin(progress*PI)
 var tilt=.11+guide*.237*adult+.045*sin(PI*cycle)
 var ankles=[m.feet[0].global_transform,m.feet[1].global_transform]
 var hip=m.root.to_local(m.hips.global_position)
 var shift=-.025*sin(cycle*PI)
 var center=Vector3(shift,.75-.06*guide*adult-.035*pull,.025+.024*pull)
 m.body.rotation=m.body.rotation.lerp(Vector3(-tilt,.074*guide,shift),mix0)
 m.body.position=hip.lerp(center,mix0)-m.body.basis*(U*.79)
 m.head.rotation.x=lerpf(m.head.rotation.x,-.24-.13*adult-.25*sin(PI*clampf((t-.96)/2.56,0.,1.))+tilt*.54,mix0)
 for i in 2:
  g.plant(m,i,ankles[i].origin,-m.root.global_basis.z)
  m.feet[i].global_basis=ankles[i].basis
  var side=2.*i-1.
  # The gripping hand travels down exactly as far as the pail rises.
  # The free hand arcs to the outside to pass it without intersecting.
  var holding=beat%2==i
  var lift=(1.-progress) if holding else progress
  var height=1.119*size0+.075+(lift-.5)*(HIGH-LOW)/3.
  var opening=0. if holding else pull
  if t<HAUL:
   var feed=clampf((t-.97)/.76,0.,1.)
   height=lerpf(1.16*size0+.06+side*.072+.081*sin(TAU*feed),height,smoothstep(1.54,HAUL,t))
  var goal=LINE+U*height+Vector3(side*.118,.0,.051)*opening
  var close=opening<.36
  if i==1:
   var near=smoothstep(.72,.92,pail.position.z)
   var follow=guide*lerpf(near,1.,adult)
   var edge=pail.transform*Vector3(.025,.215,.141)
   edge.z=maxf(edge.z,1.36+.18*adult-.628*size0)
   goal=goal.lerp(edge,follow)
   goal.x+=.102*sin(follow*PI)
   close=close and follow<.08
  _pose_hand(g,i,base.to_global(goal),mix0,close)
 g.finish_clothes(m)

func camera(g,_dt):
 if elapsed<=0. or not busy:return
 # Cut only once the actor is in place. Look down over the coping as the
 # pail submerges, then follow it up. Free look settings are untouched.
 var t=elapsed
 var dip=smoothstep(.5,1.82,t)-smoothstep(2.08,TOP+.28,t)
 var scale0=g.hero.profile.height/178.
 var focus=Vector3(.039,.965+.52*(scale0-1.)-.29*dip,1.035-.28*dip)
 var eye=Vector3(1.42+.02*dip,1.682+.87*dip,1.044-.26*dip)
 g.hero.root.visible=true
 g.cam.global_position=base.to_global(eye)
 g.cam.look_at(base.to_global(focus),U)
