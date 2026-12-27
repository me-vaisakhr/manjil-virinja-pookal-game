extends RefCounted

# Independent clocks per person. These streams must never advance the world's
# RNG (traffic and weather) or fall into sync when a crowd spawns together.
const SocialPose=preload("res://social_pose.gd")
const Acting=preload("res://face_performance.gd")
const Portrait=preload("res://portrait.gd")
const Hair=preload("res://hair14.gd")
const Tailor=preload("res://tailor.gd")

# Calm, lively, reserved, proud, relaxed. Posture is in radians.
const TEMPO=[.92,1.21,.95,1.02,.83]
const EMPHASIS=[.84,1.12,.65,.95,1.]
const CHEST=[.006,.003,-.019,.034,-.024]
const CHIN=[.008,.012,-.047,.045,-.009]
const SWAY=[.018,.026,.014,.012,.036]
# Neutral, warm, thoughtful, serious.
const SMILE=[.055,.59,.026,0.]
const BROW=[.015,.17,-.13,-.39]
const REPLY=[.39,.34,.22,.095]

static func _start(p):
 var rng=RandomNumberGenerator.new()
 rng.seed=hash("Kadavu/nuance/"+str(p.seed))
 return {
  "seed":p.seed,"rng":rng,"time":rng.randf_range(0.,67.),
  "tempo":rng.randf_range(.92,1.08),"bias":rng.randf_range(-1.,1.),
  "breath":rng.randf()*TAU,"inhale":rng.randf_range(3.35,4.75),
  "blink_in":rng.randf_range(.6,4.25),"blink_age":2.,"blink_span":.19,"double":false,
  "focus_in":rng.randf_range(.48,2.63),"focus":Vector2.ZERO,"eyes":Vector2.ZERO,
  "follow":Vector2.ZERO,"delay":0.,"fix_in":0.,"fix":Vector2.ZERO,
  "change_in":rng.randf_range(.85,4.9),"load":0.,"toward":rng.randf_range(-.74,.74),
  "next":rng.randf_range(1.4,5.8),"event":0,"side":1.,"elapsed":5.,"duration":1.,
  "contact":false,"affect":0.,"speaking":false,"mouth":0.,"beat":0.,
  "expression":{},"tracking":Vector2.ZERO,"track_wait":0.,
  "syllable":.16,"volume":0.,"words":0,"idle":0.,"motion":0.,"rest":[]
 }

# Restore only nodes we still own. Vehicle IK may have replaced a transform
# between frames. Never put an old standing pose back onto such a joint.
static func clear_pose(m):
 if not m.has("nuance"):return
 var cache=m.nuance.rest
 for item in cache:
  var node=item[0]
  if is_instance_valid(node) and node.transform==item[2]:node.transform=item[1]
 cache.clear()

static func _offset(s,node,t:Transform3D):
 s.rest.append([node,node.transform,t])
 node.transform=t

static func _rotate(s,node,angles:Vector3):
 var t=node.transform
 t.basis=t.basis*Basis.from_euler(angles)
 _offset(s,node,t)

static func _blink(s,dt:float,age:float)->float:
 s.blink_in-=dt
 s.blink_age+=dt
 if s.blink_in<=0.:
  s.blink_age=-s.blink_in
  s.blink_span=s.rng.randf_range(.158,.213)+.036*age
  s.blink_span+=.035*s.expression.get("peace",0.)+.043*s.expression.get("sorrow",0.)
  s.double=not s.double and s.rng.randf()<.105
  s.blink_in=s.blink_span+s.rng.randf_range(.082,.165) if s.double else s.rng.randf_range(2.35,6.25)
 if s.blink_age>=s.blink_span:return 0.
 # Faster closure than recovery with a brief closed interval.
 var k=s.blink_age/s.blink_span
 return smoothstep(0.,.305,k)-smoothstep(.465,1.,k)

