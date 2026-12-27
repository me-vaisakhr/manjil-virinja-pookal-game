extends RefCounted

const Portrait=preload("res://portrait.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const HIP=.79

# Keep the walking target on the floor. Only a continuously visible person
# makes the transition. New rigs and skipped hours use the settled pose.
static func task(a,requested,snap,clock):
 var m=a.m
 var sleeping=requested=="Sleeping"
 if snap:
  m.erase("bed_motion")
  return requested
 if a.task!="Sleeping":
  if sleeping:m.bed_motion={"u":0.,"wake":false,"last":-1.}
  return requested
 if not a.queue.is_empty():
  if not sleeping:m.erase("bed_motion")
  return requested
 if not m.has("bed_motion"):
  if sleeping:return requested
  m.bed_motion={"u":1.,"wake":true,"last":clock}
 var move=m.bed_motion
 if move.last<0.:
  move.last=clock
  move.yaw=m.root.rotation.y-a.frame.basis.get_euler().y
 if not sleeping and move.get("stood",false):
  m.erase("bed_motion")
  return requested
 move.wake=not sleeping
 var seconds=(3.8 if a.slot<2 else 3.16)+.07*(m.profile.seed%6)-(.3 if move.wake else 0.)
 move.u=move_toward(move.u,1. if sleeping else 0.,maxf(0.,clock-move.last)/seconds)
 move.last=clock
 if move.u>=1. and sleeping:m.erase("bed_motion")
 return "Sleeping"

static func resident(g,h,a,dt,t):
 var m=a.m
 var cot=a.slot<2
 # The first adult reaches bed earlier and settles on the far side
 # in both the left and right handed houses.
 var side=h.k if a.slot==1 else (-h.k if cot else (1. if a.slot%2 else -1.))
 var pillow=Vector3(-3.2*h.k+.291*side,.879,-2.37) if cot else Vector3(a.p.x,.391,-1.848)
 var move=m.get("bed_motion",{})
 var wake=move.get("wake",false)
 var u=move.get("u",1.)
 var yaw=move.get("yaw",PI)
 pose(g,m,dt,t,h.frame,a.p,pillow,h.k if cot else 0.,side,u,wake,yaw)
 # Even at the far pose cadence, show both feet grounded before releasing
 # the mat and handing the rig back to the walking solver.
 if wake and u<=0.:move.stood=true

# All coordinates are local to the room. Pillow Y is the support surface,
# -Z points to the headboard. k is the side of approach or zero for a mat.
# u runs from standing to sleeping and runs backwards on waking.
static func pose(g,m,dt,t,frame,mark,pillow,k,side,u,waking,arrival_yaw):
 var size=m.profile.height/178.
 var cot=k!=0.
 var turn=smoothstep(0.,.18,u)
 var sit=smoothstep(.14,.39,u)
 var lift=smoothstep(.38,.56,u)
 var swing=smoothstep(.48,.71,u)
 var lie=smoothstep(.58,.94,u)
 var settle=smoothstep(.8,1.,u)
 var brace=smoothstep(.17,.36,u)-smoothstep(.61,.83,u)
 var stretch=(smoothstep(.39,.54,u)-smoothstep(.55,.72,u)) if waking else 0.
 var face=-k*PI*.5 if cot else PI
 var yaw=lerp_angle(lerp_angle(arrival_yaw,face,turn),PI,swing)
 var lean=-.36*(smoothstep(.10,.27,u)-smoothstep(.27,.42,u))
 lean+=.20*lift*(1.-lie)+(PI*.5-.083)*lie-.009*sin(1.54*t)*settle
 var bed_hip=pillow+Vector3(0.,.139,.714)*size
 var edge=Vector3(mark.x-.539*k,pillow.y+.098*size,mark.z) if cot else bed_hip
 var feet=mark+Vector3(-k*.175,0.,0.)*turn
 var hip=(feet+U*HIP*size).lerp(edge,sit).lerp(bed_hip,swing)
 # Raise the pelvis a little when shifting weight off the supporting hand.
 hip.y+=.045*sin(PI*swing)
 var rot=Basis(U,yaw)*Basis(X,lean)
 m.root.transform=frame*Transform3D(rot.scaled(Vector3.ONE*size),hip-rot*U*(HIP*size))
 # Seat mode clears gait anchors and restores the bind offsets even for an
 # avatar whose world mode is still foot. Both leg chains are set below.
 g.pose(m,dt,0.,2)
 m.lap_mix=sit*(1.-lie)
 m.body.transform=Transform3D.IDENTITY
 m.head.rotation=Vector3(-.19*(sit-lie)-.099*lie+.23*stretch,.31*side*settle,.055*side*brace)
 # Solve the two equal leg segments in the sitting plane. This keeps
 # ankles grounded during descent even at child and elder scales.
 var down=(hip.y-feet.y)/size-.08
 var ahead=((feet.x-hip.x)*k if cot else feet.z-hip.z)/size
 var bend=acos(clampf(Vector2(down,ahead).length()/.71,0.,1.))
 var direction=atan2(ahead,down)
 for i in 2:
  var sign0=i*2.-1.
  var tuck=smoothstep(.38,.55,u+sign0*.017)
  var extend=smoothstep(.57,.90,u-sign0*.015)
  var thigh=lerpf(lerpf(direction+bend,2.14,tuck),PI*.5+.037,extend)
  var calf=lerpf(lerpf(direction-bend,1.05,tuck),PI*.5-.026,extend)
  m.legs[i].rotation=Vector3(thigh-lean,0.,sign0*.027*sit)
  m.knees[i].rotation=Vector3(calf-thigh,0.,0.)
  m.feet[i].rotation=Vector3(-calf*(1.-tuck)-.24*tuck,sign0*.154*sit,0.)
  # Palms reach behind to take the weight. Relax the elbows on the
  # mattress and raise the arms independently in a morning stretch.
  var reach=stretch*(.82+.12*sign0)
  m.arms[i].rotation=Vector3(.075*lie-.39*brace+1.42*reach,0.,sign0*(.09+.17*brace+.24*reach))
  m.fore[i].rotation=Vector3(.15+.06*lie+.27*reach,0.,-sign0*(.27*lie+.11*brace))
  m.hands[i].rotation.x=.86*brace*(1.-reach)
 if stretch>0.:
  # Cover a yawn with one palm as the opposite arm stretches.
  g.grasp(m,0,m.head.get_node("Portrait").to_global(Vector3(-.043,.078,-.165)),stretch)
 var blink=smoothstep(.77,.96,u)
 if waking:blink=smoothstep(.89,.98,u)+.75*(smoothstep(.77,.81,u)-smoothstep(.81,.85,u))
 Portrait.animate(m,blink,Vector2(0.,-.54*brace),.13*stretch,.46*stretch,.31*stretch)
