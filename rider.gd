extends RefCounted
# Vehicle-local metres, +Z travel, +X rider's left. Feet use contact points on
# the soles. Hands follow the fork's current transform, including rake.
const U=Vector3.UP
const F=Vector3.BACK
const X=Vector3.RIGHT
const Path=preload("res://stepin.gd")
const Craft=preload("res://craft.gd")
const HandForm=preload("res://hand_form.gd")
const SEAT={"bullet":Vector3(0,.800,-.247),"scooter":Vector3(0,.772,-.153)}
const GRIP={"bullet":Vector3(.330,1.055,.275),"scooter":Vector3(.267,.993,.384)}
const PEG={"bullet":Vector3(.244,.294,-.020),"scooter":Vector3(.132,.234,.190)}
const CENTER={"bullet":Vector3(0,.866,.417),"scooter":Vector3(0,.957,.455)}
const BAR_WRIST=Vector3(0,.044,-.053)
const OPPOSITE=Basis(Vector3.UP,PI)

static func start(kind:String,side:float=1.) -> Vector3:
 return Vector3(.525*side,0.,-.15 if kind=="bullet" else -.07)

static func _fold(a:float,u:float,width:float,calf:bool):
 var r=width*((.093-.017*u) if calf else (.117-.025*u))
 r+=(.004+.003*u)*sin(8.*a+u)+.003*cos(13.*a-2.*u)
 var drop=.249 if calf else .347
 return Vector3(cos(a)*r,-u*drop+.01*sin(a*2.)*u,sin(a)*r)

# Tuck the lower cloth up around the thighs on the Bullet. A single
# skirt here would stretch across the tank and the back of the saddle.
static func _tuck(b,leg,m):
 var p=m.profile
 if not m.has_wrap:
  # Bifurcated garments follow each leg. Keep the same visibility
  # handles used by the transition back to walking, without another mesh.
  var node=Node3D.new()
  leg.add_child(node)
  return node
 # A short tunic is gathered at the upper thigh. A tucked lungi has
 # no loose hem at the ankle. Preserve the outfit's colours and border.
 var tunic=m.tunic
 var high=tunic or p.folded or p.bottom==9
 if tunic:
  # The jacket continues below the waist. Cover the upper edge of
  # the trousers when the pelvis leans forward over a petrol tank.
  b.egg(Vector3(0,.008,0),Vector3(.117,.113,.111),p.shirt,18,10)
 var wrap=_panel(b,leg,p,false,high,tunic)
 wrap.name="TuckedCloth"
 if not high:
  _panel(b,wrap,p,true,false,false).name="GatheredHem"
 return wrap

static func _panel(b,parent,p,calf:bool,high_hem:bool,tunic:bool):
 var checked=(p.bottom==2 and not tunic) or (tunic and p.pattern==2)
 var width=[1.,.99,1.03,1.05,1.][p.build]
 if tunic:width*=1.084
 if calf:
  # Round off the join where the upper and lower cloth meet at a
  # bent knee. Both sections follow the same pivot through mounting.
  b.egg(Vector3.ZERO,Vector3(.092,.092,.092)*width,p.cloth,18,10)
 var stations=[-.12,.02,.34,.60,.79]
 if checked:
  stations=[-.12]
  for j in 18:stations.append(.048*j)
 stations.append_array([.854,.868,.901,.947,.985,1.])
 var count=48 if checked else 36
 for j in range(1,stations.size()):
  var u=stations[j-1]
  var v=stations[j]
  var edge=stations.size()-1-j
  var trim=(edge==4 and p.border==0) or (edge==1 and p.border!=3) or (edge==2 and p.border==2)
  for k in count:
   var hue:Color=p.shirt if tunic else p.cloth
   if trim and (calf or high_hem):
    hue=p.trim
   elif checked:
    var cross=int((j%4)==0)+int((k%6)==0)
    hue=hue.lerp(p.trim,.26*cross)
    if k%6==3 or j%4==2:hue=hue.darkened(.16)
   elif tunic:
    if p.pattern==1 and k%5==0:hue=hue.lightened(.12)
    if p.pattern==3 and k%10<4:hue=hue.darkened(.16)
   var low=k*TAU/count
   var high=low+TAU/count
   b.face(_fold(low,u,width,calf),_fold(high,u,width,calf),_fold(high,v,width,calf),_fold(low,v,width,calf),hue)
 return b.flush(parent)