static func _attention(s,dt:float,contact:bool,rate:float):
 var rng:RandomNumberGenerator=s.rng
 s.fix_in-=dt
 s.focus_in-=dt
 s.delay-=dt
 if contact!=s.contact:
  s.contact=contact
  s.focus_in=0.
  if contact:
   # A small nod follows recognition; don't interrupt a gesture mid-stroke.
   s.next=minf(s.next,.14+s.duration-maxf(0.,minf(s.elapsed,s.duration)))
 s.affect=lerpf(s.affect,1. if contact else 0.,1.-exp(-dt*(4.4 if contact else 1.9)))
 if s.focus_in<=0.:
  # Most glances return to the horizon, or to the listener during dialogue.
  var target=Vector2.ZERO
  if not contact and (s.focus==Vector2.ZERO or rng.randf()<.42):
   target=Vector2(rng.randf_range(-.76,.76),rng.randf_range(-.42,.28))
  elif contact and s.affect>.9 and rng.randf()<.32:
   target=Vector2(rng.randf_range(-.26,.26),rng.randf_range(-.30,.04))
  if (s.focus-target).length()>.56 and s.blink_age>.93 and rng.randf()<.52:
   s.blink_in=minf(s.blink_in,.022)
  s.focus=target
  s.delay=rng.randf_range(.085,.167)/rate
  s.focus_in=rng.randf_range(.76,2.9)/rate if target!=Vector2.ZERO else rng.randf_range(1.25,3.5)/rate
 if s.fix_in<=0.:
  s.fix=Vector2(rng.randf_range(-.083,.083),rng.randf_range(-.051,.051))
  s.fix_in=rng.randf_range(.23,.79)
 # Eyes arrive first. The neck follows and recentres the eyes in their sockets.
 if s.delay<=0.:s.follow=s.follow.lerp(s.focus,1.-exp(-6.6*rate*dt))
 s.eyes=s.eyes.lerp(s.focus+s.fix-s.follow*.49,1.-exp(-37.*dt))

# Queue a temporary, interruptible reaction without touching save data.
# Repeated input extends the cue rather than restarting the transition.
static func feel(m,mood:String,seconds:float=1.75,strength:float=1.):
 if not m:return
 if seconds<=0. or strength<=0. or mood=="neutral":
  m.erase("face_cue")
  return
 if not Acting.TONE.has(mood):return
 # Let surprise read before the next natural blink. A blink already
 # in progress still completes, and held cues never reset this delay.
 if mood in ["wonder","fear"] and m.has("nuance") and (not m.has("face_cue") or m.face_cue.mood!=mood):
  m.nuance.blink_in=maxf(m.nuance.blink_in,minf(.61,seconds))
 m.face_cue={"mood":mood,"left":seconds,"strength":clampf(strength,0.,1.)}

# For a world-space mark, the pupils jump first and refixate as the
# neck catches up. Game.attend owns commanded head turns. Only a free
# idle rig without an external neck controller needs our follow motion.
static func _gaze(m,s,dt,family):
 var look=s.eyes
 var follow=Vector2.ZERO
 if m.has("gaze_target"):
  m.gaze_ttl=maxf(0.,m.gaze_ttl-dt)
  if m.gaze_ttl>0.:
   var face=m.head.get_node("Portrait")
   var target=face.to_local(m.gaze_target)-Vector3(0.,Portrait.EYE_Y,-.142)
   if target.z<-.025:
    var yaw=atan2(target.x,-target.z)
    var pitch=atan2(target.y,Vector2(target.x,target.z).length())
    var actual=Vector2(clampf(yaw/.52,-1.,1.),clampf(pitch/.31,-1.,1.))
    var weight=clampf(m.gaze_weight,0.,1.)
    look=look.lerp(actual,.94*weight)
    if not m.has("gaze_delay"):
     if not s.has("mark") or s.mark.distance_to(actual)>.54:
      s.mark=actual
      s.track_wait=.09
     s.track_wait-=dt
     follow=actual*weight if s.track_wait<=0. else s.tracking
  else:
   m.erase("gaze_target")
   m.erase("gaze_delay")
 if not m.has("gaze_target"):s.erase("mark")
 s.tracking=s.tracking.lerp(follow,1.-exp(-8.4*dt))
 if family:
  look=look.lerp(family.look,family.focus)+family.glance
 return look

