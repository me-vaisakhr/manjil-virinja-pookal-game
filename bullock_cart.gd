extends RefCounted
# Local -Z points down the lane. The parent aligns the contact plane to the
# grade. The axle and both animals are posed from the same distance travelled.
const Craft=preload("res://craft.gd")
const Identity=preload("res://identity.gd")
const Work=preload("res://family_work.gd")
const Tail=preload("res://fauna_tail.gd")
const Cattle=preload("res://bovine_detail.gd")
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
const LEAD_LINKS=4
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
var on_road=false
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
  var ox=fauna.artist.make(root,"Ox",Vector3(.49*s,0.,-.85),1.17,Color("f6f1db") if i==0 else Color("e8e6da"))
  ox.merge({"nap":0.,"stride":.24*i,"walk":0.,"bells":[]})
  _harness(b,ox,s)
  oxen.append(ox)
  var line=[]
  b.rod(Vector3.ZERO,Z,.009,DARK,-1.,6)
  var rope=b.flush(root)
  line.append(rope)
  for j in LEAD_LINKS+1:
   var segment=MeshInstance3D.new()
   segment.mesh=rope.mesh
   root.add_child(segment)
   line.append(segment)
  reins.append(line)
 _cartman(g)
 animate(0.,0.,true)
 return root

# Trim the plank faces with tapered streaks rather than a single flat tint.
func _grain(b,at,tangent,along,half,span,col,seed):
 for i in 4:
  var p=at+tangent*half*.72*sin(i*1.66+seed)+along*span*.55*sin(seed+3.*i)
  var run=along*span*(.24+.19*cos(i*.9+seed))
  var width=tangent*half*(.046+.035*sin(seed*2.+i))
  b.face(p-run,p-width,p+run,p+width,col.darkened(.21) if i%2 else col.lightened(.14))

func _post(s,p,t):
 return p+Vector3(s*(.028*t+.086*t*t),.51*t,.018*t*sin(p.z*5.))