# A single sheet runs from the waistband to a shared hem. Only its knee
# supports and waistband move. Keep the mesh for the next time we mount.
static func _cycle_drape(m):
 var p=m.profile
 # The walking rig paints cloth on the thighs underneath its long
 # wrap. The bike exposes the knees, including their inner edges.
 if preload("res://identity.gd").can_tuck(p):
  m.cycle_skin=StandardMaterial3D.new()
  m.cycle_skin.albedo_color=p.skin
  m.cycle_skin.roughness=.86
  m.cycle_skin.cull_mode=BaseMaterial3D.CULL_DISABLED
  m.leg_materials=[m.legs[0].material_override,m.legs[1].material_override]
 var cloth=PlaneMesh.new()
 cloth.orientation=PlaneMesh.FACE_Z
 cloth.subdivide_width=95
 cloth.subdivide_depth=23
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://cycling_mundu.gdshader")
 var dye:Color=p.shirt if m.tunic else p.cloth
 mat.set_shader_parameter(&"dye",Vector3(dye.r,dye.g,dye.b))
 mat.set_shader_parameter(&"braid",Vector3(p.trim.r,p.trim.g,p.trim.b))
 mat.set_shader_parameter(&"border",p.border)
 mat.set_shader_parameter(&"checks",p.pattern==2 if m.tunic else p.bottom==2)
 mat.set_shader_parameter(&"tucked",m.has("cycle_skin"))
 mat.set_shader_parameter(&"waist",[1.,.92,1.05,1.11,.97][p.build]*(.96 if p.female else 1.)*(1.09 if m.tunic else 1.))
 var drape=MeshInstance3D.new()
 drape.name="CyclingDrape"
 drape.mesh=cloth
 drape.material_override=mat
 drape.custom_aabb=AABB(Vector3(-.5,-.52,-.62),Vector3(1.,.92,1.))
 m.root.add_child(drape)
 return drape

static func cycle_wrap(m,enabled):
 if not m.has_wrap:return
 if not m.has("cycle_drape"):
  if not enabled:return
  m.cycle_drape=_cycle_drape(m)
 var drape:MeshInstance3D=m.cycle_drape
 if m.has("cycle_skin") and enabled!=m.get("cycle_fold",false):
  for i in 2:
   m.legs[i].material_override=m.cycle_skin if enabled else m.leg_materials[i]
 m.cycle_fold=enabled
 m.wrap.visible=not enabled
 drape.visible=enabled
 if not enabled:return
 # Read the solved leg pose in bicycle space so handlebar lean rotates
 # only the waistband and never pulls the bottom off the pedalling knee.
 drape.position=m.root.to_local(m.hips.global_position)
 var mat:ShaderMaterial=drape.material_override
 mat.set_shader_parameter(&"belt",m.body.basis)
 var left=drape.to_local(m.knees[0].global_position)
 var right=drape.to_local(m.knees[1].global_position)
 mat.set_shader_parameter(&"knee_l",left)
 mat.set_shader_parameter(&"knee_r",right)
 # Normalize about one ordinary pedal stroke. Stopping holds the
 # fabric still, and walking the bike cannot overstretch the fold.
 mat.set_shader_parameter(&"lift",clampf((right.y-left.y)/.125,-1.,1.))