static func _gesture(s,dt:float,rate:float,manner:int,habit:int=0,intensity:int=1)->float:
 s.next-=dt
 s.elapsed+=dt
 if s.next<=0.:
  var rng:RandomNumberGenerator=s.rng
  # Nod, listening tilt, ease one shoulder, turn a wrist, open-hand emphasis.
  var choices=[[1,2,3,0],[0,4,3,2],[1,0,2,3],[2,0,3,1],[3,2,1,0]][manner]
  s.event=choices[rng.randi_range(0,3)]
  if habit>0 and (s.get("demo",false) or rng.randf()<.65):s.event=habit-1
  if s.get("demo",false):s.demo=false
  elif s.speaking:s.event=4 if rng.randf()<.58 else 0
  elif s.contact:s.event=0 if rng.randf()<.67 else 1
  s.side=-1. if rng.randf()<.5 else 1.
  s.elapsed=0.
  s.duration=[.69,1.69,1.29,1.43,1.31][s.event]*rng.randf_range(.87,1.19)/rate
  s.next=s.duration+rng.randf_range(2.6,6.7)*[1.44,1.,.73][intensity]/rate*(.47 if s.speaking else 1.)
 var t=s.elapsed/s.duration
 return smoothstep(.0,.34,t)-smoothstep(.43 if s.event==0 else .6,1.,t)

static func _standing(m,s,p,dt:float,rate:float,gain:float,gesture:float):
 var a=p.manner
 s.change_in-=dt
 if s.change_in<=0.:
  s.toward=(-1. if s.toward>0. else 1.)*s.rng.randf_range(.33,1.)
  s.change_in=s.rng.randf_range(3.,7.2)/rate
 s.load=lerpf(s.load,s.toward,1.-exp(-2.5*dt*rate))
 var w=s.idle
 var lift=sin(s.breath)*.87-.13*cos(2.*s.breath)
 var sway=(s.load+.18*s.bias)*SWAY[a]
 var settle=gesture if s.event==2 else 0.
 var lean=CHEST[a]+.008*lift-.013*s.affect-.012*settle
 var turn=.016*s.load-.049*s.follow.x
 var roll=sway+.014*settle*s.side
 # Rotate at the pelvis and countertransform the leg chains. Soles stay
 # exactly where the terrain solver planted them, even on a cross slope.
 var delta=Basis.from_euler(Vector3(lean,turn,roll)*w)
 var pivot:Vector3=m.hips.position
 var shift=Transform3D(delta,pivot-delta*pivot)
 var counter=shift.inverse()
 _offset(s,m.body,m.body.transform*shift)
 for leg in m.legs:_offset(s,leg,counter*leg.transform)
 var nod=gesture if s.event==0 else 0.
 var tilt=gesture*s.side if s.event==1 else 0.
 var aim=s.follow
 if m.has("gaze_target"):aim*=.08
 aim+=s.tracking
 var pitch=CHIN[a]+.126*aim.y-.67*lean-.096*nod+.017*s.mouth
 var yaw=-.27*aim.x-.46*turn+.013*s.bias
 var cant=-.74*roll+.068*tilt+.018*s.bias
 _rotate(s,m.head,Vector3(pitch,yaw,cant)*w)
 for i in 2:
  var side=2.*i-1.
  var local=gesture if side==s.side else 0.
  var wrist=local if s.event==3 else 0.
  var explain=local if s.event==4 else 0.
  var shoulder=local if s.event==2 else 0.
  var arm=m.arms[i]
  var t=arm.transform
  t.origin.y+=w*(.0028*lift+.009*shoulder)
  var swing=.013*side*s.load+.017*lift+.116*explain
  var open=.019*gain+.031*shoulder+.073*explain+.026*wrist
  t.basis=t.basis*Basis.from_euler(Vector3(swing,0.,side*open)*w)
  _offset(s,arm,t)
  _rotate(s,m.fore[i],Vector3(.037*gain+.12*wrist+.62*explain,-side*.18*explain,0.)*w)
  _rotate(s,m.hands[i],Vector3(.092*wrist-.113*explain,side*(.23*wrist+.46*explain),side*.072*explain)*w)

