extends RefCounted
# Local -Z points down the lane. The parent aligns the contact plane to the
# grade. The axle and both animals are posed from the same distance travelled.
const Craft=preload("res://craft.gd")
const Identity=preload("res://identity.gd")
const Work=preload("res://family_work.gd")
const Tail=preload("res://fauna_tail.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const TEAK=Color("895032")
const CANE=Color("bd8540")
const DARK=Color("422622")
const IRON=Color("393838")
const COIR=Color("d8b779")
const GREEN=Color("27665c")
const RED=Color("a33b24")
const BRASS=Color("dda545")
const RADIUS=.67
const YOKE=Vector3(0.,1.23,-1.62)
const SEAT=Vector3(0.,.89,.65)
const STRIDE=1.12
var root:Node3D
var cargo:Node3D
var sacks=[]
var driver
var oxen=[]
var wheels=[]
var reins=[]
var clock=0.
var roll=0.
var last_yaw=0.
var tracking=false
var pace=0.
var village
var fauna=preload("res://fauna.gd").new()

func build(g,parent:Node3D)->Node3D:
 village=g
 root=Node3D.new()
 root.name="Bullock cart"
 parent.add_child(root)
 var b=Craft.new()
 _timber(b)
 for s in [-1.,1.]:_wheel(b,s)
 _harvest(b)
 for i in 2:
  var s=2.*i-1.
  var ox=fauna.artist.make(root,"Ox",Vector3(.49*s,0.,-.85),1.17,Color("e5dbc6") if i==0 else Color("b9aaa0"))
  ox.merge({"nap":0.,"stride":.24*i,"walk":0.})
  oxen.append(ox)
  var line=[]
  b.rod(Vector3.ZERO,Z,.009,DARK,-1.,6)
  var rope=b.flush(root)
  line.append(rope)
  for j in 3:
   var segment=MeshInstance3D.new()
   segment.mesh=rope.mesh
   root.add_child(segment)
   line.append(segment)
  reins.append(line)
 _cartman(g)
 animate(0.,0.,true)
 return root

func _timber(b):
 # Deck boards, transverse bearers and through axle.
 for j in 11:
  b.box(Vector3((j-5)*.12,.852,1.53),Vector3(.116,.076,2.12),TEAK.lerp(CANE,.17+.16*sin(j*7.)))
 for z in [.59,1.52,2.47]:
  b.box(Vector3(0.,.767,z),Vector3(1.41,.106,.115),TEAK)
 b.rod(Vector3(-.98,RADIUS,1.52),Vector3(.98,RADIUS,1.52),.059,IRON)
 for s in [-1.,1.]:
  b.box(Vector3(.452*s,.704,1.53),Vector3(.091,.105,2.1),DARK)
  b.box(Vector3(.636*s,.852,1.53),Vector3(.068,.096,2.14),GREEN)
  b.box(Vector3(.673*s,.856,1.53),Vector3(.006,.014,2.1),BRASS)
  for j in 5:
   var p=Vector3(.625*s,.83,.545+j*.488)
   b.rod(p,p+U*.52,.035,CANE,.026)
   b.rod(p,p+U*.085,.04,IRON)
   b.rod(p+U*.487,p+U*.522,.029,RED)
   for k in 3:
    var knot=p+U*(.404+k*.017)
    b.rod(knot,knot+U*.015,.057,COIR,-1.,9)
  for y in [1.036,1.25]:
   b.rod(Vector3(.606*s,y,.48),Vector3(.606*s,y,2.59),.031,TEAK)
  # Flat cane slats at the back, with two iron corner straps.
  b.box(Vector3(.51*s,1.072,2.591),Vector3(.046,.416,.013),IRON)
  for y in [.928,1.19]:
   b.rod(Vector3(.51*s,y,2.59),Vector3(.51*s,y,2.607),.014,BRASS)
 for i in 3:b.box(Vector3(0.,.949+i*.12,2.55),Vector3(1.224,.109,.062),TEAK.lightened(.046*i))
 # The central tongue goes under the seat and rises between the animals.
 b.rod(Vector3(0.,.735,1.5),YOKE-U*.053,.068,TEAK,.052,10)
 b.rod(YOKE-X*.939,YOKE+X*.939,.066,CANE,-1.,12)
 for s in [-1.,1.]:
  var p=YOKE+X*s*.49
  b.rod(p-X*.16,p+X*.16,.087,RED,-1.,12)
  for h in [-1.,1.]:
   var pin=p+X*h*.209
   b.rod(pin+U*.103,pin-U*.449,.023,TEAK,.017)
   b.rod(pin-U*.445,pin-U*.413,.024,COIR)
   b.rod(pin-U*.43,p-U*.498,.015,DARK)
   b.rod(pin+U*.077,pin+U*.112,.027,BRASS)
  for k in 4:
   b.ring(YOKE+X*(s*(.011+.017*k))-U*.02,U,Z,.091,.011,COIR,10)
  b.rod(YOKE+X*s*.875,YOKE+X*s*.93,.07,GREEN)
  b.ring(YOKE+X*s*.801+U*.08,X,U,.035,.009,IRON,10)
 b.flush(root).name="Teak dray and neck yoke"

func _wheel(b,s):
 # A broad iron tyre receives the load. Painted felloes meet twelve
 # wooden spokes and a turned hub with a retaining pin on the outer face.
 for j in 36:
  var frame=Basis(X,(j+.5)*TAU/36.)
  var radial=frame.y
  b.box(radial*.616,Vector3(.086,.079,.112),TEAK.lightened(.043*(int(j/3)%2)),frame)
  b.box(radial*.659,Vector3(.096,.018,.117),IRON,frame)
  b.box(radial*.615+X*s*.044,Vector3(.007,.017,.111),BRASS,frame)
  if j%3==0:
   b.box(radial*.344,Vector3(.046,.49,.05),CANE,frame)
   b.box(radial*.153,Vector3(.059,.048,.063),RED,frame)
   b.rod(radial*.615+X*s*.042,radial*.615+X*s*.056,.014,DARK,-1.,6)
 b.rod(-X*s*.122,X*s*.122,.119,GREEN,.106,16)
 b.rod(X*s*.097,X*s*.126,.111,IRON,-1.,16)
 b.rod(X*s*.125,X*s*.152,.086,RED,.068,16)
 b.rod(X*s*.152,X*s*.176,.044,BRASS,-1.,12)
 b.rod(X*s*.165-U*.062,X*s*.165+U*.064,.009,IRON)
 var wheel=b.flush(root,Vector3(.814*s,RADIUS,1.52))
 wheel.name="Wheel"
 wheels.append(wheel)

func _harvest(b):
 # Compressed jute sacks have a gathered shoulder, tied mouth, stitched
 # side seam and a pair of dyed weaving stripes that follow the bulge.
 cargo=Node3D.new()
 cargo.name="Paddy sacks"
 root.add_child(cargo)
 for j in 3:
  for s in [-1.,0.,1.]:
   var p=Vector3(s*.38,.892,1.205+j*.452)
   var height=.66+.052*sin(j*4.+s*3.)
   var cloth=Color("caa06b").lightened(.074*(s+1.))
   var stripe=GREEN if j%2 else RED
   var last=[]
   for row in [[0.,.76],[.07,.95],[.17,1.],[.37,.986],[.63,.98],[.77,.92],[.87,.77],[.978,.155]]:
    var ring=[]
    for k in 16:
     var a=k*TAU/16.
     var v=Vector3(cos(a)*.187,0.,sin(a)*.222)
     ring.append(U*height*row[0]+v*row[1]+X*.026*s*row[0])
    if last:
     for k in 16:
      var l=(k+1)%16
      var pigment=stripe if k%8 in [1,6] else cloth
      b.face(last[k],ring[k],ring[l],last[l],pigment.darkened(.065*(k%2)))
     b.rod(last[4]+U*.005,ring[4],.005,DARK,-1.,4)
    else:
     for k in 16:b.face(ring[k],ring[(k+1)%16],Vector3.ZERO,Vector3.ZERO,cloth.darkened(.16))
    last=ring
   var end=U*height*.97+X*.026*s
   b.rod(end,end+U*.066+X*.034*cos(j*3.-s),.026,cloth,.049,9)
   b.rod(end,end+U*.023,.036,COIR)
   var sack=b.flush(cargo,p)
   sack.name="Sack%d"%(1+sacks.size())
   sacks.append(sack)

func _cartman(g):
 var state=g.rng.state
 var batch=g.b
 g.b=Craft.new()
 var p=Identity.preset(3)
 p.beard=1
 p.hair=3
 p.bottom=2
 p.tuck=true
 p.cloth=Color("325c69")
 p.trim=Color("d5b585")
 driver=g.person(Vector3.ZERO,p.shirt,p.cloth,0,false,0.,Identity.derive(p))
 g.cast.pop_back()
 g.b=batch
 g.rng.state=state
 driver.root.reparent(root,false)
 driver.root.name="Cart driver"
 driver.root.position=SEAT
 var work=Work.new()
 for i in 2:driver.hands[i].mesh=work._fist(driver,2.*i-1.)
 # A folded cotton thorthu around the brow, knotted above one ear.
 var b=Craft.new()
 var towel=Color("efe6c8")
 for j in 3:
  var prev
  for k in 21:
   var a=k*TAU/20.
   var edge=.215+j*.021+.012*sin(a)*(1-j)
   var point=preload("res://portrait.gd").scalp(p,edge,a)
   point+=Vector3(sin(a),0.,-cos(a))*.011
   if k>0:b.rod(prev,point,.018,towel.darkened(j*.064),-1.,6)
   prev=point
 b.egg(Vector3(.107,.218,.062),Vector3(.042,.045,.041),towel)
 for j in 2:
  var basis=Basis(X,-.28-.56*j)
  var knot=Vector3(.098,.215,.071)
  b.box(knot-basis.y*.071,Vector3(.031,.153,.033),towel,basis)
  b.box(knot-basis.y*.127,Vector3(.033,.01,.035),RED,basis)
 b.flush(driver.head).name="Thorthu"

func _drive(dt):
 var m=driver
 village.pose(m,dt,0.,2)
 var bump=sin(roll*3.)*pace
 m.body.rotation=Vector3(-.088+.013*bump,.024*sin(clock*1.08),.022*sin(roll*2.)*pace)
 m.body.position=U*.101-m.body.basis*(U*.79)
 m.head.rotation=Vector3(.021*bump,.14*sin(clock*.73),.025*sin(clock*.61))
 for i in 2:
  var side=i*2.-1.
  m.legs[i].rotation=Vector3(1.649,-side*.182,0.)
  m.knees[i].rotation.x=-1.455+.041*bump
  m.feet[i].rotation.x=-.12
  var grip=Vector3(side*.228,1.292+.026*pace*sin(clock*2.3+i),.211+.022*side*sin(clock*2.))
  var hand=root.global_basis*Basis(X,.24)
  var wrist=root.to_global(grip)-hand*Work.PALM*m.root.scale.x
  var arm=m.arms[i]
  var scale0=m.root.scale.x
  var elbow=village.limb_joint(arm.global_position,wrist,root.global_basis*Vector3(.65*side,-1.,.32),.284*scale0,.23*scale0)
  village.aim_down(arm,elbow-arm.global_position,scale0)
  village.aim_down(m.fore[i],wrist-elbow,scale0)
  m.hands[i].global_basis=hand.scaled(Vector3.ONE*scale0)
  # Lead each line through the outside eye of the yoke to the moving
  # halter. The hanging part gains slack while the team is resting.
  var eye=YOKE+Vector3(.801*side,.08,0.)
  var cheek=root.to_local(oxen[i].head.to_global(Vector3(.111*side,-.085,-.188)))
  var palm=root.to_local(m.hands[i].to_global(Work.PALM))
  var mid=palm.lerp(eye,.48)+X*(side*.076)-U*(.064+.072*(1.-pace))
  var points=[palm,mid,eye,cheek+Vector3(.15*side,.02,.15),cheek]
  for j in 4:
   var axis=points[j+1]-points[j]
   var basis=Basis(Quaternion(Z,axis.normalized())).scaled_local(Vector3(1.,1.,axis.length()))
   reins[i][j].transform=Transform3D(basis,points[j])
 village.finish_clothes(m)

func _ox(r,t,step):
 r.stride=fposmod(r.stride+step/STRIDE,1.)
 r.walk=pace
 var phase=r.stride*TAU
 var breath=sin(t*1.77)*.005
 r.body.position=U*(.763+breath+.012*pace*sin(phase*2.))
 r.neck.rotation.x=.274-.022*pace*sin(phase*2.)+.012*sin(t*1.51)
 r.head.rotation=Vector3(-.421+.067*pace*sin(phase*2.),.044*sin(t*1.73),.038*sin(t*1.21))
 r.jaw.rotation.x=-.058*(1.-pace)*(1.+sin(5.3*t))
 for i in 2:
  r.eyes[i].scale.y=maxf(.04,smoothstep(.01,.115,absf(fposmod(t,4.13)-2.)))
  r.ears[i].rotation.y=.5*sin(t*19.)*smoothstep(.85,1.,sin(t*2.37+i*1.96))
 Tail.pose(village,r,t,0.)
 # Four-beat walk. Both fore and hind hooves move back by exactly the
 # distance the cart advances during stance. Bend the hock only in swing.
 for j in 4:
  var leg=r.legs[j]
  var u=fposmod(r.stride+[0.,.5,.26,.76][j],1.)
  var swing=clampf((u-.60)/.40,0.,1.)
  var lift=sin(swing*PI)*pace
  var slide=(u-.30-smoothstep(0.,1.,swing))*STRIDE/r.height
  var hoof=leg.origin
  hoof.z+=slide+(.033 if leg.rear else -.028)
  hoof.y=.10+.102*lift-r.body.position.y
  var target=hoof
  var length0=.596
  var pole=Z
  if leg.rear:
   var fold=.215+.36*lift
   target+=Vector3(0.,cos(fold),sin(fold))*.197
   fauna.extend(leg.hock,target,hoof,.204)
   length0=.448
   pole=-Z
  length0=maxf(length0,leg.origin.distance_to(target)+.002)
  var knee=village.limb_joint(leg.origin,target,pole,length0*.536,length0*.464)
  fauna.extend(leg.upper,leg.origin,knee,.331)
  fauna.extend(leg.lower,knee,target,.321)
  leg.foot.position=hoof
  leg.foot.rotation.x=-.23*sin(swing*TAU)*pace

func animate(dt:float,speed:float,loaded:bool):
 clock+=dt
 cargo.visible=loaded
 var step=dt*speed
 pace=move_toward(pace,smoothstep(.0,.48,absf(speed)),dt*6.)
 roll=fposmod(roll-step/RADIUS,TAU)
 # The outside ox and tyre travel further on a bend. Limit the correction
 # when a journey resets or the rig re-enters view after streaming.
 var yaw=root.global_rotation.y
 var limit=absf(step)*.45
 var turn=clampf(angle_difference(last_yaw,yaw),-limit,limit) if tracking else 0.
 last_yaw=yaw
 tracking=absf(speed)>.001
 for i in 2:
  var travel=step+turn*wheels[i].position.x
  wheels[i].rotation.x=fposmod(wheels[i].rotation.x-travel/RADIUS,TAU)
  _ox(oxen[i],clock+i*2.49,step+turn*oxen[i].root.position.x)
 _drive(dt)
