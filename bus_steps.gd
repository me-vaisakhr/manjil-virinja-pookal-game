extends RefCounted

# Art coordinates. Each mark is a new supporting foot, never a pelvis waypoint.
# Reverse the order for alighting, with the soles facing out and the opposite
# arm on the rail. All times are absolute so skipped frames cannot drift.
const UP=Vector3.UP
const DECK=.8915
const FORWARD=Vector3.FORWARD

# Keep the curb, rail and tread times in pose space. Allow a longer
# walk up the aisle to the forward bench when using the aft entrance.
static func progress(art,seat,t):
 if preload("res://coach_door.gd").entry(art)>0.:return t
 var a=.408 if seat.x>0. else .46
 var b=.773 if seat.x>0. else .731
 var across=.796 if seat.x>0. else .758
 if t<=a:return .546*t/a
 if t<=b:return lerpf(.546,across,(t-a)/(b-a))
 return lerpf(across,1.,(t-b)/(1.-b))

static func _mark(t,x,y,z,yaw):
 return [t,Vector3(x,y,z),yaw]

static func _track(entry:Vector3,seat:Vector3,out:bool,door:float):
 var sign0=signf(seat.x)
 var yaw=-PI*.5 if out else PI*.5
 var shift=-.017 if out else .076
 var turn=PI if out==(door>0.) else 0.
 var aisle=door-signf(door)*.147
 var q=[]
 var curb=Vector3(1.48,entry.y,door)
 var approach=curb-entry
 var heading=yaw
 if approach.length()>.22:
  heading=atan2(-approach.x,-approach.z)+(PI if out else 0.)
 var n=clampi(ceili(approach.length()/.46),2,6)
 q.append([-.12,entry,heading])
 q.append([0.,entry,heading])
 for j in range(1,n):
  var u=float(j)/n
  var p=entry.lerp(curb,1.-pow(1.-u,1.433))
  p.x=maxf(p.x,1.48+.355*sin(PI*u)*smoothstep(.17,.682,absf(approach.z)))
  q.append([.15*u,p,lerp_angle(heading,yaw,smoothstep(.22,1.,u))])
 q.append([.15,curb,yaw])
 # The front safety strip is 11.5 mm above the tread. Place a sandal over
 # it with the toe clear of the following vertical riser.
 for j in 3:
  q.append(_mark([.235,.322,.402][j],1.105-.224*j+shift,.3995+.194*j,door,yaw))
 q.append(_mark(.474,.331,DECK,door-.003,yaw))
 q.append(_mark(.546,.09,DECK,aisle,lerp_angle(yaw,turn,.67)))
 var row=seat.z+.361
 var across=.689 if sign0>0 else .739
 var count=ceili(absf(aisle-row)/.36) if door<0. else (2 if sign0>0 else 6)
 if door<0.:across=.796 if sign0>0 else .758
 for j in range(1,count+1):
  var u=float(j)/count
  var h=turn
  if j==count and not out:h=-sign0*(2.19 if door<0. else .945)
  q.append(_mark(lerpf(.546,across,u),0.,DECK,lerpf(aisle,row,u),h))
 # Approach the space between the benches, turn then shuffle both feet
 # parallel before lowering onto the cushion.
 var sit_face=-sign0*PI
 for j in 4:
  var h=sit_face
  if j<2:h=lerp_angle(turn,sit_face,[.9,.968][j])
  q.append(_mark(lerpf(across,.884,(j+1)*.25),sign0*[.322,.341,.761,.761][j],DECK,row,h))
 q.append(_mark(1.03,seat.x,DECK,row,sit_face))
 return q

static func _foot(mark,i,size0,scale0):
 # Curb and stair stance widths are set at contact. Character scaling
 # changes the ankle height, never the planted sandal's lateral position.
 var at_contact=lerpf(1.,scale0,smoothstep(.07,.345,mark[0]))
 return mark[1]+Basis(UP,mark[2])*Vector3((i*2.-1.)*.104*at_contact,.061*size0,0)

static func _swing(a,b,u):
 var h=b.y-a.y
 var foot=a.lerp(b,smoothstep(.0,1.,u))
 if h>.069:
  # Lift first. On these narrow treads advancing the toe before it is
  # above the next nosing would sweep through the riser during toe-off.
  foot=a.lerp(b,smoothstep(.304,.99,u))
  foot.y=a.y+h*smoothstep(0.,.669,u)+.073*sin(PI*u)
 else:
  foot.y+=.069*sin(PI*u)
 return foot

