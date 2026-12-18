extends RefCounted

# All vectors below are in the player's unscaled, forward (-Z) frame.
# This puts the same arc in the hands of both a child and a tall adult.
const Drape=preload("res://mango_drape.gd")
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const PEBBLE=Vector3(-.042,-.298,-.009)
const RELEASE=.50
const FOLLOW=.90
const TURN=.215
const PALM=PEBBLE-Vector3.DOWN*.23
const READY=Vector3(.31,1.,-.301)
var actor_hands
var last_right
var normal_left:Mesh
var normal_right:Mesh
var pointer:Mesh
var grip:Mesh
var start_right=READY
var start_left=Vector3(-.22,.89,-.38)
var start_load=0.
var lift=0.
var release_velocity=Vector3.ZERO
var local_exit=Vector3.ZERO

static func socket(lob:bool):
 return Vector3(.186,1.772,-.44) if lob else Vector3(.175,1.710,-.554)

# Two hand silhouettes share the existing wrists, watch, skin and skeleton.
# Leave the game's everyday hand meshes untouched for walking and driving.
func _hand_mesh(m,left:bool)->Mesh:
 var b=Craft.new()
 b.anatomical=true
 var skin=m.profile.skin
 var side=1. if left else -1.
 b.egg(Vector3(0,-.029,0),Vector3(.025,.04,.041),skin,13,8)
 b.egg(Vector3(0,-.047,.002),Vector3(.022,.024,.041),skin,12,7)
 for i in 4:
  var z=(i-1.5)*.019
  var a=Vector3(0,-.049,z)
  var kn=Vector3(side*.009,-.082,z)
  var tip=Vector3(side*.047,-.076,z)
  if left and i==0:
   kn=Vector3(0,-.093,z)
   tip=Vector3(0,-.131,z-.002)
  elif not left:
   kn=Vector3(-.013,-.101+.002*i,z)
   tip=Vector3(-.051,-.103+.003*i,z)
  b.rod(a,kn,.0115,skin,.0105,8)
  b.egg(kn,Vector3.ONE*.011,skin,9,5)
  b.rod(kn,tip,.0105,skin,.009,8)
  b.egg(tip,Vector3.ONE*.009,skin,9,5)
 var thumb=Vector3(.04,-.056,-.023) if left else Vector3(-.052,-.055,-.045)
 b.rod(Vector3(0,-.018,-.02),thumb,.018,skin,.014,10)
 b.egg(thumb,Vector3.ONE*.014,skin,10,6)
 var tmp=b.flush(m.root)
 var result=tmp.mesh
 tmp.free()
 return result

func release_hands():
 if is_instance_valid(actor_hands):
  if actor_hands.mesh==pointer:actor_hands.mesh=normal_left
  if is_instance_valid(last_right) and last_right.mesh==grip:last_right.mesh=normal_right
 lift=0.

func fingers(m,point,hold):
 if not is_instance_valid(actor_hands) or actor_hands!=m.hands[0]:
  release_hands()
  actor_hands=m.hands[0]
  last_right=m.hands[1]
  normal_left=actor_hands.mesh
  normal_right=last_right.mesh
  pointer=_hand_mesh(m,true)
  grip=_hand_mesh(m,false)
 if point and actor_hands.mesh!=pointer:actor_hands.mesh=pointer
 elif not point and actor_hands.mesh==pointer:actor_hands.mesh=normal_left
 if hold and last_right.mesh!=grip:last_right.mesh=grip
 elif not hold and last_right.mesh==grip:last_right.mesh=normal_right

static func _basis(along:Vector3,across:Vector3):
 var y=-along.normalized()
 var z=across.cross(y)
 if z.length_squared()<.001:z=Vector3.FORWARD.cross(y)
 z=z.normalized()
 return Basis(y.cross(z),y,z)

