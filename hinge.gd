extends RefCounted

# A door is moved by the character using it. The exterior and cabin pulls
# are separate fittings on the same moving leaf. All dimensions are local
# metres, in a common +X passenger-side frame before mirroring.
const FIT={
 "matador":[Vector3(.061,.181,-.768),Vector3(-.099,.141,-.390),Vector2(1.65,-.078)],
 "taxi":[Vector3(.060,.218,-.660),Vector3(-.086,.099,-.275),Vector2(1.50,-.932)],
 "saloon":[Vector3(.038,.201,-.671),Vector3(-.086,.094,-.305),Vector2(1.50,-.028)],
 "jeep":[Vector3(.047,.033,-.581),Vector3(-.080,.011,-.349),Vector2(1.51,-.391)],
 "lorry":[Vector3(.095,.258,-.836),Vector3(-.149,.233,-.399),Vector2(1.88,.90)]}
# Measured in the F307 body frame, separate from its side-entry bench.
const VAN_FRONT=Vector3(.439,.393,1.263)
const VAN_BENCH=Vector3(.451,.339,.172)
const VAN_CAB=[Vector3(.033,.204,-.80),Vector3(-.132,.213,-.396),Vector2(1.626,.978)]
const SWING=1.24
const U=Vector3.UP

static func reflect(p:Vector3,side:float)->Vector3:
 return Vector3(p.x*side,p.y,p.z)

static func plan(art,kind,side,y,seat,size,transit,manual=false):
 var hinge=art.get_node("RearL" if kind=="taxi" else ("FrontR" if side<0 else "FrontL"))
 var fit=FIT[kind]
 if kind=="matador" and seat.z>.8:
  fit=VAN_CAB
  if side>0.:hinge=art.get_node("CabL")
  transit=maxf(2.714,transit)
 var bar=reflect(fit[0],side)
 var inner=reflect(fit[1]+Vector3(0,0,.048),side)
 var pull=reflect(hinge.position+bar,side)
 var entry=fit[2]
 var outside=Vector3(pull.x+.407,y,pull.z-.293)
 var curb=Vector3(entry.x*side,y,entry.y)
 var outer=1.61 if kind=="lorry" else 1.48
 var inner_time=1.26 if kind=="lorry" else 1.12
 var skip=not manual and absf(hinge.rotation.y)>1.
 if skip:outer=0.
 if manual:
  inner_time=0.
  transit=0.
 return {"art":art,"kind":kind,"side":side,"seat":seat,"size":size,"hinge":hinge,"outside":bar,"inside":inner,
 "start":curb if skip else reflect(outside,side),"curb":curb,"door":outer,"transit":transit,"pull":inner_time,
 "duration":outer+inner_time+transit,"manual":manual,"grip":0.,"phase":"","gap":0.,"progress":0.}

static func swing(g,h,openness):
 var hinge=h.hinge
 var old=absf(hinge.rotation.y)
 hinge.rotation.y=-h.side*openness*(1.32 if h.kind in ["taxi","lorry"] else SWING)
 if h.kind=="jeep":g.open_side=int(h.side) if openness>.001 else 0
 if old>.00001 and openness==0.:g.contacts.emit(g,"latch",hinge.global_position,-7.)
 if old==0. and openness>.0:g.contacts.emit(g,"latch",hinge.global_position,-16.)

static func handle(g,m,h,target,w,pole,inside0=false):
 var i=0 if h.side>0. else 1
 var shoulder=m.arms[i].global_position
 var size=m.root.global_basis.get_scale().x
 var normal=h.hinge.global_basis.x.normalized()*h.side*(-1. if inside0 else 1.)
 var up=h.art.global_basis.y.normalized()
 var center=target+normal*((.036 if inside0 else .034)*size)+up*(.021*size if inside0 else 0.)
 var down=(-up*.935-normal*.36).normalized()
 var aim=(center-shoulder).normalized()
 # The wrist stays on the rider's side of the panel. The fingers curl down
 # over the rail and the width of the palm follows the bar as it swings.
 down=down.lerp(aim,.205).normalized()
 var across=down.cross(normal)
 if across.length_squared()<.00001:across=h.hinge.global_basis.z
 across=across.normalized()*(1. if not inside0 else -1.)*h.side
 var digits=Basis((-down).cross(across),-down,across)
 var elbow_base=m.arms[i]
 var fore=m.fore[i]
 var wrist=m.hands[i].global_position
 var goal=center-down*.052*size
 var to=goal-shoulder
 var stretch=clampf(to.length()-.505*size,0.,.060*size)
 elbow_base.global_position+=to.normalized()*stretch*w
 shoulder=elbow_base.global_position
 var grip=wrist.lerp(goal,w)
 var joint=g.limb_joint(shoulder,grip,pole,.284*size,.23*size)
 var enter=smoothstep(0.,.42,w)
 g.aim_down(elbow_base,joint-shoulder,size,enter)
 g.aim_down(fore,grip-joint,size,enter)
 var local=fore.global_basis.orthonormalized().inverse()*digits
 m.hands[i].basis=m.hands[i].basis.slerp(local,w)
 h.grip=w
 h.target=center
 h.gap=m.hands[i].to_global(-U*.052).distance_to(center)