static func _prepare(m):
 if m.has("gripping"):return
 var b=Craft.new()
 b.anatomical=true
 m.gripping=[]
 m.folds=[]
 var skin=m.profile.skin
 for i in 2:
  var s=1.-2.*i
  var knuckles=[]
  for k in 4:
   var at=Vector3(s*(k-1.5)*.019,.033,.012-.002*absf(k-1.))
   knuckles.append(at)
   if k<2:continue
   # The shorter little finger lands earlier around the rubber.
   var curl=2.72 if k==2 else 2.36
   var width=.0103 if k==2 else .0091
   var points=[at]
   for n in 4:
    var angle=lerpf(.94,curl,n/3.)
    points.append(X*at.x+(U*cos(angle)+F*sin(angle))*(.020+width*(1.1-n*.08)))
   HandForm.digit(b,points,skin,width,U*cos(curl)+F*sin(curl))
  HandForm.palm(b,BAR_WRIST,knuckles,skin,U,.020)
  HandForm.digit(b,[Vector3(-s*.016,.032,-.044),Vector3(-s*.033,.02,-.035),
   Vector3(-s*.043,-.001,-.033),Vector3(-s*.042,-.018,-.027),
   Vector3(-s*.033,-.026,-.016)],skin,.014,-U,true)
  var hand=b.flush(m.fore[i])
  hand.name="Fingers"
  m.gripping.append(hand)
  for k in 2:
   var chain=Node3D.new()
   chain.name="Index" if k==0 else "Middle"
   hand.add_child(chain)
   lever_finger(chain,skin,k)
  m.folds.append(_tuck(b,m.legs[i],m))

# Shared with the auto clutch. Build each finger once, then articulate
# the three phalanges against a separate contact along the live lever.
static func lever_finger(parent,skin,k:int):
 var b=Craft.new()
 b.anatomical=true
 var width=[.0102,.0106,.0098,.0088][k]
 var chain=[]
 for j in 2:
  var r=width*(1.-.07*j)
  b.rod(Vector3.ZERO,F*.038,r,skin,r*.9,10)
  b.egg(F*.038,Vector3.ONE*r,skin,10,6)
  chain.append(b.flush(parent))
 HandForm.digit(b,[Vector3.ZERO,F*.009,F*.019],skin,width*.91,U)
 chain.append(b.flush(parent))
 var tip=Node3D.new()
 parent.add_child(tip)
 chain.append(tip)
 return chain

static func lever_pose(chain,start:Vector3,pad:Vector3,tip:Vector3,k:int,hold=1.):
 var span=pad-start
 var bow=Vector3(0.,span.z,-span.y).normalized()
 var length0=[.037,.039,.037,.033][k]
 var joint=start+span*.54+bow*sqrt(maxf(.000032,length0*length0-span.length_squared()*.25))
 # Follow the rubber's convex surface when the hand leaves the lever.
 # A free two-link solve would push the knuckle far out over the bar.
 if hold<1.:joint=Vector3(start.x,.012,.031).lerp(joint,hold)
 var points=[start,joint,pad,tip]
 for j in 3:
  var delta=points[j+1]-points[j]
  var basis=Basis(X,-atan2(delta.y,delta.z)).scaled_local(Vector3(1.,1.,delta.length()/(.019 if j==2 else .038)))
  chain[j].transform=Transform3D(basis,points[j])
 chain[3].position=tip

static func _fingers(hand,i,s,controls,grasp):
 var p=Vector3.ZERO
 var q=Vector3.ZERO
 var hold=0.
 if controls:
  var lever=controls.bars[i]
  var a=Vector3(.291*s,1.025,.372) if controls.big else Vector3(.212*s,.980,.455)
  var b=Vector3(.384*s,1.016,.323) if controls.big else Vector3(.313*s,.974,.439)
  var pivot=lever.position+lever.get_parent().position
  p=hand.to_local(lever.to_global(a-pivot))
  q=hand.to_local(lever.to_global(b-pivot))
  hold=grasp*(1. if i==0 else 1.-smoothstep(.04,.31,-controls.roll.y))
 for k in 2:
  var x=s*(k-1.5)*.019
  var start=Vector3(x,.033,.010+.002*k)
  var pad=Vector3(x,-.010,.029)
  var tip=Vector3(x,-.028,.010-.003*k)
  if hold>0.:
   var at=p.lerp(q,(x-p.x)/(q.x-p.x) if absf(q.x-p.x)>.001 else .5)
   pad=pad.lerp(at+F*(.015 if controls.big else .014),hold)
   tip=tip.lerp(at+Vector3(0,-.016,.007),hold)
  lever_pose(hand.get_child(k).get_children(),start,pad,tip,k,hold)

