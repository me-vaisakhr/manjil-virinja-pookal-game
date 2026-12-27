extends RefCounted

# The public vallam has three actual thwarts. The basket behind the bow
# thwart leaves no room for feet there. Face aft on that seat and board it
# from the other half of the jetty, keeping the stern passage free.
const Crossing=preload("res://crossing.gd")
const Rider=preload("res://rider.gd")
const U=Vector3.UP
const Z=Vector3.BACK
const TURN=Basis(Vector3.LEFT,U,Vector3.FORWARD)
const BOW=Vector3(0.,.33,-1.122)

# Crossing works in a level dock frame until the weight transfers to the
# hull. Rotate both frames around the berth, without rotating the real boat
# out from underneath the oarsman and the other passenger.
class Reverse:
 var position:Vector3
 var global_basis:Basis
 func _init(hull):
  position=hull.global_position
  global_basis=TURN*hull.global_basis*TURN
 func to_global(point):
  return position+global_basis*point

static func entry(f,i):
 return f.entries[i]-Z*1.5

static func _step(g,f,m,t,out,dt,bow):
 var hull=f.boat
 var dock=f.entries[f.bank]-f.berths[f.bank]
 var size0=m.profile.height/178.
 var frame=hull
 if bow:
  dock=TURN*(entry(f,f.bank)-f.berths[f.bank])
  frame=Reverse.new(hull)
 Crossing.placed(g,m,frame,dock,f.SEAT,size0,t,out,dt)
 if bow:
  m.root.global_transform=Transform3D(TURN,hull.position-TURN*hull.position)*m.root.global_transform
 # The original crossing switches the root from foot to pelvis during
 # the crouch. Use a continuous reference below the body for the camera.
 var at=m.root.global_position
 at.y=lerpf(f.entries[f.bank].y,hull.to_global(BOW if bow else f.SEAT).y,smoothstep(.375,.956,t))
 # Keep the actual height through the approach: a short passenger should
 # not grow to the reference 178 cm when their walking animation ends.
 var size_now=m.root.global_basis.get_scale().x
 if absf(size_now-size0)>.00001:
  if t>=.285:m.root.global_position+=U*(.67*(size0-size_now)*(1.-smoothstep(.285,.69,t)))
  m.root.scale=Vector3.ONE*size0
 # The forward and centre thwarts share one footwell. Draw the bow
 # passenger's feet back slightly as they turn, leaving room for Velu.
 if t>.69:
  var care=smoothstep(.69,.932,t)
  var facing=TURN if bow else Basis.IDENTITY
  var settle=smoothstep(.85,.98,t)
  if settle>0.:
   var clip=g.sample_clip("seat",m.rest)
   var lean=Vector3(clip[0]*.51,clip[1]*.47,0.)
   m.body.rotation=m.body.rotation.lerp(_seated_lean(f,lean,bow),settle)
   m.body.position=U*.101-m.body.basis*(U*.79)
  for i in 2:
   var desired=hull.to_global(_foot(f,bow,i,size0))
   var foot=m.feet[i]
   var toe=(-foot.global_basis.z).normalized().lerp(-(hull.global_basis*facing.z),care)
   g.plant(m,i,foot.global_position.lerp(desired,care),toe)
  if t>.87:_lap(g,f,m,bow,smoothstep(.87,.963,t))
 return at

static func _foot(f,bow,i,size0):
 var facing=TURN if bow else Basis.IDENTITY
 var seat=BOW if bow else f.SEAT
 var reach=.312 if bow else .405
 var drop=minf(.373-.061*size0,.366*size0)
 return seat+facing*Vector3((2*i-1)*.11,-drop,-reach*minf(1.,size0))

static func _seated_lean(f,angles,bow):
 angles.z=f.boat.rotation.z*(.64 if bow else -.64)
 angles.x-=.038+.012*sin(f.stroke)
 return angles

static func _lap(g,f,m,bow,blend):
 var seat=BOW if bow else f.SEAT
 var facing=TURN if bow else Basis.IDENTITY
 var rail=f.boat.to_global(seat+facing*Vector3(.46,.028,-.09))
 g.rest_lap(m,blend,smoothstep(.032,.101,absf(f.boat.rotation.z)),rail)

static func _sit(g,f,m,dt,bow):
 var hull=f.boat
 var scale0=m.profile.height/178.
 var facing=TURN if bow else Basis.IDENTITY
 var seat=BOW if bow else f.SEAT
 m.root.global_transform=hull.global_transform*Transform3D(facing.scaled(Vector3.ONE*scale0),seat)
 g.pose(m,dt,0.,2)
 m.body.rotation=_seated_lean(f,m.body.rotation,bow)
 m.body.position=U*.101-m.body.basis*(U*.79)
 for i in 2:
  var foot=_foot(f,bow,i,scale0)
  g.plant(m,i,hull.to_global(foot),-(hull.global_basis*facing.z))
 _lap(g,f,m,bow,1.)
 var target=f.oarsman.head.global_position
 if not bow:target=hull.to_global(Vector3(-1.9*sin(f.clock*.73),1.4,-3.5))
 g.attend(m,target,dt,.8)
 return m.root.global_position

static func hero(g,f,t,out,dt):
 var m=g.hero
 if t>=1.:return _sit(g,f,m,dt,true)
 return _step(g,f,m,t,out,dt,true)

