extends RefCounted
# The household planner owns energy and elapsed village minutes. A short
# physical pause uses animation seconds and never changes a shift or meal.
const Hand=preload("res://hand_form.gd")
const Face=preload("res://portrait.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

static func _pulse(t,a,b,c,d):
 return smoothstep(a,b,t)-smoothstep(c,d,t)

# Keep the cooldown on the resident, not the streamed mesh. Start a digger's
# break only at a planted stroke. A resting stretch occurs once per break.
static func interval(a,t,ready=true):
 var energy=a.get("needs",{}).get("energy",1.)
 var key=a.task
 var seat=key=="Resting"
 var dig=key=="Working"
 var threshold=.67 if seat else (.51 if dig else .62)
 var cue=a.get("recovery")
 if not cue or cue.key!=key or t<cue.time or t-cue.time>1.:
  if energy>=threshold:return -1.
  var delay=7.+a.seed%4 if dig else .14*float(a.seed%3)
  cue={"key":key,"time":t,"next":t+delay,"start":-99.}
  a.recovery=cue
 cue.time=t
 if a.get("greet",0.)>0. or a.has("exchange") or a.get("walking",false):
  cue.start=-99.
  cue.next=maxf(cue.next,t+2.)
  return -1.
 if ready and t>=cue.next and energy<threshold:
  cue.start=t
  cue.next=INF if seat else t+16.+float(a.seed%7)+energy*22.
 var age=t-cue.start
 return age if age<3.8 else -1.

static func _lean(m,angles):
 var r=Basis.from_euler(angles)
 var centre=m.hips.position
 var change=Transform3D(r,centre-r*centre)
 m.body.transform=m.body.transform*change
 var undo=change.inverse()
 for leg in m.legs:leg.transform=undo*leg.transform

# Follow a curved wrist path in chest coordinates. Keep elbows outside the
# body and solve the palm independently so the wrist can cross the brow.
static func _arm(g,m,i,point,digits,normal,weight):
 if weight<=.0001:return
 var arm=m.arms[i]
 var fore=m.fore[i]
 var hand=m.hands[i]
 var side=i*2.-1.
 var bind=arm.basis*fore.basis*hand.basis
 var rest=m.body.to_local(hand.global_position)
 var wrist=rest.lerp(point,weight)+Vector3(.127*side,.0,-.189)*sin(PI*weight)
 var start=arm.basis*Vector3.DOWN
 var pole=start.lerp(Vector3(side*1.16,-.22,-.18),smoothstep(0.,.49,weight))
 var elbow=g.limb_joint(arm.position,wrist,pole,.284,.23)
 var upper=Basis(Quaternion(Vector3.DOWN,(elbow-arm.position).normalized()))
 var lower=Basis(Quaternion(Vector3.DOWN,(wrist-elbow).normalized()))
 var along=digits.normalized()
 var across=along.cross(normal).normalized()
 var palm=Basis(across.cross(along)*side,-along,across*side)
 arm.basis=upper
 fore.basis=upper.transposed()*lower
 var mid=Basis(X,PI*.51)
 var facing=bind.orthonormalized().slerp(mid,2.*weight) if weight<.5 else mid.slerp(palm,2.*weight-1.)
 hand.basis=(arm.basis*fore.basis).transposed()*facing
 Hand.flex(hand,.16*weight,.06*weight)

static func wipe(g,m,t):
 var w=_pulse(t,.45,1.24,2.12,2.87)
 if w<=0.:return
 var sweep=smoothstep(1.24,2.14,t)
 m.head.rotation+=Vector3(.096,.144*(.5-sweep),.056)*w
 var brow=Face._front(m.profile,0.,.204,.037)
 var centre=m.body.to_local(Face.point(m,brow))
 var target=centre+Vector3(.025+.109*sweep,.005,.0)
 var line=m.head.basis*Vector3(-1.,.17,0.)
 _arm(g,m,1,target,line,m.head.basis*Vector3.FORWARD,w)

static func stretch(g,a,t):
 if a.slot>=2 or a.get("pastime","")!="":return
 var age=interval(a,t)
 if age<0.:return
 var m=a.m
 var slump=_pulse(age,.0,.33,.48,1.21)
 var inhale=_pulse(age,.54,1.74,2.32,3.55)
 var reach=_pulse(age,.47,1.62,2.38,3.43)
 if slump+inhale+reach<=0.:return
 var lean=.092*inhale-.205*slump
 _lean(m,Vector3(lean,.0,.065*inhale*sin(2.7*age)))
 m.head.rotation.x+=-.187*slump+.265*inhale
 g.rest_lap(m)
 for i in 2:
  var side=2.*i-1.
  var wrist=Vector3(side*(.276+.056*side*sin(2.7*age)),1.772,-.063)
  _arm(g,m,i,wrist,Vector3(side*.29,.96,.16),Z,reach)

static func dig_pause(a,clock,phase):
 var age=interval(a,clock,phase<.16)
 return _pulse(age,.0,.50,2.54,3.44)