# Solve all the way to the centre of the stone, including the sideways
# palm offset. The bend direction carries the elbow out past the ribs.
static func reach(g,m,world:Vector3,pole:Vector3,flex:float=0.):
 var s=m.root.global_basis.get_scale().x
 var rot=m.root.global_basis.orthonormalized()
 var arm=m.arms[1]
 var fore=m.fore[1]
 var shoulder=arm.global_position
 # Bend about the wrist while solving the full palm offset, so the pebble
 # stays inside the curled fingers until the precise release sample.
 var wrist=Basis(X,flex)
 var grip_end=Vector3.DOWN*.23+wrist*PALM
 var v=(world-shoulder).limit_length((.284+grip_end.length()-.0001)*s)
 var p=shoulder+v
 var elbow=g.limb_joint(shoulder,p,rot*pole,.284*s,grip_end.length()*s)
 g.aim_down(arm,elbow-shoulder,s)
 var basis=_basis(p-elbow,rot*Vector3(1.,.07,.14))
 fore.global_basis=(basis*Basis(Quaternion(grip_end.normalized(),Vector3.DOWN))).scaled(Vector3.ONE*s)
 m.hands[1].basis=wrist

static func _point(g,m,world,aiming:float,home:Vector3):
 var s=m.root.global_basis.get_scale().x
 var base=m.arms[0].global_position
 var ray=(world-base).normalized()
 var tip=base+ray*(.564*s)
 var p=m.root.to_global(home).lerp(tip,aiming)
 g.reach_hand(m,0,p)
 if aiming>.01:
  var wrist=m.hands[0]
  var goal=_basis(world-wrist.global_position,m.root.global_basis.x)
  var frame=wrist.global_basis.orthonormalized()
  wrist.global_basis=frame.slerp(goal,aiming).scaled(Vector3.ONE*s)

# Keep a planted foot at its contact point, rolling the rear sandal over
# the ball of the foot. Use the same sole dimensions as the walking rig.
static func _shoe(g,m,foot:Vector3,yaw:float,roll:float,lift_y:float):
 var axis=m.root.global_basis
 var s=axis.get_scale().x
 var pivot=Vector3(0.,-.044,-.174).rotated(U,yaw)
 foot+=pivot-Basis(U,yaw)*Basis(X,roll)*Vector3(0.,-.044,-.174)
 foot.y=0.
 var at=m.root.to_global(foot)
 var d=axis*F.rotated(U,yaw)*.115
 var toe=g.surface_height(at.x+d.x,at.z+d.z)
 var heel=g.surface_height(at.x-d.x,at.z-d.z)
 var angle=roll+clampf(atan2(toe-heel,.23*s),-.29,.29)*(1.-smoothstep(.01,.08,lift_y))
 var c=cos(angle)
 var a=sin(angle)
 var sole=.035*c-.051*a+Vector2(.026*c,.136*a).length()
 foot.y=clampf(((toe+heel)*.5-at.y)/s,-.11,.12)+sole+lift_y
 return Transform3D(Basis(U,yaw)*Basis(X,angle),foot)

static func _lift(t:float):
 return 16.*t*t*(1.-t)*(1.-t)

var strength=.5
var let_go=Vector3.ZERO

