extends RefCounted
# Action targets are in body-size units in the root frame. The rig rotates
# around the pelvis while the soles and any support hand stay independent.
const U=Vector3.UP
const X=Vector3.RIGHT
const F=Vector3.FORWARD
const Sole=preload("res://sole_contact.gd")

static func torso(m,hip,angles,look):
 m.body.rotation=angles
 m.body.position=hip-m.body.basis*m.hips.position
 m.head.rotation=look
 m.grounded=[null,null]
 m.gait=0.

static func foot(g,m,i,at,yaw=0.,pitch=0.):
 var frame=m.root.global_basis*Basis(U,yaw)
 g.plant(m,i,m.root.to_global(at),-frame.z)
 m.feet[i].global_basis=frame*Basis(X,pitch)

# A true half-kneel. Keep the front sole flat, roll onto the rear toe and
# put the rear knee down with the shin at the angle imposed by that toe.
static func kneel(g,m,t,w):
 var stride=smoothstep(0.,.61,w)
 var sink=smoothstep(.08,1.,w)
 var curl=-1.22*smoothstep(.18,.89,w)
 var side=.04*sin(t*10.)*sink
 var hip=Vector3(-.043*sink,lerpf(.758,.376,sink)-.031*pow(sin(PI*w),2),.038*sink)
 torso(m,hip,Vector3(-.16*w-.72*sink,.12*sink+side,-.065*sink),Vector3(-.22*w,.12*w,-.07*w))
 var rear_y=Sole.support(m.profile,curl)
 var rear_hip=hip+m.body.basis.x*.104
 var knee_z=rear_hip.z-sqrt(.355*.355-pow(.376-.0035-.075,2))
 var heel_z=knee_z+sqrt(.355*.355-pow(rear_y-.075,2))
 var lift=.07*sin(PI*stride)
 foot(g,m,0,Vector3(-.116-.1*stride,.061+lift,-.314*stride),.16*stride)
 # A small lateral offset opens room for the reaching arm.
 foot(g,m,1,Vector3(.112-.051*sink,rear_y,heel_z*sink+.073*sin(PI*w)),-.046*w,curl)
 m.lap_mix=0.
 m.work_squat=smoothstep(.21,.94,w)

# Place each knee on the intersection of the two fixed-length leg segments
# around its ankle. Open the knees before drawing the heels underneath.
static func floor_legs(m,w):
 m.floor_pose=w
 var pivot=m.body.position+m.body.basis*m.hips.position
 for i in 2:
  var s=i*2.-1.
  var open=smoothstep(.09,.72,w)
  var tuck=smoothstep(.44+.09*i,.925+.075*i,w)
  var step=smoothstep(.035,.46,w)
  var ankle=Vector3(s*(.126+.052*step),.061,-.039*s-.099*step)
  ankle=ankle.lerp(Vector3(-s*.033,.063,-.206-.19*i),tuck)
  ankle.y+=.062*sin(tuck*PI)
  var hip=pivot+m.body.basis*X*.104*s
  var ray=ankle-hip
  var pole=Vector3(s*(.092+1.36*open),.04+(.326+.123*i)*open,-1.+.67*open)
  var bend=(pole-ray.normalized()*pole.dot(ray.normalized())).normalized()
  var knee=hip+ray*.5+bend*sqrt(maxf(0.,.355*.355-.25*ray.length_squared()))
  var upper=Basis(Quaternion(Vector3.DOWN,(knee-hip).normalized()))
  var shin=Basis(Quaternion(Vector3.DOWN,(ankle-knee).normalized()))
  m.legs[i].basis=m.body.basis.transposed()*upper
  m.knees[i].basis=upper.transposed()*shin
  m.feet[i].basis=shin.transposed()*Basis(U,s*((1.723-.74*i)*tuck-.115*(1.-tuck)))*Basis(X,.055*tuck)