func _timber(b):
 # Worn planks with end grain and square iron nail heads at the bearers.
 for j in 11:
  var p=Vector3((j-5)*.12,.852,1.53)
  var wood=TEAK.lerp(CANE,.16+.14*sin(j*7.))
  b.box(p,Vector3(.116,.076,2.12),wood)
  _grain(b,p+U*.0386,X,Z,.058,1.06,wood,j*.84)
  for z in [.59,1.52,2.47]:
   b.box(Vector3(p.x,.891,z),Vector3(.013,.004,.015),IRON)
 for z in [.59,1.52,2.47]:
  b.box(Vector3(0.,.767,z),Vector3(1.39,.106,.115),TEAK.darkened(.16))
 b.rod(Vector3(-.94,RADIUS,1.52),Vector3(.94,RADIUS,1.52),.074,DARK,-1.,12)
 for s in [-1.,1.]:
  b.box(Vector3(.452*s,.704,1.53),Vector3(.091,.105,2.1),DARK)
  b.box(Vector3(.636*s,.843,1.53),Vector3(.068,.115,2.14),TEAK.darkened(.12))
  _grain(b,Vector3(.671*s,.843,1.53),U,Z,.057,1.06,TEAK,s)
  # Gunwales flare out above the sacks. Keep the inside faces of the
  # wheels clear of the staves and the full outside run open for lifting.
  var rails=[]
  for j in 5:
   var p=Vector3(.605*s,.83,.545+j*.488)
   var wood=TEAK.lerp(CANE,.17+.09*cos(j*3.08))
   for k in 3:
    b.rod(_post(s,p,k/3.),_post(s,p,(k+1)/3.),.032-.003*k,wood,.029-.003*k,7)
   b.rod(p,p+U*.073,.039,IRON)
   b.rod(_post(s,p,1.),_post(s,p,1.11+.06*sin(j*1.91)),.023,wood,.017,7)
   for k in 2:
    var t=.38+.48*k
    var joint=_post(s,p,t)
    var at=joint-X*s*.029
    if j:
     b.rod(rails[k],at,.021,TEAK.lerp(CANE,.2),.019,7)
     rails[k]=at
    else:rails.append(at)
    # Two narrow coir turns and a diagonal cinch.
    for h in [-1.,1.]:
     b.rod(joint-X*s*.012+U*h*.014,joint-X*s*.012+U*h*.023,.044,COIR,-1.,8)
    b.rod(joint+X*s*.029+Z*.017-U*.019,joint+X*s*.029-Z*.017+U*.019,.006,COIR)
  b.box(Vector3(.51*s,1.072,2.591),Vector3(.042,.416,.013),IRON)
  for y in [.928,1.19]:
   b.rod(Vector3(.51*s,y,2.59),Vector3(.51*s,y,2.607),.012,BRASS)
 for i in 3:
  var p=Vector3(0.,.949+i*.12,2.55)
  var wood=TEAK.lightened(.034*i)
  b.box(p,Vector3(1.224,.109,.062),wood)
  _grain(b,p+Z*.032,U,X,.054,.61,wood,3.41*i)
 # Two dark draw poles run between the pair. They separate to pass
 # either side of the seat support before meeting the axle.
 for s in [-1.,1.]:
  var shoulder=Vector3(.086*s,.868,.324)
  var end=YOKE+X*s*.086-U*.094
  b.rod(Vector3(.43*s,.701,1.52),shoulder,.059,DARK,.047,9)
  b.rod(shoulder,end-Z*.14,.047,DARK,.041,9)
  b.rod(shoulder+X*s*.046,end-Z*.14+X*s*.04,.005,TEAK,.003,5)
  for t in [.06,.51,.91]:
   var p=shoulder.lerp(end,t)
   b.rod(p-Z*.022,p+Z*.022,.05,IRON)
 b.rod(YOKE-X*.948,YOKE+X*.948,.07,TEAK,-1.,10)
 for s in [-1.,1.]:
  var p=YOKE+X*s*.49
  # Dark worn leather pads rest over the neck, forward of the hump.
  b.rod(p-X*.157,p+X*.157,.083,Color("72422c"),-1.,12)
  for h in [-1.,1.]:
   var pin=p+X*h*.209
   b.rod(pin+U*.109,pin-U*.449,.025,DARK,.017)
   b.rod(pin-U*.445,pin-U*.413,.024,COIR)
   b.rod(pin-U*.43,p-U*.498,.014,DARK)
   b.rod(pin+U*.077,pin+U*.112,.027,TEAK)
   for k in 3:
    var tie=pin+X*(h*(.027+.012*k))
    b.rod(tie-X*.005,tie+X*.005,.077,COIR,-1.,10)
  for k in 5:
   var at=YOKE+X*(s*(.04+.019*k))-U*.032
   b.ring(at,U*1.20,Z,.092,.011,COIR,9)
  b.rod(YOKE+X*s*.905,YOKE+X*s*.946,.073,IRON)
  b.ring(YOKE+X*s*.801+U*.08,X,U,.035,.009,IRON,10)
 b.flush(root).name="Teak dray and neck yoke"

# A continuous iron tyre shrunk onto eight joined wooden felloes. All
# section vertices are shared geometrically, avoiding a segmented saw edge.
func _wheel(b,s):
 var section=[[.569,-.034],[.58,-.049],[.647,-.049],[.653,-.056],[RADIUS,-.053],
  [RADIUS,.053],[.653,.056],[.647,.049],[.58,.049],[.569,.034]]
 for j in 48:
  var a=Basis(X,j*TAU/48.).y
  var d=Basis(X,(j+1)*TAU/48.).y
  var wood=TEAK.lerp(CANE,.12+.1*sin(floorf(j/6.)*3.7))
  for k in section.size():
   var lo=section[k]
   var hi=section[(k+1)%section.size()]
   var tint=IRON.lightened(.09 if k==4 else .01) if k in [2,3,4,5,6] else wood
   if k in [0,8]:tint=wood.lightened(.12)
   b.face(a*lo[0]+X*lo[1],d*lo[0]+X*lo[1],d*hi[0]+X*hi[1],a*hi[0]+X*hi[1],tint)
  if j%6==0:
   var basis=Basis(X,j*TAU/48.)
   var joint=a*.615+X*s*.05
   b.box(joint,Vector3(.006,.064,.077),IRON,basis)
   for side in [-1.,1.]:
    var nail=joint+basis.z*side*.023
    b.rod(nail,nail+X*s*.009,.008,BRASS,-1.,6)
 # Tapered spokes, a deep turned nave and the through pin.
 for j in 16:
  var frame=Basis(X,(j+.5)*TAU/16.)
  var ray=frame.y
  var wood=TEAK.lerp(CANE,.22+.16*sin(j*7.))
  b.rod(ray*.105,ray*.585,.036,wood,.023,6)
  b.rod(ray*.503,ray*.582,.023,wood,.034,6)
  b.rod(ray*.114,ray*.18,.043,wood,.034,6)
 b.rod(-X*s*.132,X*s*.048,.108,TEAK,.137,16)
 b.rod(X*s*.048,X*s*.138,.137,TEAK,.088,16)
 b.rod(X*s*.041,X*s*.066,.14,IRON,.136,16)
 b.rod(X*s*.119,X*s*.139,.101,IRON,.091,16)
 b.rod(X*s*.139,X*s*.173,.057,DARK,-1.,12)
 b.rod(X*s*.162-U*.071,X*s*.162+U*.071,.011,IRON)
 var wheel=b.flush(root,Vector3(.814*s,RADIUS,1.52))
 wheel.name="Wheel"
 wheels.append(wheel)