# The supporting leg changes three times. Step out with the left foot,
# catch the weight with the right, then lift the lead foot back to idle.
func _stance(g,m,load:float,t:float,blend:float,look:Vector3):
 var s=m.root.global_basis.get_scale().x
 var rot=m.root.global_basis.orthonormalized()
 var into=smoothstep(.02,.145,t)
 var plant=smoothstep(.056,.285,t)
 var push=smoothstep(.157,.464,t)
 var pelvis=smoothstep(.166,.428,t)
 var turn=smoothstep(.256,RELEASE,t)
 var after=maxf(0.,t-RELEASE)
 var finish=smoothstep(0.,.209,after)
 var catch_foot=smoothstep(.181,.465,after)
 var return_foot=smoothstep(.507,.784,after)
 var recover=smoothstep(.247,.805,after)
 var settle=smoothstep(.48,.83,after)
 var leg_load=into*(1.-push)
 var sway=.048*load+.073*leg_load
 var pitch=lerpf(.065+.17*load,.024,turn)-.448*finish
 var twist=lerpf(-.46-.39*load,.405,turn)+.31*finish
 var waist=lerpf(-.235-.23*load,.342,pelvis)+.155*finish
 var side=lerpf(-.075*load,.111,turn)+.032*finish
 var hip=Vector3(lerpf(sway,-.066,push)-.037*finish,lerpf(.742-.113*load,.712,push)-.087*finish,lerpf(.086*load+.061*leg_load,-.166,push)-.071*finish)
 var rest=Vector3(0.,.762,0.)
 # Shift back onto the newly placed right foot before lifting the left.
 hip=hip.lerp(Vector3(.055,.706,-.063),smoothstep(.275,.551,after))
 hip=hip.lerp(rest,smoothstep(.54,.834,after))
 hip=rest.lerp(hip,blend)
 var body_w=blend*(1.-recover)
 m.body.rotation=Vector3(-.029,0.,0.).lerp(Vector3(pitch,twist,side),body_w)
 # Legs attach to the pelvis. Express the hip sockets in torso space.
 m.hips.basis=Basis(U,(waist-twist)*body_w)
 m.throw_twist=true
 m.arms[1].position.y=1.286+.048*turn*(1.-finish)*body_w
 var stride=.25+.105*strength
 var left=_shoe(g,m,Vector3(-.112,0.,0.)+Vector3(-.029,0.,-stride)*plant*(1.-return_foot),
  .09*plant*(1.-return_foot),.071*_lift(plant),(.077+.03*strength)*_lift(plant)+.085*_lift(return_foot))
 var back=blend*(1.-catch_foot)
 var roll=smoothstep(.288,.57,t)*(1.-catch_foot)
 var right=_shoe(g,m,Vector3(.112,0.,0.)+Vector3(.041,0.,.148)*back,
  -.235*back,-.64*roll,.05*_lift(blend)+.057*_lift(catch_foot))
 var shoes=[left,right]
 for i in 2:
  var offset=m.hips.basis.x*((i*2.-1.)*.104)
  m.legs[i].position=m.hips.position+offset
  var joint=hip+m.body.basis*offset
  var foot=shoes[i].origin
  var span=Vector2(joint.x-foot.x,joint.z-foot.z)
  hip.y=minf(hip.y,foot.y+sqrt(maxf(.08,.708*.708-span.length_squared()))+hip.y-joint.y)
 m.body.position=hip-m.body.basis*m.hips.position
 for i in 2:
  var shoe=shoes[i]
  g.plant(m,i,m.root.to_global(shoe.origin),rot*shoe.basis*F)
  m.feet[i].global_basis=m.root.global_basis*shoe.basis
 var gaze=rot.inverse()*(look-m.head.global_position)
 var raise=clampf(atan2(gaze.y,Vector2(gaze.x,gaze.z).length())*.65,.025,.76)
 # Keep the eyes on the target as the chest folds under the chin.
 m.head.basis=m.body.basis.inverse()*Basis.from_euler(Vector3(raise*blend*(1.-settle),.06*twist*body_w,0.))
 Drape.stance(g,m)

func aim(g,m,where,power:float,dt:float):
 lift=minf(1.,lift+dt*3.8)
 var blend=smoothstep(0.,1.,lift)
 var load=(.25+.68*power)*blend
 strength=power
 _stance(g,m,load,0.,blend,where)
 start_left=Vector3(-.22,.89,-.38)
 start_right=READY.lerp(Vector3(.396,1.276+.193*load,-.096+.437*load),blend)
 start_load=load
 fingers(m,blend>.55,true)
 _point(g,m,where,blend,start_left)
 reach(g,m,m.root.to_global(start_right),Vector3(1.,-.85,.14),.18*blend)

# The final fingertip sample must agree with the ballistic velocity, even
# at 120 Hz. Use the same tangent on *both* sides of the join.
func flight_lead():
 return minf(1./90.,.167/maxf(.01,release_velocity.length()))

# One continuous sweep. Shape each component by its required end slope.
# A large upward velocity concentrates the rise late in the delivery,
# keeping the cocked hand above the shoulder for both adults and children.
static func _sweep(a:float,b:float,rate:float,span:float,u:float):
 var delta=b-a
 var slope=rate*span
 if absf(delta)<.00001 or slope/delta<2.:
  return a+u*u*(delta*(3.-2.*u)+slope*(u-1.))
 var r=slope/delta
 var mix0=.27
 var exponent=(r-2.*mix0)/(1.-mix0)
 return a+delta*(mix0*u*u+(1.-mix0)*pow(u,exponent))

const BRACE=Vector3(-.283,1.098,-.287)
const EXIT_POLE=Vector3(.92,-.51,-.50)