# Lay the palm on the fabric over this knee. The two knees settle at
# different heights, so a fixed target can bury one hand in the lap.
static func floor_palm(g,m,i,amount=1.):
 if amount<=0. or m.profile.bottom not in [0,1,2,5]:return
 var s=i*2.-1.
 var frame=m.root.global_basis
 var size0=frame.get_scale().x
 var arc=sin(PI*amount)
 var wrist=m.knees[i].global_position+frame*Vector3(s*(.052*arc-.036),.17-.012*i+.136*arc,.069)
 var arm=m.arms[i]
 var fore=m.fore[i]
 var elbow=g.limb_joint(arm.global_position,wrist,frame*Vector3(s*1.1,-.55,.29),.284*size0,.23*size0)
 g.aim_down(arm,elbow-arm.global_position,size0,amount)
 g.aim_down(fore,wrist-elbow,size0,amount)
 var digits=Vector3(-s*.34,-.096,-.94).normalized()
 var side=digits.cross(U).normalized()
 var normal=side.cross(digits).normalized()
 var palm=frame.orthonormalized()*Basis(normal*s,-digits,side*s)
 var local_palm=fore.global_basis.orthonormalized().inverse()*palm
 m.hands[i].basis=m.hands[i].basis.slerp(local_palm,amount)

static func floor_sit(g,m,w):
 var balance=sin(PI*w)
 var prop=smoothstep(.14,.73,w)-smoothstep(.75,1.,w)
 var drop=smoothstep(.015,.939,w)
 var gather=smoothstep(.35,.96,w)
 var hip=Vector3(-.067*prop,lerpf(.758,.13,drop),.128*balance)
 var lean=-.108*w-.784*sin(PI*smoothstep(0.,.82,w))
 torso(m,hip,Vector3(lean,-.19*prop,.29*prop),Vector3(-.10*w-.21*prop,.32*prop,-.19*prop))
 floor_legs(m,w)
 m.lap_mix=gather
 m.work_squat=.71*sin(PI*smoothstep(.03,.94,w))
 for i in 2:
  var s=2.*i-1.
  var hand=Vector3(s*.257,.73,-.116).lerp(Vector3(s*.287,.245,-.193),drop)
  if i==0:
   hand=hand.lerp(Vector3(-.454,.078,.139),prop)
   if m.profile.bottom in [0,1,2,5]:
    hand+=Vector3(-.117,.125,0.)*sin(PI*prop)
  else:
   hand+=Vector3(.116,.235,-.533)*balance
  g.reach_hand(m,i,m.root.to_global(hand))
  floor_palm(g,m,i,smoothstep(.655,.924,w) if i else smoothstep(.79,1.,w))

# Weight moves over the feet before the pelvis leaves or reaches a seat.
# The last part of the descent relaxes the shoulders, not the knees.
static func sit(g,m,w,hip,rising=false,table=false):
 var s=m.root.to_local(hip)
 var impulse=sin(PI*w)
 var load=smoothstep(.025,.59,w)-smoothstep(.65,1.,w)
 var tilt=(-.89 if rising else -.70)*load-.119*w
 var crouch=Vector3(.042*impulse,-.105*impulse,.057*impulse)
 torso(m,s+crouch,Vector3(tilt,.13*load,-.072*w),Vector3(-.054*w+.43*load,-.19*load,.048*w))
 m.lap_mix=smoothstep(.075,.93,w)
 for i in 2:
  var side=2.*i-1.
  var place=Vector3((.115+.043*w)*side,lerpf(.061,-.358,w),-(.354+.054*side)*w)
  if table:place.z=-.343*w
  # Follow the hip target even when the NPC's navigation root is outside the seat.
  place+=s-U*lerpf(.758,.101,w)
  foot(g,m,i,place,-side*.152*w)
  var hand=Vector3(side*.233,.75,-.091).lerp(Vector3(side*.182,.246,-.277),w)
  hand+=s-U*lerpf(.758,.101,w)
  hand+=Vector3(.021*side,.144,-.471)*impulse
  if i==0 and not table:
   hand=hand.lerp(s+Vector3(-.29,-.036,.016),smoothstep(.22,.81,w))
  g.reach_hand(m,i,m.root.to_global(hand))
 if not table:
  g.rest_lap(m,smoothstep(.77,1.,w))