static func _align(bone,v:Vector3,length0:float,size:float):
 var axis=Basis(Quaternion(Vector3.DOWN,v.normalized()))
 bone.global_basis=axis.scaled_local(Vector3(size,v.length()/length0,size))

static func grip_axis(kind:String,s:float):
 var sweep=Vector3(1.,-.0862*s,-.3793*s) if kind=="bullet" else Vector3(1.,0.,-.161*s)
 return sweep.normalized()

static func _arm(g,m,art,kind:String,i:int,t:float,steer:float,side:float,size:float,controls):
 var s=1.-2.*i
 var shoulder:Vector3=m.arms[i].global_position
 var grip:Vector3=GRIP[kind]
 grip.x*=s
 var pivot:Vector3=CENTER[kind]
 var fork=art.get_node_or_null("Fork")
 var axis=Vector3(0,1,-.492).normalized() if kind=="bullet" else U
 var bar=Basis(axis,steer)
 if fork:
  pivot=fork.position
  bar=fork.basis.orthonormalized()
 var frame=art.global_basis*bar
 # The period Bullet has strongly swept bars. Roll the wrist around each
 # grip axis and fit the shoulder to that same frame on both steering locks.
 frame=frame*Basis(Quaternion(X,grip_axis(kind,s)))
 if controls:frame=frame*Basis(X,controls.roll[i])
 var target=art.to_global(pivot+bar*(grip-pivot))
 var weight=smoothstep(.022,.254,t) if s==side else smoothstep(.067,.687,t)
 var free=shoulder+art.global_basis*Vector3(s*.05,-.482,.118)*size
 var wrist=target+frame*BAR_WRIST
 var point=free.lerp(wrist,weight)
 point+=art.global_basis*Vector3(.028*s,.106,-.074)*sin(PI*weight)
 if s!=side and weight>0. and weight<1.:
  var p=art.to_local(point)
  p.y=maxf(p.y,lerpf(.658,1.184,smoothstep(.067,.237,t))-.18*smoothstep(.44,.69,t))
  p.z=minf(p.z,(.14 if kind=="bullet" else .187)+.15*smoothstep(.455,.695,t))
  point=art.to_global(p)
 var dir=point-shoulder
 # Advance the collarbone a little under load instead of extending only
 # the forearm. Both arm segments then solve to the same wrist location.
 m.arms[i].global_position+=dir.normalized()*clampf(dir.length()-.483*size,0.,.067)
 shoulder=m.arms[i].global_position
 dir=point-shoulder
 var d=minf(dir.length(),.526*size)
 var reach=shoulder+dir.normalized()*d
 var pole=art.global_basis*Vector3(.72*s,-1.,-.62)
 var elbow=g.limb_joint(shoulder,reach,pole,.282*size,.232*size)
 _align(m.arms[i],elbow-shoulder,.284,size)
 _align(m.fore[i],reach-elbow,.23,size)
 m.hands[i].visible=weight<.70
 m.gripping[i].visible=not m.hands[i].visible
 m.gripping[i].global_transform=Transform3D(frame,reach-frame*BAR_WRIST)
 if m.gripping[i].visible:_fingers(m.gripping[i],i,s,controls,smoothstep(.95,1.,weight))

# A rolled foot pivots over the front of the sandal. Approximate the sole
# with its original ellipsoid instead of rotating the toe below the road.
static func _ankle(p:Vector3,rot:Basis,size:float) -> Vector3:
 var n=rot.transposed()*U
 var y=.035*n.y+.051*n.z+(Vector3(.074,.026,.136)*n).length()
 return p+U*y*size