# The outer pole carries the first load. The free hand takes the opposite
# jamb, then trades it for the aisle post. On descent the order reverses.
# A parcel stays tucked under the free arm until the aisle handover.
static func _second_rail(g,m,art,i,t,out,size,rear):
 var parcel=m.has("market_parcel") and m.market_parcel.visible
 var hold=smoothstep(.12 if out else .098,.232 if out else .193,t)
 if parcel:hold=smoothstep(.315,.407,t)
 var w=hold*(1.-smoothstep(.46,.537,t))
 if w<=0.:return
 var arm=m.arms[i]
 var fore=m.fore[i]
 var hand=m.hands[i]
 var side=2.*i-1.
 var up=art.global_basis.y.normalized()
 # Slide between the knuckle-height section and the upper part of the
 # vertical post as weight moves from the first tread to the second.
 var slide=1. if parcel else smoothstep(.316,.409,t)
 var release=sin(PI*slide)
 var post=Vector3(1.132,1.36+.335*smoothstep(.231,.324,t),-3.742 if rear else 1.498)
 post=post.lerp(Vector3(.442,1.81,-3.742 if rear else 1.502),slide)
 # Let go and pass inside the crossbar, rather than moving through it.
 post.z-=release*.131
 post.y-=release*.053
 var bar=art.to_global(post)
 var toward=(bar-arm.global_position).slide(up).normalized()
 var digits=(toward*.68+art.global_basis.z*.49+art.global_basis.x*(.43 if out else -.43)).normalized()
 var across=digits.cross(up).normalized()
 var basis=Basis(across,-digits,-up)
 var wrist=bar+across*side*(lerpf(.026,.018,slide)+.021*size)-digits*.061*size
 # Blend the wrist *position* through the reach. Blending rotations
 # can flip an elbow when the forearm reaches directly overhead.
 var offset=wrist-arm.global_position
 wrist=hand.global_position.lerp(arm.global_position+offset.limit_length(size*.513),w)
 var pole=m.root.global_basis*Vector3(.54*side,-1.,.53)
 var elbow=g.limb_joint(arm.global_position,wrist,pole,.284*size,.23*size)
 g.aim_down(arm,elbow-arm.global_position,size)
 g.aim_down(fore,wrist-elbow,size)
 var local=fore.global_basis.orthonormalized().inverse()*basis
 hand.basis=hand.basis.slerp(local,w)
 preload("res://hand_form.gd").flex(hand,.22*sin(PI*w)+.2*release,.78*smoothstep(.48,1.,w)*(1.-release))

