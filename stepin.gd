extends RefCounted
# Coordinates are in the coachwork frame (+Z nose, +X passenger).
# Mirror the entire approach in X, never the joint hierarchy.
const U=Vector3.UP
const F=Vector3.BACK

static func _point(v:Vector4) -> Vector3:
 return Vector3(v.x,v.y,v.z)

static func _tangent(a:Vector4,b:Vector4,c:Vector4) -> Vector3:
 var p=(_point(b)-_point(a))/maxf(.001,b.w-a.w)
 var q=(_point(c)-_point(b))/maxf(.001,c.w-b.w)
 var v=Vector3.ZERO
 for k in 3:
  if p[k]*q[k]>0.:v[k]=2.*p[k]*q[k]/(p[k]+q[k])
 return v

# Shape-preserving Hermite interpolation. Repeated contact coordinates
# mean exact holds, so the heel stays planted while the other foot swings.
static func _trace(keys:Array,t:float) -> Vector3:
 if t<=keys[0].w:return _point(keys[0])
 for k in range(1,keys.size()):
  if t<=keys[k].w:
   var a:Vector4=keys[k-1]
   var b:Vector4=keys[k]
   var u=(t-a.w)/(b.w-a.w)
   var p=_tangent(keys[maxi(k-2,0)],a,b)
   var q=_tangent(a,b,keys[mini(k+1,keys.size()-1)])
   return _point(a).lerp(_point(b),u*u*(3.-2.*u))+(p*(1.-u)-q*u)*(u*(1.-u)*(b.w-a.w))
 return _point(keys.back())

static func _k(p:Vector3,t:float) -> Vector4:
 return Vector4(p.x,p.y,p.z,t)

static func _footwell(kind:String,seat:Vector3,inside:bool) -> Vector3:
 # Sole targets are on the deck, clear of the seat base and transmission.
 var x=seat.x+(-.096 if inside else .096)
 match kind:
  "jeep":return Vector3(x,.057,seat.z+(.258 if inside else .241))
  "lorry":return Vector3(x,.464,seat.z+(.35 if inside else .322))
  "auto":return Vector3(x,-.089,seat.z+(.347 if inside else .338))
  "matador":
   # The seat over the axle has a narrower footwell than the second row.
   if seat.z>.8:return Vector3(x if inside else seat.x+.054,.024,seat.z+(.338 if inside else .365))
   return Vector3(x,.024,seat.z+(.338 if inside else .329))
  "taxi":return Vector3(x,-.0235,seat.z+(.297 if inside else .295))
 return Vector3(x,-.0655,seat.z+(.299 if inside else .288))

static func _pin(g,m,art,i:int,p:Vector3,f:Vector3,side:float,size:float):
 var sole=Vector3(p.x*side,p.y+.061*size,p.z)
 var heading=Vector3(f.x*side,0,f.z)
 g.plant(m,i,art.to_global(sole),(art.global_basis*heading).normalized())

# Call after the seated torso is posed. Steering and conversation remain live.
static func seated(g,m,art,seat:Vector3,scale0:float,kind:String,side:float):
 m.lap_mix=1.
 m.wrap.visible=m.has_wrap
 seat.x*=side
 for i in 2:
  var inside=(i==1)==(side>0.)
  _pin(g,m,art,i,_footwell(kind,seat,inside),F,side,scale0)

 if kind!="jeep" or side>0.:g.rest_lap(m)