static func _leg(g,m,art,kind:String,i:int,t:float,side:float,plant:float,y:float,reverse:float,size:float,controls):
 var s=1.-2.*i
 var big=kind=="bullet"
 var z=-.15 if big else -.07
 var floor_pt=Vector3(s*.30,y,z+.020)
 var pegs:Vector3=PEG[kind]
 pegs.x*=s
 # Rise onto the ball of the supporting foot, particularly on a high
 # saddle. Its tip stays in contact instead of extending the shin.
 var tip_toe=clampf((1.045-size)/.19,0.,1.)
 var step_angle=(.669 if big else .607)+tip_toe*.49
 var angle=Basis(U,s*.22)*OPPOSITE*Basis(X,-step_angle)
 var stop=_ankle(floor_pt,angle,size)
 var support=s==side
 var distance=.052 if big else .051
 var bar=Basis(U,.057*s if big else .009*s)*OPPOSITE
 if controls:
  if big:pegs.x-=.028*s
  if not big and i==1:pegs.z-=.027
  bar=Basis(X,controls.pitch[i])*bar
 var on=pegs-bar*Vector3(0,-.061,-distance)*size
 var pole=Vector3(s*(1.03 if big else .201),0.,1.)
 var ankle=stop
 var foot_angle=angle
 if t<1.:
  var at=Vector3(.525*side+s*.104*size,.061*size+y,z+.028*(s*side))
  var flat=Basis(U,-.35*side)*OPPOSITE
  if support:
   ankle=Path._trace([Path._k(at,0),Path._k(at,.078),Vector4(.472*side,y+.157,z+.116,.166),Path._k(stop,.254),Path._k(stop,1.)],t)
   foot_angle=flat.slerp(angle,smoothstep(.08,.26,t))
  elif big:
   # Fold the trailing leg as it rises. The knee leads around the rear
   # saddle, then turns forward before the ball of the foot finds the peg.
   ankle=Path._trace([Path._k(at,0.),Path._k(at,.256),
     Vector4(.397*side,.328,-.468,.345),Vector4(.355*side,.842,-.793,.436),
     Vector4(.018*side,1.157,-.738,.53),Vector4(-.323*side,1.016,-.71,.618),
     Vector4(-.436*side,.681,-.463,.71),Vector4(-.326*side,.464,-.154,.8),
     Path._k(on,.911),Path._k(on,1.)],t)
   pole=Path._trace([Vector4(.14*s,0.,1.,0.),Vector4(.144*s,0.,1.,.254),
     Vector4(.871*side,-.33,.14,.383),Vector4(.58*side,.716,-.13,.472),
     Vector4(.002,1.,-.12,.537),Vector4(-.772*side,.71,.08,.636),
     Vector4(-1.04*side,.085,.32,.727),Path._k(pole,.906),Path._k(pole,1.)],t)
   foot_angle=flat.slerp(bar,smoothstep(.255,.85,t))*Basis(X,-.725*sin(PI*smoothstep(.268,.829,t)))
  else:
   # Step through the open space behind the leg shield. The far foot
   # touches the deck before the rider transfers weight to the saddle.
   ankle=Path._trace([Path._k(at,0.),Path._k(at,.256),
     Vector4(.376*side,.344,.074,.395),Vector4(.269*side,.435,.132,.47),
     Vector4(.015*side,.416,.144,.55),Vector4(-.122*side,.368,.145,.649),
     Path._k(on,.747),Path._k(on,1.)],t)
   pole=Vector3(.176*s,0.,1.)
   foot_angle=flat.slerp(bar,smoothstep(.28,.59,t))
 else:
  var amount=plant if support else reverse
  var pulse=m.get("backstep",0.)+(0. if support else PI)
  stop.z+=.135*cos(pulse)*reverse
  stop.y+=.092*maxf(sin(pulse),0.)*reverse
  ankle=on.lerp(stop,amount)
  ankle+=Vector3(.133*s,.096,-.019)*sin(PI*amount)
  foot_angle=bar.slerp(angle,amount)
 var hip:Vector3=m.legs[i].global_position
 var world:Vector3=art.to_global(ankle)
 var length0=maxf(.355*size,hip.distance_to(world)*.505)
 var knee=g.limb_joint(hip,world,art.global_basis*pole,length0,length0)
 _align(m.legs[i],knee-hip,.355,size)
 _align(m.knees[i],world-knee,.355,size)
 m.feet[i].global_basis=(art.global_basis*foot_angle).scaled(Vector3.ONE*size)
 if m.folds[i].visible and m.folds[i].get_child_count():
  m.folds[i].get_child(0).transform=m.knees[i].transform