static func place(g,m,art,entry:Vector3,seat:Vector3,scale0:float,t:float,out:bool,dt:float):
 t=clampf(t,0.,1.)
 var size0=lerpf(1.,scale0,smoothstep(.07,.345,t))
 var sit=smoothstep(.876,.998,t)
 var deep=sin(PI*smoothstep(.832,.994,t))
 var pivot=seat
 var face=PI
 var target=[Vector3.ZERO,Vector3.ZERO]
 var heading=[PI,PI]
 var swing=0.
 var climb=smoothstep(.117,.232,t)*(1.-smoothstep(.427,.552,t))
 var crouch=smoothstep(.284,.502,t)*(1.-sit)
 var support=0
 if t>=.884:
  var end_point=seat+Vector3(0.,DECK-seat.y,.361)
  pivot=end_point
  for i in 2:target[i]=_foot([1.,end_point,PI],i,size0,scale0)
 else:
  var q=_track(entry,seat,out,g.bus_entry(art))
  var k=1
  while q[k+1][0]<t:k+=1
  var a=q[k-1]
  var b=q[k]
  var c=q[k+1]
  var phase=(t-b[0])/(c[0]-b[0])
  var u=clampf((phase-.056)/.903,0.,1.)
  support=(q.size()-2-k+int(seat.x>0))%2
  var moving=1-support
  target[support]=_foot(b,support,size0,scale0)
  target[moving]=_swing(_foot(a,moving,size0,scale0),_foot(c,moving,size0,scale0),u)
  heading[support]=b[2]
  heading[moving]=lerp_angle(a[2],c[2],u)
  # The torso moves past the planted foot. Average pairs of foot strikes
  # to give continuous forward speed during the double-support interval.
  var prev=a[1].lerp(b[1],.5)
  var next=b[1].lerp(c[1],.5)
  pivot=prev.lerp(next,phase)
  var mid=lerp_angle(a[2],b[2],.5)
  face=lerp_angle(mid,lerp_angle(b[2],c[2],.5),phase)
  swing=(support*2.-1.)*sin(PI*phase)
  pivot+=Basis(UP,face)*Vector3.RIGHT*(swing*.027)
  # Step around the supporting shoe rather than crossing through it when
  # changing from the narrow tread to a sideways shuffle in the seat row.
  if t>.465 or t<.15:
   var side=Basis(UP,face)*Vector3.RIGHT*(moving*2.-1.)
   var gap=target[moving]-target[support]
   var widen=maxf(0.,.169-gap.dot(side))
   var pass0=smoothstep(0.,.245,minf(u,1.-u))
   target[moving]+=side*widen*pass0*(1.-smoothstep(.23,.457,gap.length()))
 pivot=pivot.lerp(seat,sit)
 var basis0=Basis(UP,face)
 m.root.global_transform=art.global_transform*Transform3D(basis0.scaled(Vector3.ONE*size0),pivot)
 g.pose(m,dt,0.,2 if sit>.94 else 0)
 var lean=(.173 if out else .352)*climb+.197*crouch+.359*deep+.064*sit
 # Check the next tread when climbing down. On the way in, lift
 # the chin towards the open aisle as the shoulders clear the jamb.
 var watch=smoothstep(.024,.151,t)*(1.-smoothstep(.441,.56,t))
 if t<.61:
  m.head.rotation.x=watch*(-.52 if out else lerpf(-.25,.34,smoothstep(.122,.313,t)))
  m.head.rotation.y=watch*(.16 if out else -.13)
 if m.has_wrap and watch>0.:m.bus_step=watch
 var roll=-swing*.038
 var breath=.0
 if m.has("rest"):breath=sin(TAU*m.rest)*.013*sit
 m.body.rotation=Vector3(-lean+breath,-.041*swing,roll)
 # Solve hip height from the lower reachable ankle. This delays the rise
 # until the trailing foot actually unloads. The deck is under a low roof.
 var hip=INF
 for i in 2:
  var joint=pivot+basis0*(m.body.basis*Vector3((i*2.-1.)*.104*size0,0.,0.))
  var diff=target[i]-joint
  var h=sqrt(maxf(.001,pow(.703*size0,2.)-diff.x*diff.x-diff.z*diff.z))
  hip=minf(hip,target[i].y+h)
 # Spread the push from each support leg across its stance. A raw maximum
 # reach solve alone would pop the hips up as soon as the heel breaks free.
 if t<.527:
  var push=lerpf(entry.y+.743,1.069,smoothstep(.237,.313,t))
  push+=.193*smoothstep(.322,.397,t)+.217*smoothstep(.401,.496,t)
  hip=minf(hip,push)
 hip=minf(hip,2.347-size0*(.993*cos(lean)+.115*sin(lean)))
 hip=lerpf(hip,seat.y+.101*size0,sit)
 m.body.position=UP*((hip-pivot.y)/size0)-m.body.basis*(UP*.79)
 m.wrap.visible=m.has_wrap and sit<.52
 m.lap_mix=sit
 for i in 2:
  var dir=art.global_basis*(Basis(UP,heading[i])*FORWARD)
  g.plant(m,i,art.to_global(target[i]),dir)
  var side=i*2.-1.
  var arm_swing=side*swing*(lerpf(.237,.123,climb))*(-1. if out else 1.)
  m.arms[i].rotation=Vector3(.077+arm_swing+lean,0.,side*.136)
  m.fore[i].rotation=Vector3(.284+climb*.185,0.,-.058*side)
  # The doorway stanchion is on the right when boarding. Transfer to
  # the opposite pole beside the conductor only while it is reachable.
  var outer=i==(0 if out else 1)
  var rear=g.bus_entry(art)<0.
  if not outer:
   if t<.537:_second_rail(g,m,art,i,t,out,size0,rear)
   continue
  var grip=Vector3(1.132,1.384,-4.638 if rear else .601)
  var w=smoothstep(.118,.193,t)*(1.-smoothstep(.329,.412,t))
  if w>.0:
   var hand=art.to_global(grip)
   var dist=m.arms[i].global_position.distance_to(hand)/size0
   g.grasp(m,i,hand,w*(1.-smoothstep(.557,.695,dist)))
 if t>=1.:g.inertia.apply_live(art,m,.86)
 if t>.794:g.rest_lap(m,smoothstep(.794,.952,t))