static func tick(_g,m,dt:float,engaged=false,talking=false,free_idle=false):
 if not m.has("profile"):return
 clear_pose(m)
 var p=m.profile
 if not m.has("nuance") or m.nuance.seed!=p.seed:m.nuance=_start(p)
 var s=m.nuance
 dt=clampf(dt,0.,.1)
 var age=smoothstep(42.,80.,float(p.age))
 var rate=TEMPO[p.manner]*s.tempo*(1.-.145*age)
 var gain=EMPHASIS[p.manner]*[.54,1.,1.21][p.get("intensity",1)]
 s.time+=dt
 s.breath+=dt*TAU*rate/s.inhale
 if s.breath>=TAU:
  s.breath-=TAU
  s.inhale=s.rng.randf_range(3.35,4.75)
 # The family controller runs after the job pose. Consume its last
 # request once, so a task, conversation and cue never advance separate
 # copies of the face in the same frame.
 var family=m.get("family_reaction")
 if family and family.get("ready",false):
  family.ready=false
  if family.exchange:talking=family.speaking
  if family.bite>.6:talking=false
  engaged=engaged or family.focus>.0
 else:family=null
 _attention(s,dt,engaged or talking,rate)
 Acting.speech(s,dt,talking,rate)
 var gesture=_gesture(s,dt,rate,p.manner,p.get("habit",0),p.get("intensity",1))*gain
 var blink=_blink(s,dt,age)
 var smile=SMILE[p.expression]+s.affect*REPLY[p.expression]*(.93+.07*sin(s.breath))
 var brow=BROW[p.expression]+.14*s.affect+.17*s.mouth-.085*blink
 if s.event==0 or s.event==1:brow+=.23*gesture
 var look=_gaze(m,s,dt,family)
 var tone=Acting.tone(m,s,Vector3(smile,brow,0.),dt,family)
 Portrait.animate(m,blink,look,clampf(tone.x,0.,1.),clampf(tone.z,.0,1.),clampf(tone.y,-1.,1.),s.expression)
 var stride=clampf(m.get("stride",0.),0.,1.)
 var motion=stride*lerpf(.48,1.,clampf(m.get("gait",0.),0.,1.))
 s.motion=lerpf(s.motion,motion,1.-exp(-9.*dt))
 Tailor.animate(m,s.time,s.motion)
 var shade=m.get("sun_watch",0.)
 if shade>0.:m.erase("sun_watch")
 if m.has("street_exchange"):
  SocialPose.conversation(_g,m,s)
  free_idle=false
 elif m.has("passing_ack") and not m.get("ride_active",false):
  SocialPose.passing(_g,m,s)
  free_idle=false
 elif shade>0. and free_idle and not engaged and not talking and stride<.04 and SocialPose.available(m):
  preload("res://sun_watch.gd").apply(_g,m,s,shade)
  free_idle=false
 if not free_idle or m.get("ride_active",false) or m.get("lap_mix",0.)>.01:
  s.idle=0.
  Hair.animate(m,s.time,s.motion)
  return
 s.idle=move_toward(s.idle,1.-smoothstep(.01,.67,stride),dt*(8. if stride>.01 else 3.2))
 if s.idle>.001:_standing(m,s,p,dt,rate,gain,gesture)
 Hair.animate(m,s.time,s.motion)