static func exterior(g,m,h,t,dt,closing=false):
 var side=h.side
 var art=h.art
 var leaf=h.hinge
 var start=reflect(h.start,side)
 var end=reflect(h.curb,side)
 var fraction=smoothstep(.219,.719,t)
 swing(g,h,fraction)
 var at=reflect(leaf.transform*h.outside,side)
 var low=1.-smoothstep(.82,1.24,at.y-start.y)
 var use_hand=smoothstep(.012,.205,t)*(1.-smoothstep(.398,.536,t))
 # On departure press the trailing edge, following it through the swing.
 var pushing=smoothstep(.31,.546,t)*(1.-smoothstep(.712,.911,t)) if closing else 0.
 if closing:use_hand=smoothstep(.016,.199,t)*(1.-smoothstep(.72,.917,t))
 var back=smoothstep(.255,.642,t)
 var round_tip=smoothstep(.588,.994,t)
 var span=absf(h.outside.z)
 var z0=start.z
 var body=start
 # Retreat as the latch travels outward, then step around the trailing edge.
 body.x+=span*.86*back
 body.z-=.093*back
 body=body.lerp(end,round_tip)
 var facing=PI*.5+.215*sin(PI*back)+.385*back*(1.-round_tip)
 var tip={"matador":.962,"jeep":.721,"saloon":.903,"taxi":.927,"lorry":1.032}[h.kind]
 var edge=Vector3(.031*side,h.outside.y,-tip)
 var corner=reflect(leaf.transform*edge,side)
 var follow=corner+Vector3(.188,0,-.456)
 follow.y=start.y
 var adjust=follow-body
 if closing:
  body+=adjust*pushing
  facing=lerpf(facing,PI*.5+.66,pushing)
 var frame=Basis(U,facing)
 var f=Vector3(-cos(facing-PI*.5),0,sin(facing-PI*.5))
 var k1=Vector3(start.x+span*.48,start.y,z0-.089)
 var k2=Vector3(start.x+span*.86,start.y,z0-.123)
 var ankles=[]
 for j in 2:
  var signum=j*2.-1.
  var sep=Vector3(.096*signum,0,0)
  var p0=start+Basis(U,PI*.5)*sep
  var p1=(k1 if j==1 else k2)+Basis(U,PI*.5+.29)*sep
  if h.kind=="saloon" and j==0:p1.x+=.083
  if h.kind=="lorry" and j==0:p0.x+=.066
  var p2=end+Basis(U,PI*.5)*sep
  var a=smoothstep(.154 if j==1 else .317,.33 if j==1 else .527,t)
  var b=smoothstep(.59 if j==1 else .785,.791 if j==1 else .995,t)
  var p=p0.lerp(p1,a).lerp(p2,b)
  if closing:p+=adjust*pushing*.89
  p.y+=.061*(sin(PI*a)+sin(PI*b))
  ankles.append(p)
 var hip=body+U*(.731-.087*low*use_hand-.022*sin(PI*back))
 var lean=(.082+.147*low)*use_hand
 if h.kind=="saloon":lean*=.19
 hip+=f*(.023*use_hand)
 for j in 2:
  var d=hip+frame*Vector3(.104*(2*j-1),0,0)-ankles[j]
  hip.y=minf(hip.y,ankles[j].y+.061+sqrt(maxf(.14,.701*.701-d.x*d.x-d.z*d.z)))
 g.pose(m,dt,0.)
 m.root.global_transform=art.global_transform*Transform3D(Basis(U,facing*side),reflect(hip-U*.754,side))
 m.body.rotation=Vector3(-lean,0,0)
 m.body.position=U*.754-m.body.basis*(U*.79)
 m.head.rotation=Vector3(-.29*low*use_hand,.176*side*use_hand,0)
 for i in 2:
  var j=i if side>0 else 1-i
  g.plant(m,i,art.to_global(reflect(ankles[j]+U*.061,side)),art.global_basis*reflect(f,side))
  m.arms[i].rotation=Vector3(.078,0,(2*i-1)*.114)
  m.fore[i].rotation=Vector3(.321,0,-(2*i-1)*.094)
 var grip=leaf.to_global(h.outside)+leaf.global_basis.x*side*.003
 if closing:grip=grip.lerp(leaf.to_global(edge),smoothstep(.32,.535,t))
 handle(g,m,h,grip,use_hand,art.global_basis*Vector3(.89*side,-.97,.475))
 h.phase="outside"