static func rider(g,f,r,t,out,dt):
 var m=r.m
 var at=_sit(g,f,m,dt,false) if t>=1. else _step(g,f,m,t,out,dt,false)
 g.small_motion(m,dt,false,r.speech>0.)
 g.finish_clothes(m)
 return at

# These four profiles are independent of the main cast, so they need the
# same final face, hair and cloth pass even while away from the boat.
static func shore(g,r,dt):
 var m=r.m
 var talking=r.speech>0.
 var waiting=m.stride<.12
 var company=r.get("companion",false)
 g.small_motion(m,dt,company or talking,talking,waiting)
 if waiting:
  var t=g.shuttle.clock+float(m.profile.seed%13)
  var gesture=fposmod(t,7.8)
  r.gesture=move_toward(r.get("gesture",0.),1. if talking else 0.,dt*3.)
  if r.gesture>0.:
   var beat=.5+.5*sin(t*5.11)
   m.arms[0].rotation.x+=(.34+.14*beat)*r.gesture
   m.fore[0].rotation.x+=(.94+.28*beat)*r.gesture
   m.hands[0].rotation.z=-.38*r.gesture
   m.head.rotation.x+=.043*sin(t*5.)*r.gesture
  elif not company:
   # A lone passenger shades their eyes and watches for the boat.
   var watch=smoothstep(.6,1.47,gesture)-smoothstep(3.2,4.13,gesture)
   if watch>0.:
    m.head.rotation.y=lerp_angle(m.head.rotation.y,.51*sin(gesture*2.2),watch*.31)
    g.grasp(m,0,m.head.get_node("Portrait").to_global(Vector3(-.086,.191,-.188)),watch)
    m.hands[0].rotation.z=watch*1.16
 g.finish_clothes(m)

# Use the existing curled hands. Align the knuckles to the T grip or
# rope binding, then solve shoulder and elbow to the actual wrist socket.
static func _hold(g,m,blade,i,work):
 var grip=blade.to_global(Vector3.DOWN*.49*i)
 var axis=blade.global_basis.x if i==0 else -blade.global_basis.y
 var arm=m.arms[i]
 var fore=m.fore[i]
 var pole=Vector3(.7,-1.,.81) if i else Vector3(-.72,-1.,.53).lerp(Vector3(-.6,-.62,-1.35),work)
 pole=m.body.global_basis*pole
 var palm=g.limb_joint(arm.global_position,grip,pole,.284,.282)
 var toward=(palm-grip).slide(axis).normalized()
 var roll=atan2(-Rider.BAR_WRIST.z,Rider.BAR_WRIST.y)
 var frame=Basis(axis,toward,axis.cross(toward))*Basis(Vector3.RIGHT,roll)
 var wrist=grip+frame*Rider.BAR_WRIST
 var reach=wrist-arm.global_position
 arm.global_position+=reach.normalized()*clampf(reach.length()-.513,0.,.06)
 var elbow=g.limb_joint(arm.global_position,wrist,pole,.284,.23)
 g.aim_down(arm,elbow-arm.global_position,1.)
 g.aim_down(fore,wrist-elbow,1.)
 m.hands[i].visible=false
 m.gripping[i].global_transform=Transform3D(frame,grip)

static func row(g,f,dt):
 var m=f.oarsman
 if not m.has("gripping"):
  Rider._prepare(m)
  for i in 2:
   m.folds[i].hide()
   Rider._fingers(m.gripping[i],i,1.-2.*i,null,1.)
 g.pose(m,dt,0.,2)
 g.row_pose(m,f.boat,f.blade,f.stroke,f.power,0.)
 # Rest the paddle across both thighs in port. Lift to the stroke as the
 # passenger settles, and bring it down well before anyone steps ashore.
 var work=smoothstep(.0,1.,f.power)
 if f.phase=="board":
  var t=f.age
  if g.mode=="ferry" and f.boarding_time>0.:t=minf(t,f.boarding_time-f.walk_time)
  work=smoothstep(.775,1.,t/f.DURATION.board)
 if f.phase=="cross" and not f.delayed:
  work=1.-smoothstep(f.DURATION.cross-1.25,f.DURATION.cross,f.age)
 if f.phase=="land":work=0.
 # A temporary obstruction can clear mid-stroke. Ease back into pulling.
 work=move_toward(m.get("ferry_raise",work),work,dt*1.79)
 m.ferry_raise=work
 if work<1.:
  var sway=sin(f.clock*1.39)
  var rim=Basis(Z,1.49)*Basis(U,1.11)
  var rest=Transform3D(rim,Vector3(-.257,.57+.013*sway,-.237))
  f.blade.transform=rest.interpolate_with(f.blade.transform,work)
  var lean=Vector3(-.057+.025*sway,.073*cos(f.clock),-.011*sway)
  m.body.rotation=lean.lerp(m.body.rotation,work)
  m.body.position=U*.101-m.body.basis*(U*.79)
 for i in 2:
  # Leave toe room for the person opposite.
  g.plant(m,i,f.boat.to_global(Vector3((2*i-1)*.11,.018,-.303)),-f.boat.global_basis.z)
  _hold(g,m,f.blade,i,work)
 var aim=f.boat.to_global(Vector3(.62*sin(f.clock*.89),1.46,-4.))
 if work<1.:
  var look=f.entries[f.bank]+U*(1.14+.32*sin(f.clock*1.64))
  aim=look.lerp(aim,work)
 g.attend(m,aim,dt,.72)
 g.small_motion(m,dt)
 g.finish_clothes(m)