func _harness(b,ox,s):
 # The eye and the rein use the very same point on the moving cheek.
 var eye=Vector3(.11*s,-.098,-.209)
 ox.halter=eye
 b.ring(eye,U,Z,.029,.005,BRASS,12)
 b.rod(Vector3(.125*s,.006,-.038),eye,.011,Color("90412d"))
 b.rod(eye,Vector3(.096*s,-.102,-.261),.012,Color("783521"))
 b.rod(Vector3(.125*s,.006,-.038),Vector3(.089*s,.088,.008),.009,DARK)
 b.flush(ox.head).name="Halter"
 # A pair of small brass bells hang on each neck strap. Their short
 # leather loops are fixed under the sides of the collar.
 for h in [-1.,1.]:
  var p=Vector3(.108*h,-.127,-.3065)
  b.rod(Vector3.ZERO,-U*.055,.008,DARK)
  b.rod(-U*.051,-U*.078,.019,BRASS,.031,10)
  b.rod(-U*.078,-U*.097,.031,Color("bf8034"),.039,10)
  b.rod(-U*.097,-U*.104,.04,BRASS,-1.,10)
  b.rod(-U*.104,-U*.116,.011,IRON,-1.,6)
  var bell=b.flush(ox.neck,p)
  bell.name="Neck bell"
  ox.bells.append(bell)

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
 var cloth=b.flush(driver.head)
 cloth.name="Thorthu"
 preload("res://portrait.gd").fit(driver.head,cloth)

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
  var cheek=root.to_local(oxen[i].head.to_global(oxen[i].halter))
  var palm=root.to_local(m.hands[i].to_global(Work.PALM))
  var slack=1.-pace
  var bow=X*side*(.048+.021*slack)-U*(.034+.055*slack)
  var points=[palm]
  for j in range(1,LEAD_LINKS+1):
   var u=float(j)/LEAD_LINKS
   points.append(palm.lerp(eye,u)+bow*4.*u*(1.-u))
  points.append(eye.lerp(cheek,.56)+Vector3(.05*side,-.024-.022*slack,0.))
  points.append(cheek)
  for j in reins[i].size():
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
  r.bells[i].rotation.x=-r.neck.rotation.x+.25*pace*sin(phase*2.+.61*i)+.032*sin(t*1.9)
  r.eyes[i].scale.y=maxf(.04,smoothstep(.01,.115,absf(fposmod(t,4.13)-2.)))
  r.ears[i].rotation.y=.5*sin(t*19.)*smoothstep(.85,1.,sin(t*2.37+i*1.96))
 Cattle.weight(r,t)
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
  if on_road:
   # A rigid axle defines roll at the rear. Each hoof can land on
   # a different crossfall farther forward. Correct the sole vertically
   # before solving the knee, preserving stride, swing lift and the yoke.
   var clearance=U*(.10+.102*lift)
   var sole=r.body.to_global(hoof-clearance)
   var bed=village.tyre_height(sole.x,sole.z)
   sole.y+=clampf(bed-sole.y,-.21,.21)
   hoof=r.body.to_local(sole)+clearance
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
 Cattle.contact(r)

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
