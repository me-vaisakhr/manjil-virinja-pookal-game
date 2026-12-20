extends RefCounted
# A full cycle advances from one heel strike to the next on the same foot.
# Derive the phase from distance travelled, not the requested movement key.
const U=Vector3.UP
const X=Vector3.RIGHT
const F=Vector3.FORWARD
const LEG=.71

static func gait(g,m,dt:float,speed:float):
 var stature=m.root.global_basis.get_scale().x
 var pace=minf(speed/stature,6.5)
 var age=smoothstep(45.,78.,m.profile.age)
 # Smaller children turn over their feet more rapidly. Local stride
 # length still derives from actual travel and contact remains planted.
 var young=1.-smoothstep(5.,18.,m.profile.age)
 var tempo=[1.,1.061,1.034,.965,.934][m.profile.manner]+.04*age+.082*young
 var swing_size=[1.,1.115,.84,.975,.91][m.profile.manner]-.12*age+.098*young
 var prior=m.get("pace",0.)
 m.pace=move_toward(prior,pace,dt*18.)
 var idle=m.rest*TAU
 var run=smoothstep(1.74,3.48,m.pace)
 var sprint=smoothstep(3.55,6.35,m.pace)
 var weight=smoothstep(0.,1.,m.stride)
 var rate=.57+.29*minf(1.73,m.pace)+.365*run+.35*sprint
 var span=clampf(m.pace/(rate*tempo),.61,3.63)
 var stance=minf(.595,lerpf(.69,.665,run)/span)
 var old=m.phase
 # Advance into a settling step when the controls are released.
 m.phase+=dt*lerpf(.66,pace/span,weight)
 var q=fposmod(m.phase,1.)
 var wave=cos(TAU*(q+.033))
 m.heels=weight>.5 and pace>.18 and floori(m.phase*2.)!=floori(old*2.)
 m.gait=weight*run
 var pitch=-.029-.031*age+.012*young-weight*(.032+.086*run+.049*sprint)
 var yaw=(.088+.063*run+.025*sprint)*wave*weight
 var lean=(.018+.012*run+.006*young)*sin(TAU*(q-.033))*weight
 m.body.rotation=Vector3(pitch,yaw,lean)
 m.head.rotation.x=lerpf(m.head.rotation.x,-pitch*.74,weight*.8)
 m.head.rotation.y=lerpf(m.head.rotation.y,-yaw*.69,weight*.82)
 m.head.rotation.z=-lean*.78
 # Slightly wider foot separation on a walk, narrower under the body at speed.
 var anchored=m.get("grounded", [null,null])
 var swing=[]
 var shoes=[]
 var frame=m.root.global_basis.orthonormalized()
 var ground=m.root.global_position
 var steps=g.verandas.near_run(ground) if m.get("avatar",false) and "verandas" in g else null
 var strength=0.
 if steps:
  var s=(ground-steps.start).dot(steps.inside)
  strength=g.verandas.weight(s)*smoothstep(.59,.94,absf(frame.z.dot(steps.inside)))
  if strength>0.:
   var beat=cos(PI*s/g.verandas.RUN)
   wave=lerpf(wave,beat*signf(-frame.z.dot(steps.inside)),strength)
   m.gait=maxf(m.gait,strength*.93)
   m.body.rotation.x-=.072*strength*weight
 var hip=Vector3(-.018*weight*sin(TAU*q),.762+.002*sin(idle),0.)
 var walk_y=.709-(.027+.006*young)*cos(2.*TAU*q)
 var run_y=.698-(.036+.007*young)*cos(2.*TAU*(q-.113))
 hip.y=lerpf(hip.y,lerpf(walk_y,run_y,run),weight)
 if strength>0.:
  # Average support under the pelvis rather than bobbing over each edge.
  var d=clampf((ground-steps.start).dot(steps.inside)/g.verandas.RUN,0.,3.)
  var level=steps.start.y+g.verandas.RISE*d
  hip.y=lerpf(hip.y,.713+(level-ground.y)/stature-.013*cos(TAU*d),strength)
 for i in 2:
  var side=i*2.-1.
  var t=fposmod(q+.5*i,1.)
  var flat=t<=stance
  var ground_t=minf(1.,t/stance)
  var air=maxf(0.,(t-stance)/(1.-stance))
  var heel=.146-.09*run
  var toe=-.47-.28*run
  var angle=heel*(1.-smoothstep(0.,.32,ground_t))+toe*smoothstep(.45,1.,ground_t)
  var reach=span*stance
  var z=reach*(ground_t-.39)
  var lift=0.
  if not flat:
   # Push off, fold the heel behind the knee, then reach forward for
   # the next strike. Both ends meet the moving contact track.
   var d=span*(1.-stance)
   var rear=reach*.61
   var front=rear-reach
   z=bezier_interpolate(rear,rear+d*.21,front-d*.178,front,air)
   var curl=.16+.25*run
   angle=toe-curl*smoothstep(0.,.23,air)+(heel-toe+curl)*smoothstep(.26,.85,air)
   lift=(.068+.012*young+.162*run+.057*sprint)*pow(sin(PI*air),1.32)*(1.53-.58*air)
   # The calf cannot swing all the way to the seat in an untucked
   # ankle-length garment. The planted phase and foot speed stay intact.
   if m.profile.bottom in [1,2,3,5] and not m.profile.get("folded",false):
    lift*=1.-.22*run
  angle*=weight
  var foot=Vector3(side*(.112-.022*weight*run),0.,z*weight)
  var contact=ground+frame*foot*stature
  if flat and weight>.99:
   if anchored[i]!=null and contact.distance_squared_to(anchored[i])<.055*.055:
    var correction=frame.inverse()*(anchored[i]-ground)/stature
    foot.x=correction.x
    foot.z=correction.z
   else:anchored[i]=contact
  else:anchored[i]=null
  var place=ground+frame*foot*stature
  var slope=frame.z*.115*stature
  var ahead=g.surface_height(place.x-slope.x,place.z-slope.z)
  var back=g.surface_height(place.x+slope.x,place.z+slope.z)
  angle+=clampf(atan2(ahead-back,.23*stature),-.30,.30)*(1.-smoothstep(.015,.12,lift))
  # Support function of this rig's oval sandal. No toe scraping when
  # the ankle rotates up for the swing, or balancing on a buried heel.
  var ca=cos(angle)
  var sa=sin(angle)
  var sole=.035*ca-.051*sa+Vector2(.026*ca,.136*sa).length()
  foot.y=clampf(((ahead+back)*.5-ground.y)/stature,-.12,.13)+sole+lift*weight
  if strength>0.:
   var step_at=g.verandas.contact(steps,ground,-frame.z,stature,i,weight)
   foot=foot.lerp(frame.inverse()*(step_at-ground)/stature,strength)
   angle*=1.-strength
   anchored[i]=null
  swing.append(foot)
  shoes.append(angle)
  var socket=hip+m.body.basis*(X*(side*.104))
  var horizontal=Vector2(socket.x-foot.x,socket.z-foot.z)
  var ceiling=foot.y+sqrt(maxf(.08,LEG*LEG-.004-horizontal.length_squared()))
  hip.y=minf(hip.y,ceiling+hip.y-socket.y)
 m.grounded=anchored
 m.body.position=hip-m.body.basis*(U*.79)
 for i in 2:
  var side=i*2.-1.
  g.plant(m,i,ground+frame*swing[i]*stature,frame*F)
  m.feet[i].global_basis=(frame*Basis(X,shoes[i])).scaled(Vector3.ONE*stature)
  # The opposite shoulder leads the leg. The forearm stays off the
  # torso on the backswing and the hand recovers toward the sternum.
  var forward=side*wave
  var pump=(-.087-.14*run)+swing_size*forward*(.292+.39*run+.117*sprint)
  var elbow=.472+.101*young+.727*run+.185*sprint+forward*(.104+.122*run)
  var spread=.151+.045*young+.123*run+.073*maxf(0.,-forward)*run
  # Keep knuckles clear of loose pleats and the sides of a full tunic.
  var extra=.052 if m.profile.bottom in [3,6,7,9] or m.profile.top==6 else (.034 if m.profile.build in [2,3] else 0.)
  var arm=m.arms[i]
  arm.position=Vector3(side*(.185 if m.woman else .207),1.286,0.)
  arm.rotation=Vector3(lerpf(-.125+.024*sin(idle),pump-pitch,weight),0.,side*(lerpf(.135,spread,weight)+extra))
  m.fore[i].rotation=Vector3(lerpf(.305,elbow,weight),side*.21*weight*run,-side*.063*weight)
  m.hands[i].rotation=Vector3(-.047*weight,.086*side*weight,0.)