# A hanging arm has a downward upper arm, with the elbow remaining outside
# the ribs. Interpolate wrist coordinates, never independent bone rotations.
# In particular, do not aim across the face at the back of the front seat.
static func _arms(g,m,art,i:int,kind:String,t:float,size:float,side:float,walk:float,anchor:Vector3,hold:float):
 var axis=m.root.global_basis.orthonormalized()
 var outward=axis.x*float(i*2-1)
 var up=axis.y
 var fwd=-axis.z
 var shoulder=m.arms[i].global_position
 var wing=1. if i==0 else -1.
 var tucked=_hold(t,.116,.34,.785,.938)
 var ease=smoothstep(.802,.963,t)
 var low=shoulder+size*(outward*.041-up*.535+fwd*(.095+.113*walk*wing))
 # Keep a resting hand in front of the shirt during a deep crouch. End
 # near the thigh so there is no jump when the hands settle onto the lap.
 var high=shoulder+size*(-outward*.084-up*.182+fwd*.238)
 if kind=="saloon" and i==1:high+=up*.137*_hold(t,.33,.468,.638,.789)
 if kind=="matador" and i==1:high+=art.global_basis*Vector3(.089,.046,.088)*_hold(t,.427,.519,.588,.718)
 var pivot=low.lerp(high,tucked)
 pivot=pivot.lerp(shoulder+size*(fwd*.308-up*.33-outward*.044),ease)
 if hold>.001:
  var target=art.to_global(Vector3(anchor.x*side,anchor.y,anchor.z))
  var dist=target.distance_to(shoulder)/size
  var weight=hold*(1.-smoothstep(.55,.803,dist) if kind!="lorry" else 1.)
  pivot=pivot.lerp(target,weight)
 # Anatomical reach. Keep a minimum bend at full extension, and reject
 # targets so close that the forearm would fold through the upper arm.
 if kind=="lorry" and i==1:
  pivot+=art.global_basis*Vector3(-.284,.05,.017)*_hold(t,.525,.646,.675,.822)+art.global_basis.z*.111*_hold(t,.449,.541,.615,.693)
 if kind=="lorry" and i==0:
  pivot+=art.global_basis*(Vector3(.071,.073,0.)*_hold(t,.336,.398,.511,.564)-Vector3.BACK*.066*_hold(t,.705,.753,.807,.868))
 var reach=pivot-shoulder
 var dir=reach.normalized()
 var wrist=shoulder+dir*clampf(reach.length()/size,.227,.561)*size
 var pole=outward*.267-up*.91-fwd*.64
 if kind=="lorry" and i==1:
  # When releasing the rail, clear the knuckles before bringing them in
  # to the chest. A straight interpolation would fold through the elbow.
  pole=pole.lerp(art.global_basis*Vector3(.52,-1.,-.17),_hold(t,.194,.324,.68,.784))
 if kind=="auto" and i==0:pole=pole.lerp(art.global_basis*Vector3(1.,-.8,-.264),_hold(t,.19,.36,.66,.84))
 if kind=="auto" and i==0:
  var ctl=_hold(t,.311,.513,.681,.789)
  var a=art.to_local(wrist)
  a.z=lerpf(a.z,minf(a.z,-.073),ctl)
  wrist=art.to_global(a)
 if kind=="saloon" and i==0:
  var a=art.to_local(wrist)
  a.z=minf(a.z,.565)
  wrist=art.to_global(a)
 if kind=="taxi" and i==0:
  var a=art.to_local(wrist)
  a.z=minf(a.z,-.213)
  wrist=art.to_global(a)
 if kind=="lorry" and i==1:pole=pole.lerp(art.global_basis*Vector3(.868,-.5,-.281),_hold(t,.473,.575,.685,.817))
 var elbow=g.limb_joint(shoulder,wrist,pole,.284*size,.282*size)
 g.aim_down(m.arms[i],elbow-shoulder,size)
 g.aim_down(m.fore[i],wrist-elbow,size)

static func _hold(t:float,a:float,b:float,c:float,d:float) -> float:
 return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

