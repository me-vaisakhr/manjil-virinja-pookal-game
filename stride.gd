extends RefCounted
# The root is owned by navigation/physics. This solver only poses the rig.
const Sole=preload("res://sole_contact.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const LEG=.71

static func reset(m):
 m.erase("footwork")
 m.heels=false

# Stepping around a planted foot also gives the last swinging leg a
# destination when the player brakes. Keep both contacts in world space.
static func _settle(s,origin,frame,scale0,dt,turn):
 var desired=[origin-frame.x*.112*scale0,origin+frame.x*.112*scale0]
 var heading=frame.get_euler().y
 var active=s.free
 if active<0:
  var worst=.004
  for i in 2:
   var delta=s.soles[i]-desired[i]
   var error=Vector2(delta.x,delta.z).length()/scale0+maxf(0.,delta.y/scale0-.08)
   error+=.023*absf(angle_difference(s.angles[i],heading))
   if s.stance[i]:error*=.34
   if error>worst:
    worst=error
    active=i
  if active<0:
   if absf(turn)<.04:s.walking=false
   return
  s.free=active
  s.from=s.soles[active]
  s.start_yaw=s.angles[active]
  s.elapsed=0.
  s.duration=clampf(.20-.014*absf(turn),.105,.20)
 s.elapsed+=dt
 var w=clampf(s.elapsed/s.duration,0.,1.)
 var arc=sin(PI*w)
 var end=desired[active]
 end.y=origin.y+.061*scale0
 s.soles[active]=s.from.lerp(end,smoothstep(0.,1.,w))+U*arc*.045*scale0
 s.angles[active]=lerp_angle(s.start_yaw,heading,smoothstep(0.,1.,w))
 if w>=1.:
  s.free=-1
  s.stance[active]=true

static func gait(g,m,dt:float,speed:float):
 var stature=m.root.global_basis.get_scale().x
 var frame=m.root.global_basis.orthonormalized()
 var ground=m.root.global_position
 var heading=frame.get_euler().y
 var s=m.get("footwork")
 if s==null or s.pos.distance_to(ground)>maxf(.42,dt*8.) or dt>.3:
  s={"pos":ground,"heading":heading,"turn":0.,"accel":0.,"v":speed,"free":-1,
   "soles":[ground,ground],"angles":[heading,heading],"stance":[false,false],
   "pitch":[0.,0.],"release":[Vector3.ZERO,Vector3.ZERO],"ready":false,
   "walking":false,"step":null}
  m.footwork=s
  m.grounded=[null,null]
 var move=ground-s.pos
 var distance=Vector2(move.x,move.z).length()
 var rotation=angle_difference(s.heading,heading)
 var yaw_rate=0.
 if dt>.00001:
  if absf(rotation)<maxf(.82,dt*12.1):yaw_rate=clampf(rotation/dt,-6.,6.)
  else:
   s.walking=false
   s.free=-1
   s.ready=false
   s.turn=0.
   rotation=0.
   m.grounded=[null,null]
 # Navigation and the wardrobe preview can drive the same rig. Use
 # actual progress for moving actors and the requested rate for a treadmill.
 var travel=speed
 if dt>.00001 and distance>.00001 and speed>.01:
  travel=clampf(distance/dt,speed*.38,speed*1.65)
 var pace=minf(travel/stature,6.5)
 var prior=m.get("pace",0.)
 var ease=1.-exp(-12.*dt)
 s.turn=lerpf(s.turn,yaw_rate,ease)
 s.accel=lerpf(s.accel,clampf((travel-s.v)/maxf(dt,.001),-15.,15.),ease)
 s.v=travel
 s.pos=ground
 s.heading=heading
 m.pace=move_toward(prior,pace,dt*18.)
 var age=smoothstep(44.,76.,m.profile.age)
 var young=1.-smoothstep(6.,18.,m.profile.age)
 var tempo=[1.,1.06,1.015,.974,.958][m.profile.manner]*(1.+.115*age+.092*young)
 var swing_size=[1.,1.10,.86,1.04,.92][m.profile.manner]*(1.-.26*age+.126*young)
 var run=smoothstep(1.74,3.48,m.pace)
 var sprint=smoothstep(3.55,6.35,m.pace)
 var weight=smoothstep(0.,1.,m.stride)
 var turn=clampf(s.turn*.44,-1.,1.)
 var idle=m.rest*TAU
 var rate=.683+.219*minf(1.82,m.pace)+.314*run+.337*sprint
 var span=clampf(m.pace/(rate*tempo),.53,3.63)
 var reach=minf(lerpf(.648-.064*age,.606,run),(.616-.018*run)*span)
 var stance=reach/span
 var old=m.phase
 m.phase+=dt*lerpf(.61,pace/span,weight)
 var q=fposmod(m.phase,1.)
 var beat=cos(TAU*(q+.036-.088*run))
 m.heels=weight>.5 and pace>.18 and floori(m.phase*2.)!=floori(old*2.)
 m.gait=weight*run
 var steps=g.verandas.near_run(ground) if "verandas" in g else null
 var strength=0.
 var direction=0.
 var tread=0.
 if steps:
  var along=(ground-steps.start).dot(steps.inside)
  direction=-frame.z.dot(steps.inside)
  strength=g.verandas.weight(along)*smoothstep(.59,.94,absf(direction))
  tread=along/g.verandas.RUN
  if strength>0.:
   beat=lerpf(beat,cos(PI*tread)*signf(direction),strength)
   m.gait=maxf(m.gait,strength*.93)
 if strength>.5:
  var index=floori(tread)
  m.heels=weight>.5 and pace>.18 and s.step!=null and index!=s.step
  s.step=index
 else:s.step=null
 var braking=clampf(s.accel/12.,-1.,1.)
 var pitch=-.025-.083*age+.009*young-weight*(.057+.207*run+.052*sprint)
 pitch-=.119*braking+.125*strength*direction*weight
 var yaw=(.137+.065*run)*beat*weight*swing_size+.173*turn
 var shift=sin(TAU*(q-.024+.091*run))
 if strength>0.:shift=lerpf(shift,sin(PI*tread),strength)
 var lean=(.037+.009*run+.012*young)*shift*weight+turn*(.038+.132*weight+.057*run)
 m.body.rotation=Vector3(pitch,yaw,lean)
 var attention=maxf(weight,absf(turn))
 m.head.rotation.x=lerpf(m.head.rotation.x,-pitch*.84-.103*strength,attention)
 m.head.rotation.y=lerpf(m.head.rotation.y,-yaw*.79+turn*.39,attention)
 m.head.rotation.z=-lean*.71
 var hip=Vector3(-(.032-.014*run+.012*age)*weight*shift,.758+.002*sin(idle),.026*braking)
 var walk_y=.714-.015*age-(.029-.01*age+.005*young)*cos(2.*TAU*(q-.046))
 var run_y=.708-(.057+.009*sprint)*cos(2.*TAU*(q-.105))
 hip.y=lerpf(hip.y,lerpf(walk_y,run_y,run),weight)-.028*absf(turn)-.031*absf(braking)
 if strength>0.:
  var level=steps.start.y+g.verandas.RISE*clampf(tread,0.,3.)
  hip.y=lerpf(hip.y,.713+(level-ground.y)/stature-.018*cos(TAU*(tread-.09)),strength)
 var anchored=m.get("grounded",[null,null])
 var settle=s.ready and pace<.055 and strength<.01 and (s.walking or s.free>=0 or absf(rotation)>.0001)
 if settle:
  s.walking=true
  _settle(s,ground,frame,stature,dt,s.turn)
  if s.free>=0:
   hip.x+=(.028 if s.free==0 else -.028)*sin(PI*s.elapsed/s.duration)
   hip.y-=.025*sin(PI*s.elapsed/s.duration)
 elif pace>.055 or strength>.01:
  s.free=-1
  s.walking=true
 var swing=[]
 var shoes=[]
 var directions=[]
 var inv=frame.transposed()
 for i in 2:
  var side=i*2.-1.
  var t=fposmod(q+.5*i,1.)
  var flat=t<=stance
  var floor_t=minf(1.,t/stance)
  var air=maxf(0.,(t-stance)/(1.-stance))
  var heel=.235-.176*run-.058*age
  var toe=-.586-.235*run+.13*age
  var angle=heel*(1.-smoothstep(0.,.24,floor_t))+toe*smoothstep(.52,1.,floor_t)
  var front=reach*(.423-.077*run)
  var rear=reach-front
  var z=reach*floor_t-front
  var lift=0.
  var lateral=.112-weight*(.022+.021*run-.015*age)
  if not flat:
   # A short push behind the hips, heel recovery, then a forward knee
   # drive. The shoe is already drawing back as it meets the ground.
   var push=span*(1.-stance)
   z=bezier_interpolate(rear,rear+push*.231,-front-push*.165,-front,air)
   var curl=.24+.244*run
   angle=toe-curl*smoothstep(0.,.22,air)+(heel-toe+curl)*smoothstep(.223,.835,air)
   var arc=sin(PI*air)
   var kick=(.078-.024*age+.014*young+.176*run+.041*sprint)
   lift=kick*pow(maxf(0.,arc),1.48)*(1.57-.89*air)
   if m.profile.bottom in [1,2,3,5] and not m.profile.get("folded",false):
    lift*=1.-.45*run
   lateral+=(.016+.029*absf(turn))*arc*weight
  angle*=weight
  var foot=Vector3(side*lateral,0.,z*weight)
  var contact=ground+frame*foot*stature
  var yaw_foot=heading-side*(.068+.057*age)*(1.-run*weight)
  var planted=flat and weight>.99 and strength<.01 and not settle
  if planted:
   if anchored[i]!=null and contact.distance_squared_to(anchored[i])<.172*.172*stature*stature:
    var correction=inv*(anchored[i]-ground)/stature
    foot.x=correction.x
    foot.z=correction.z
    yaw_foot=s.angles[i]
   else:anchored[i]=contact
   s.release[i]=Vector3.ZERO
  else:
   # A locked outside foot can be well behind its nominal track when
   # cornering. Carry that difference into the next swing and ease it out.
   if anchored[i]!=null:
    s.release[i]=(anchored[i]-contact).limit_length(.19*stature)
   if not flat and strength<.01 and weight>0.:
    var release=inv*s.release[i]/stature*weight*(1.-smoothstep(0.,.52,air))
    foot.x+=release.x
    foot.z+=release.z
   anchored[i]=null
  if settle:
   foot=inv*(s.soles[i]-ground)/stature
   lift=maxf(0.,foot.y-.061)
   angle=0.
   yaw_foot=s.angles[i]
  elif s.ready and strength<.01:
   # Keep the recovery speed bounded if the travel direction reverses
   # or stride length collapses part way through a stop.
   var previous=inv*(s.soles[i]-ground)/stature
   var horizontal=Vector2(previous.x,previous.z)
   var target=Vector2(foot.x,foot.z)
   var limit=maxf(1.80,2.89*pace)*dt
   if horizontal.distance_squared_to(target)>limit*limit:
    var adjusted=horizontal.move_toward(target,limit)
    foot.x=adjusted.x
    foot.z=adjusted.y
    anchored[i]=null
   yaw_foot=rotate_toward(s.angles[i],yaw_foot,dt*10.5)
  if s.ready and strength<.01:angle=move_toward(s.pitch[i],angle,dt*(9.+run*5.))
  if not settle:
   s.stance[i]=anchored[i]!=null
   s.soles[i]=ground+frame*Vector3(foot.x,.061+lift*weight,foot.z)*stature
   s.angles[i]=yaw_foot
  s.pitch[i]=angle
  var axis=Basis(U,yaw_foot)
  var place=ground+frame*foot*stature
  var slope=axis.z*.115*stature
  var ahead=g.surface_height(place.x-slope.x,place.z-slope.z)
  var back=g.surface_height(place.x+slope.x,place.z+slope.z)
  var grade=clampf(atan2(ahead-back,.23*stature),-.30,.30)*(1.-smoothstep(.015,.12,lift))
  var sample=Sole.sample(m.profile,angle)
  var rolled=cos(grade)*sample.y+sin(grade)*(sample.x-.061)
  var height=.061/cos(grade)+cos(grade)*(sample.x-.061)-sin(grade)*sample.y
  foot+=inv*axis.z*rolled
  angle+=grade
  foot.y=clampf(((ahead+back)*.5-ground.y)/stature,-.12,.13)+height+lift*(1. if settle else weight)
  if strength>0.:
   var bend=g.verandas.pitch(steps,ground,-frame.z,i,weight)
   var step_at=g.verandas.contact(steps,ground,-frame.z,stature,i,weight,Sole.support(m.profile,bend),bend)
   foot=foot.lerp(inv*(step_at-ground)/stature,strength)
   angle=lerpf(angle,bend,strength)
   yaw_foot=lerp_angle(yaw_foot,heading,strength)
  swing.append(foot)
  shoes.append(angle)
  directions.append(Basis(U,yaw_foot))
  var socket=hip+m.body.basis*(X*(side*.104))
  var horizontal=Vector2(socket.x-foot.x,socket.z-foot.z)
  var ceiling=foot.y+sqrt(maxf(.08,LEG*LEG-.003-horizontal.length_squared()))
  hip.y=minf(hip.y,ceiling+hip.y-socket.y)
 s.ready=true
 m.grounded=anchored
 m.body.position=hip-m.body.basis*(U*.79)
 for i in 2:
  var side=i*2.-1.
  g.plant(m,i,ground+frame*swing[i]*stature,-directions[i].z)
  m.feet[i].global_basis=(directions[i]*Basis(X,shoes[i])).scaled(Vector3.ONE*stature)
  var forward=side*beat
  var pump=(-.136-.291*run)+swing_size*forward*(.414+.407*run+.059*sprint)
  var elbow=.48+.14*young+.17*age+.812*run+forward*(.179+.164*run)
  var spread=.126+.044*young+.09*run+.074*maxf(0.,-forward)+absf(turn)*.131
  var extra=.052 if m.profile.bottom in [3,6,7,9] or m.profile.top==6 else (.034 if m.profile.build in [2,3] else 0.)
  var arm=m.arms[i]
  arm.position=Vector3(side*(.185 if m.woman else .207),1.286,0.)
  arm.rotation=Vector3(lerpf(-.125+.024*sin(idle),pump-pitch,weight)-side*.184*turn,0.,side*(lerpf(.135,spread,weight)+extra))
  m.fore[i].rotation=Vector3(lerpf(.305,elbow,weight),side*(.135+.082*run)*weight,-side*.076*weight)
  m.hands[i].rotation=Vector3(-.071*weight,.113*side*weight,0.)