static func inside(g,m,h,t,dt):
 var art=h.art
 var side=h.side
 var size=h.size
 var grip_w=smoothstep(0.,.276,t)*(1.-smoothstep(.747,.998,t))
 var angle=1.-smoothstep(.279,.773,t)
 swing(g,h,angle)
 var point=h.hinge.transform*(h.inside-Vector3(.004*side,0,0))
 var target=art.to_global(point)
 var i=0 if side>0 else 1
 # Lean the chest toward the grab bar until the near shoulder is in reach.
 # Use a small hip pivot along the seat, keeping both soles on the deck.
 var p=h.seat+U*.101*size
 var mode=h.kind
 g.StepIn.place(g,m,art,h.curb,h.seat,size,1.,false,dt,mode,side)
 var basis0=Basis(U,PI)
 var offset=Vector3.ZERO
 var rotation=Basis.IDENTITY
 var arm=m.arms[i].position-U*.79
 var pull=reflect(point-p,side)
 var advance=clampf(pull.z*1.02,.08,.374)
 var lean=clampf(pull.x*.79+.21,.46,.9)
 var weight=smoothstep(.0,.257,t)*(1.-smoothstep(.752,1.,t))
 var slide=Vector3(.135*side,-.006,.033)
 var prev_dist=1000.
 for n in 17:
  var k=n/16.
  var aim=Basis(U,-side*advance*.69*k)*Basis(Vector3.RIGHT,advance*k)*Basis(Vector3.BACK,-side*lean*k)
  var handbase=p+slide*k+aim*basis0*arm*size
  var dist0=handbase.distance_to(point)
  if dist0<.521*size or n==16:
   var u=clampf((prev_dist-.521*size)/maxf(prev_dist-dist0,.0001),0.,1.)
   var q=maxf(.0,k-(1.-u)/16.)*weight
   offset=slide*q
   rotation=Basis(U,-side*advance*.69*q)*Basis(Vector3.RIGHT,advance*q)*Basis(Vector3.BACK,-side*lean*q)
   break
  prev_dist=dist0
 m.body.basis=basis0.inverse()*rotation*basis0
 m.body.position=U*.101-m.body.basis*(U*.79)+basis0.inverse()*offset/size
 m.head.rotation=Vector3(-.202*weight,.59*side*weight,-.27*side*weight)
 g.StepIn.seated(g,m,art,h.seat,size,mode,side)
 if mode=="jeep" and side<0:
  var wheel=art.get_node("Steering")
  for j in 2:g.grasp(m,j,wheel.to_global(Vector3.RIGHT*(.18 if j==0 else -.18)),1.)
 else:g.rest_lap(m)
 if mode=="saloon":
  # Pull the shoulder back under the window frame as the latch meets the jamb.
  m.arms[i].position.x+=.037*smoothstep(.61,.724,t)*(1.-smoothstep(.82,.977,t))
 handle(g,m,h,target,grip_w,art.global_basis*Vector3(-.31*side,-.6,-.98),true)
 h.phase="inside"

static func play(g,m,h,elapsed,out,dt):
 var time=clampf(h.duration-elapsed if out else elapsed,0.,h.duration)
 var prev=h.progress
 h.grip=0.
 h.gap=0.
 if h.manual or (h.door>0. and time<h.door):
  h.progress=0.
  exterior(g,m,h,time/h.door,dt,out)
 elif time<=h.door+h.transit:
  swing(g,h,1.)
  h.phase="step"
  h.progress=clampf((time-h.door)/h.transit,0.,1.)
  g.StepIn.place(g,m,h.art,h.curb,h.seat,h.size,h.progress,out,dt,h.kind,h.side)
 else:
  h.progress=1.
  inside(g,m,h,(time-h.door-h.transit)/h.pull,dt)
 g.contacts.contacts(g,h.kind,prev,h.progress,m)