# The ends of this action are a walking stance and the exact seated pose.
# Playing backwards preserves the same contacts. On descent the torso looks
# farther toward the next landing before weight leaves the seat.
static func place(g,m,art,entry:Vector3,seat:Vector3,scale0:float,t:float,out:bool,dt:float,kind:String,side:float):
 t=clampf(t,0.,1.)
 entry.x*=side
 seat.x*=side
 var van=kind=="matador"
 var cab=van and seat.z>.8
 var jeep=kind=="jeep"
 var truck=kind=="lorry"
 var rick=kind=="auto"
 var taxi=kind=="taxi"
 var y=entry.y
 var inner=1 if side>0. else 0
 var outer=1-inner
 var z=seat.z
 var height=seat.y+.101*scale0
 var cushion=Vector3(seat.x,height,z)
 var turn=smoothstep(.22,.86,t)
 var settle=smoothstep(.75,.972,t)
 var size=lerpf(1.,scale0,smoothstep(.091,.623,t))
 var door_x=1.571 if truck else (1.077 if jeep else (.957 if rick else (1.19 if taxi else 1.092)))
 var door_z=1.087 if truck else (-.109 if jeep else (-.232 if rick else (-.598 if taxi else .207)))
 if van:door_x=1.398
 if cab:
  door_x=1.214
  door_z=1.234
 var stance=Vector3(door_x,y,door_z)
 var delta=stance-entry
 var dist=delta.length()
 var look=clampf(atan2(delta.z,maxf(.01,-delta.x)),-.74,.74)
 var angle=lerpf(look*smoothstep(0.,.1,t),.16,smoothstep(.092,.317,t))
 angle=lerpf(angle,PI*.5,smoothstep(.426 if truck else .331,.912,t))
 if not (truck or jeep):angle=lerpf(angle,PI*.5,smoothstep(.235,.762,t))
 var frame=Basis(U,side*(PI*.5+angle))
 var map_body=Basis(U,PI*.5+angle)
 var inside=_footwell(kind,seat,true)
 var outside=_footwell(kind,seat,false)
 var first=stance+Vector3(-.057,0,-.094)
 var last=stance+Vector3(.055,0,.094)
 var hip:Vector3
 var pin0:Vector3
 var pin1:Vector3
 var rear:Vector3
 var front:Vector3
 var lean=.04
 var gait=0.
 var step_time=.30
 var first_angle=.16
 var last_angle=.16
 # Short approach with alternating locked support ankles. Progress is in
 # vehicle-local coordinates to avoid drift when the body settles on springs.
 if t<step_time:
  var n=clampi(ceili(dist/.342)+1,2,8)
  var walk=t/step_time*n
  var d=clampf((walk-.48)/(n-1.),0.,1.)
  hip=entry.lerp(stance,d)
  gait=sin(walk*PI)*(-1. if n%2 else 1.)
  hip+=map_body*Vector3(.018*gait,0,0)
  hip.y+=size*(.734-.017*cos(walk*TAU)-.056*smoothstep(.17,.30,t))
  for leg in 2:
   var offset=(n+leg)%2
   var ix=floori((walk-offset)*.5)*2+offset
   var u=clampf(walk-ix,0.,1.)
   var a=clampf((ix-1.)/(n-1.),0.,1.)
   var b=clampf((ix+1.)/float(n-1),0.,1.)
   var q0=Vector3(.101 if leg==0 else -.101,0,0)
   var p0=entry.lerp(stance,a)+Basis(U,PI*.5+(look if a>.001 else 0.))*q0
   var p1=entry.lerp(stance,b)+Basis(U,PI*.5+(look if b>.001 else 0.))*q0
   if ix>=n-2:p1=first if leg==0 else last
   if ix>=n:p0=p1
   var p=p0.lerp(p1,smoothstep(0.,1.,u))
   p.y+=.079*sin(PI*u)*smoothstep(.02,.24,p0.distance_to(p1))
   if leg==0:pin0=p
   else:pin1=p
  first_angle=angle
  last_angle=angle
 var start=stance+U*(lerpf(1.,scale0,smoothstep(.091,.623,.3))*.661)
 if cab:
  # The F307 cab sits above its front axle. Turn towards the opening and
  # plant one foot on the ribbed arch before transferring onto the seat.
  rear=Vector3(.828,.72, .837)
  front=Vector3(.806,.771,1.721)
  if t>=step_time:
   hip=_trace([_k(start,.3),Vector4(1.181,y+.643,1.202,.431),Vector4(1.128,.219,1.225,.519),Vector4(1.029,.404,1.243,.594),Vector4(.833,.549,1.258,.683),Vector4(.561,.506,1.276,.815),_k(cushion,.927)],t)
   pin0=_trace([_k(first,.313),Vector4(1.201,-.127,1.288,.374),Vector4(1.075,.303,1.436,.452),Vector4(.963,.375,1.446,.491),Vector4(.843,.296,1.444,.529),Vector4(.843,.296,1.444,.607),Vector4(.718,.354,1.563,.682),Vector4(.498,.305,1.607,.751),Vector4(.407,.169,1.607,.796),_k(inside,.833)],t)
   pin1=_trace([_k(last,.518),Vector4(1.277,-.094,1.397,.595),Vector4(1.128,.32,1.491,.689),Vector4(.893,.365,1.53,.751),Vector4(.716,.33,1.586,.816),Vector4(.506,.306,1.641,.882),_k(outside,.963)],t)
  first_angle=lerpf(first_angle,PI*.5,smoothstep(.317,.476,t))
  last_angle=lerpf(last_angle,PI*.5,smoothstep(.502,.653,t))
  lean+=.419*_hold(t,.238,.395,.709,.885)
 elif jeep:
  rear=Vector3(.708,.794,-.335)
  front=Vector3(.704,.824,.522)
  # The near foot steps on the running board. Keep that foot planted until
  # the other foot has crossed the raised sill and reached the floor pan.
  if t>=step_time:
   hip=_trace([_k(start,.30),Vector4(1.028,y+.633,-.179,.393),Vector4(.937,.32,-.129,.477),Vector4(.802,.486,-.054,.57),Vector4(.675,.48,-.032,.666),Vector4(.472,.406,.037,.79),_k(cushion,.909)],t)
   pin1=_trace([_k(last,.313),Vector4(.982,-.138,-.053,.373),Vector4(.89,.033,-.116,.412),Vector4(.817,-.013,-.057,.452),Vector4(.817,-.013,-.057,.663),Vector4(.813,.201,-.017,.754),Vector4(.699,.21,.114,.804),_k(outside,.943)],t)
   pin0=_trace([_k(first,.464),Vector4(.977,-.155,-.204,.522),Vector4(.865,.214,-.173,.571),Vector4(.712,.228,.044,.615),Vector4(.58,.174,.181,.648),Vector4(.428,.057,.261,.703),_k(inside,.859)],t)
  first_angle=lerpf(first_angle,PI*.5,smoothstep(.471,.645,t))
  last_angle=lerpf(last_angle,PI*.5,smoothstep(.281,.423,t))
  lean+=.54*_hold(t,.229,.535,.592,.859)
 elif truck:
  rear=Vector3(1.165,1.024+.335*smoothstep(.438,.645,t),.746)
  front=Vector3(.932,1.295,1.805)
  # Both tread elevations come from the Indian lorry's paired steel steps.
  if t>=step_time:
   hip=_trace([_k(start,.30),Vector4(1.503,y+.668,1.142,.37),Vector4(1.312,.321,1.159,.443),Vector4(1.225,.553,1.193,.523),Vector4(1.182,.729,1.221,.617),Vector4(1.091,.883,1.238,.702),Vector4(.859,.982,1.212,.787),_k(cushion,.929)],t)
   pin0=_trace([_k(first,.304),Vector4(1.286,-.019,.981,.389),Vector4(1.232,.0,.998,.408),Vector4(1.162,-.08,1.008,.438),Vector4(1.162,-.08,1.008,.621),Vector4(1.21,.27,1.117,.673),Vector4(1.123,.56,1.227,.709),Vector4(.973,.618,1.291,.737),Vector4(.695,.617,1.451,.777),_k(inside,.842)],t)
   pin1=_trace([_k(last,.442),Vector4(1.268,.105,1.234,.534),Vector4(1.087,.21,1.227,.566),Vector4(1.063,.144,1.227,.613),Vector4(1.063,.144,1.227,.77),Vector4(1.097,.555,1.318,.86),Vector4(.885,.531,1.402,.89),_k(outside,.953)],t)
  # Roll the trailing shoe out at toe-off so the shin clears the steel sill.
  if t>.3:pin1.x+=.031*_hold(t,.77,.793,.821,.864)
  first_angle=lerpf(first_angle,1.698,smoothstep(.291,.391,t))-.128*smoothstep(.671,.89,t)
  last_angle=lerpf(last_angle,PI*.5,smoothstep(.448,.548,t))
  lean+=.141*_hold(t,.211,.399,.736,.951)+.29*_hold(t,.52,.73,.802,.968)
 else:
  # Low openings. The right leg leads into the footwell. Pivot both
  # knees forward before crossing the sill, then the heels move in turn.
  # Surface heights from coachwork.py, in the fitted art transform.
  rear=Vector3.ZERO
  front=Vector3(.55,.623,.01)
  var sill=.529 if rick else (.796 if taxi else .703)
  if van:sill=.881
  var opening=seat.z+(.373 if rick else (.259 if taxi else .324))
  var top=inside.y+.067*size+.044

  var plant_z=opening-.021
  var lead=Vector3(sill-(.149 if rick else .094),inside.y,plant_z+(.061 if rick else (-.043 if not taxi else .025)))

  if t>=step_time:
   var mid=Vector3(sill+.127,height+.032,door_z-.042)
   hip=_trace([_k(start,.3),Vector4(door_x-.026,y+.674*size,door_z,.418),_k(mid,.581),Vector4(sill-.123,height+.038,lerpf(door_z,z,.208 if rick else .52),.694),Vector4(seat.x+.12,height+.016,z+.018,.775),_k(cushion,.894)],t)
   pin0=_trace([_k(first,.304),Vector4(sill+.202,lerpf(y,top,.52),door_z+.027,.391),Vector4(sill+.086,top,plant_z-.018,.478),Vector4(sill-.056,top+.006,plant_z,.543),_k(lead,.628),_k(lead,.672),_k(inside,.876)],t)
   pin1=_trace([_k(last,.519),Vector4(sill+.23,lerpf(y,top,.245),door_z+.095,.59),Vector4(sill+.135,top,opening-(.085 if taxi else .031),.696),Vector4(sill-.065,top+.012,opening-(.052 if taxi else .03),.792),_k(outside,.932)],t)
  if van:
   pin0.x+=.102*_hold(t,.304,.383,.407,.49)
   pin1.x+=.072*_hold(t,.519,.58,.644,.732)
   pin0.z+=.042*_hold(t,.531,.593,.691,.765)
  if kind=="saloon":pin0.z+=.019*_hold(t,.558,.621,.68,.768)
  first_angle=lerpf(first_angle,PI*.5,smoothstep(.29,.447,t))
  last_angle=lerpf(last_angle,PI*.5,smoothstep(.309,.523,t))
  lean+=(.432 if rick else .486)*_hold(t,.257,.439,.688,.871)
 # Pass behind the outer tip of the open door before taking the jamb.
 if kind in ["taxi","saloon","lorry"]:
  hip.z-=(.039 if taxi else (.03 if truck else .04))*_hold(t,.0,.069,.122,.238)
 # Lower the pelvis as the crown approaches the gutter. A sedan only has
 # the full height of the roof at the centre, beyond the rolled door seal.
 var bend=lean*(1.-settle)*smoothstep(0.,.17,t)
 var twist=(-.108 if out else -.025)*sin(PI*turn)
 if kind=="saloon":twist-=.214*_hold(t,.631,.717,.774,.839)
 if not truck and not jeep:twist-=angle*.615*_hold(t,.218,.415,.611,.818)
 if not (truck or jeep):
  # As the pelvis reaches cushion height, bend from the waist instead of
  # pushing the occupant through the seat to fit the head under the seal.
  var lintel=1.434 if van else .997 if rick else (.959 if taxi else .949)
  var gap=(lintel-hip.y)/size
  var tuck=acos(clampf((gap-.125)/.87,.28,1.))
  bend=lerpf(bend,maxf(bend,tuck),_hold(t,.319,.534,.698,.834))
 if van and not cab:hip.z-=.095*_hold(t,.046,.176,.274,.375)
 if taxi:hip.z-=.033*_hold(t,.123,.217,.284,.376)
 if kind=="taxi" or kind=="saloon":hip.z+=(.069 if taxi else .09)*_hold(t,.487,.607,.706,.82)
 var hair_x=hip.x-.88*size*sin(bend)*cos(angle+twist)
 var edge=1.054 if truck else (.806 if jeep else (.661 if rick else (.82 if taxi else .749)))
 if van:edge=.899
 var clearance=1.424 if van else 1.823 if truck else (1.19 if jeep else (.99 if rick else (.923 if taxi else .93)))
 var interior=smoothstep(.552 if not (truck or jeep) else .69,.66 if not (truck or jeep) else .869,t)
 var duck=1.-smoothstep(edge+.049,edge+.444,hair_x)
 var limit=clearance-size*(.876*cos(bend)+.134)
 hip.y-=maxf(0.,hip.y-limit)*duck*(1.-interior)
 # At the curb keep pelvis within the support leg's reach. Scale during
 # the crouch, not at seat contact. Neither ankle target ever moves here.
 for leg in 2:
  var toe=pin0 if leg==0 else pin1
  var diff=hip+map_body*Vector3((.104 if leg==0 else -.104)*size,0,0)-toe
  var reach2=pow(.701*size,2.)-diff.x*diff.x-diff.z*diff.z
  if reach2>0. and t<.85:hip.y=minf(hip.y,toe.y+.061*size+sqrt(reach2))
 g.pose(m,dt,0.,2 if t>.928 else 0)
 if kind=="saloon":m.head.rotation.x=-.695*_hold(t,.551,.682,.805,.897)
 else:m.head.rotation.x=0.
 var lap=smoothstep(.488 if truck else .364,.793,t)
 var root_h=lerpf(.754,.101,lap)
 m.root.global_transform=art.global_transform*Transform3D(frame.scaled(Vector3.ONE*size),Vector3(side*hip.x,hip.y-root_h*size,hip.z))
 m.body.rotation=Vector3(-bend,side*twist,.053*side*sin(PI*turn))
 m.body.position=U*root_h-m.body.basis*(U*.79)
 m.lap_mix=lap
 m.wrap.visible=m.has_wrap
 _pin(g,m,art,inner,pin0,Vector3(-cos(first_angle),0,sin(first_angle)),side,size)
 _pin(g,m,art,outer,pin1,Vector3(-cos(last_angle),0,sin(last_angle)),side,size)
 # The lower steel step requires a knee outside the upper tread. A
 # low front seat requires a high knee instead. Steer the knee plane
 # continuously to preserve the shoe contact throughout the adjustment.
 if truck or taxi or van or kind=="saloon":
  var w=_hold(t,.34,.406,.547,.635) if truck else _hold(t,.395,.515,.754,.903)
  if w>0.:
   var base=m.legs[inner].global_position
   var target=m.feet[inner].global_position
   var pole=art.global_basis*(Vector3(.31,.543,1.) if truck else Vector3(-.381,1.1,1.))
   var knot=g.limb_joint(base,target,pole,.355*size,.355*size)
   var aim=m.feet[inner].global_basis
   var knee=m.knees[inner].global_position.lerp(knot,w)
   g.aim_down(m.legs[inner],knee-base,size)
   g.aim_down(m.knees[inner],target-m.knees[inner].global_position,size)
   m.feet[inner].global_basis=aim
 var right=_hold(t,.126,.343,.513,.697) if jeep else (_hold(t,.146,.31,.49,.818) if truck else 0.)
 var left=_hold(t,.119,.314,.605,.802) if jeep else (_hold(t,.194,.37,.472,.634) if rick else 0.)
 if cab:
  right=_hold(t,.223,.367,.507,.634)
  left=_hold(t,.302,.461,.619,.744)
 _arms(g,m,art,inner,kind,t,size,side,gait,rear,right)
 _arms(g,m,art,outer,kind,t,size,side,gait,front,left)
 if (not jeep or side>0.) and t>.802:g.rest_lap(m,smoothstep(.802,.976,t))
 if jeep and side<0. and t>.58:
  var wheel=art.get_node("Steering")
  for i in 2:
   var w=smoothstep(.58 if i==inner else .71,.826 if i==inner else .957,t)
   var release=m.fore[i].to_global(Vector3.DOWN*.282)
   var grip=wheel.to_global(Vector3.RIGHT*(.18 if i==0 else -.18))
   g.grasp(m,i,release.lerp(grip,w),smoothstep(.0,.395,w))