static func place(g,m,art,kind:String,t:float,speed:float,steer:float,accel:float,dt:float,side:float=1.,plant:float=0.,mount_ground:float=0.,controls=null):
 t=clampf(t,0.,1.)
 side=1. if side>=0 else -1.
 var big=kind=="bullet"
 var peak=1.-smoothstep(.57,.831,t)
 var action=smoothstep(.199,.443,t)*peak
 var moving=t>=1.
 var reverse=smoothstep(.018,.41,-speed) if moving else 0.
 if moving and speed<0.:m.backstep=m.get("backstep",0.)+(-speed)*dt*11.7
 g.pose(m,dt,0.,0)
 _prepare(m)
 m.ride_active=true
 m.stride=0.
 var gear=smoothstep(.16,.274,t)
 # Preserve standing stature through the approach. Blend the shortest
 # riders into the reach envelope as the far arm takes the handlebar.
 var stature=m.profile.height/178.
 var frame_fit=maxf(stature,.855 if m.profile.child else .92)
 var size=lerpf(stature,frame_fit,smoothstep(.03,.56,t))
 var short=smoothstep(0.,.065,.92-frame_fit)
 var loose=m.has_wrap
 # The Chetak's step-through deck leaves room for a continuous drape.
 if not big:m.lap_mix=smoothstep(.23,.79,t)
 for i in 2:m.folds[i].visible=big and gear>.46 and loose
 m.wrap.visible=not m.folds[0].visible and loose
 var at=start(kind,side)
 at.y=.766+mount_ground
 # Smaller riders sit towards the nose of the saddle. This keeps both
 # wrists attached to the bars without extending one forearm at full lock.
 var rolling:Vector3=SEAT[kind]+U*.097+F*short*(.037 if big else .041)
 var rest=clampf((1.045-size)/.19,0.,1.)
 var balance=Vector3((.067+.075*rest)*side,-.034-.041*rest,-.013)
 var stopped=rolling+balance
 var z=at.z
 var hip=Path._trace([Path._k(at,0.),Vector4(.493*side,.743+mount_ground,z,.145),
   Vector4(.386*side,.788+mount_ground,z,.254),Vector4(.291*side,.889 if big else .844,z-.046,.425),
   Vector4(.163*side,.963 if big else .917,z-.052,.575),Vector4(.092*side,.926 if big else .894,z-.045,.719),
   Path._k(stopped,.897),Path._k(stopped,1.)],t)
 if moving:
  # Slide to one side to put a toe down, then centre on the saddle
  # for low-speed walking. The hands continue to follow the fork.
  hip=rolling.lerp(stopped,plant)
  hip.x=lerpf(hip.x,0.,reverse)
  hip.y+=reverse*.02
 hip.y+=(size-1.)*lerpf(.766,.097,smoothstep(.11,.52,t))
 # Pitch, braking and steering work in the same frame as the rolling
 # chassis. The torso follows the line into the bend, the head levels.
 var angle=-.35*side*(1.-smoothstep(.026,.71,t))+.761*steer
 var forward=.02+smoothstep(.014,.247,t)*(.246 if big else .226)
 forward+=action*(.173 if big else .126)
 forward+=.089*smoothstep(2.,13.,speed)-clampf(accel*.012,-.083,.068)
 forward+=.087*absf(steer)+short*.061*smoothstep(.16,.66,t)
 var roll=-side*(.115*action+.083*smoothstep(.017,.243,t)*peak)
 roll+=steer*.25*smoothstep(.33,5.,absf(speed))
 roll-=side*(.077+.167*rest)*(plant*(1.-reverse) if moving else smoothstep(.65,.915,t))
 var basis=art.global_basis*Basis(U,angle)*OPPOSITE
 m.root.global_transform=Transform3D(basis.scaled(Vector3.ONE*size),art.to_global(hip-U*.79*size))
 m.body.rotation=Vector3(-forward,0.,roll)
 m.head.rotation=Vector3(.88*forward-.168*action,.444*steer,-.64*roll)
 if moving and "inertia" in g:g.inertia.rider_pose(art,m)
 m.body.position=U*.79-m.body.basis*(U*.79)
 for i in 2:
  _leg(g,m,art,kind,i,t,side,plant,mount_ground,reverse,size,controls)
  _arm(g,m,art,kind,i,t,steer,side,size,controls)
 g.finish_clothes(m)