func drive_throw(g,m,where,t:float,power:float,lob:bool,velocity:Vector3):
 var wind=smoothstep(0.,TURN,t)
 strength=power
 var load=lerpf(start_load,.51+.47*power,wind)
 var blend=lerpf(smoothstep(0.,1.,lift),1.,wind)
 _stance(g,m,load,t,blend,where)
 var point=blend*(1.-smoothstep(.237,.438,t))
 fingers(m,point>.55,true)
 _point(g,m,where,point,start_left.lerp(BRACE,wind))
 var cock=Vector3(.382,1.421+.071*power,.414+.068*power)
 var hand=start_right.lerp(cock,wind)
 local_exit=socket(lob)
 release_velocity=m.root.global_basis.inverse()*velocity
 if t>=TURN:
  var lead=flight_lead()
  var span=RELEASE-lead-TURN
  if t>=RELEASE-lead:
   hand=local_exit+release_velocity*(t-RELEASE)
  else:
   var dest=local_exit-release_velocity*lead
   var u=clampf((t-TURN)/span,0.,1.)
   # Spread the forward drive over the last half of the swing. The
   # correction has zero velocity at either end.
   var carry=1.46*u*u*(1.-u)*(1.-u)*(u-.48)
   hand=Vector3(_sweep(cock.x,dest.x,release_velocity.x,span,u),
    _sweep(cock.y,dest.y,release_velocity.y,span,u),
    _sweep(cock.z,dest.z,release_velocity.z,span,u)+carry)
 var lead_arm=smoothstep(.092,.337,t)
 var pole=Vector3(1.,-.85,.14).lerp(Vector3(.49,-.20,-1.09),lead_arm)
 pole=pole.lerp(EXIT_POLE,smoothstep(.346,RELEASE,t))
 var flex=lerpf(.18*blend,.56,lead_arm)-.67*smoothstep(.368,.502,t)
 reach(g,m,m.root.to_global(hand),pole,flex)
 if t>=RELEASE-.00001:let_go=local_exit-m.root.to_local(m.arms[1].global_position)

func follow(g,m,where,elapsed:float):
 if elapsed>=FOLLOW:return
 var fade=1.-smoothstep(.26,.721,elapsed)
 var finish=smoothstep(0.,.244,elapsed)
 var rig=[m.body,m.head,m.arms[0],m.arms[1],m.fore[0],m.fore[1],m.hands[0],m.hands[1],m.hips,m.legs[0],m.legs[1],m.knees[0],m.knees[1],m.feet[0],m.feet[1]]
 var gait=[]
 if fade<1.:
  for bone in rig:gait.append(bone.transform)
 _stance(g,m,0.,RELEASE+elapsed,1.,where)
 # Carry the arm around the shoulder on a decreasing radius. This
 # avoids pulling a straight elbow through the IK limit and back out.
 var s=m.root.to_local(m.arms[1].global_position)
 var sweep=clampf(elapsed/.324,0.,1.)
 var dir=let_go.normalized().bezier_interpolate(
  Vector3(.14,.74,-1.13),Vector3(-.45,-.79,-1.02),Vector3(-.65,-.89,-.37),sweep)
 var reach0=lerpf(let_go.length(),.496,smoothstep(.025,.24,elapsed))
 var hand=s+dir.normalized()*reach0
 # Finger extension continues for a few milliseconds, then the wrist
 # rolls over the top. Let the shoulder carry the remaining momentum.
 if elapsed<.065:
  var u=elapsed/.065
  var out=release_velocity.limit_length(6.3)
  var ref=let_go.normalized()
  var tangent=(Vector3(.14,.74,-1.13)-ref).slide(ref)*let_go.length()*(3./.324)
  hand+=(out-tangent)*elapsed*(1.-u)*(1.-u)/(1.+elapsed*64.)
 var pole=EXIT_POLE.lerp(Vector3(.84,-.45,.37),smoothstep(.036,.232,elapsed))
 var flex=-.11-.59*smoothstep(0.,.089,elapsed)+.51*smoothstep(.115,.30,elapsed)
 reach(g,m,m.root.to_global(hand),pole,flex)
 g.reach_hand(m,0,m.root.to_global(BRACE.lerp(Vector3(-.436,.964,.082),finish)))
 if fade<1.:
  # Let the hands relax independently. Do not blend the legs in mid-step.
  var feet_weight=1.-smoothstep(.79,FOLLOW,elapsed)
  for i in rig.size():
   var influence=fade if i>=2 and i<=7 else feet_weight
   rig[i].transform=gait[i].interpolate_with(rig[i].transform,influence)
  Drape.stance(g,m)
