extends RefCounted
const U=Vector3.UP
const F=Vector3.FORWARD
const Sounds=preload("res://soundscape.gd")
const DURATION=3.14
var rig=preload("res://dog_rig.gd").new()
var daily=preload("res://dog_routine.gd").new()
var state="stand"
var routine="stand"
var clock=0.
var petting=false
var feeding=false
var elapsed=0.
var start=Vector3.ZERO
var following=false
var watching=0.
var bark_left=0.
var cooldown=0.
var voice
var camera_dir=Vector3.ZERO
var rng=RandomNumberGenerator.new()

func make(g):
 rng.seed=21756
 g.canine=g.critter(.56,.192,g.dog_home)
 rig.make(g)
 g.yard_dog=rig.root
 g.dog_tail=rig.tail.front()
 for leg in rig.legs:g.dog_legs.append(leg.upper)
 voice=AudioStreamPlayer3D.new()
 voice.stream=bark_sound()
 voice.max_distance=27.
 voice.unit_size=4.
 voice.volume_db=-6.
 rig.head.add_child(voice)
 daily.setup(g)

# A brief, rough voiced attack with a falling fundamental, two resonances
# and an unvoiced release. Generated once, then spatialised at the muzzle.
func bark_sound():
 var out=PackedFloat32Array()
 var phase=0.
 var noise=0.
 var low=0.
 for i in int(.31*Sounds.RATE):
  var s=i/float(Sounds.RATE)
  var t=s/.31
  var h=rng.randf_range(-1.,1.)
  noise+=.44*(h-noise)
  low+=.18*(noise-low)
  var pitch=345.+122.*smoothstep(0.,.13,t)-264.*smoothstep(.12,.75,t)
  phase+=TAU*(pitch+65.*low+11.*sin(156.*s))/Sounds.RATE
  var throat=sin(phase)+.47*sin(phase*2.)+.23*sin(phase*3.)+.35*sin(phase*.495)
  var pulse=tanh(throat*2.7+noise*.8)
  var rasp=(noise-low)*(.64+1.57*t)
  var envelope=smoothstep(0.,.073,t)*(1.-smoothstep(.19,.97,t))
  out.append(envelope*(pulse+.45*sin(phase*2.1)+rasp))
 return Sounds.wav(out,false,.238)

func bark():
 if cooldown>0.:return
 voice.pitch_scale=rng.randf_range(.9,1.07)
 voice.play()
 bark_left=.33
 cooldown=rng.randf_range(11.,17.)

func available(g):
 var p=g.actor.position
 if g.mode!="foot" or g.tea or not g.board.is_empty() or petting:return false
 if p.distance_to(rig.root.position)>minf(1.44,.32+1.106*g.hero.profile.height/178.):return false
 var test=PhysicsRayQueryParameters3D.create(p+U*.77,rig.root.position+U*.48,1|2|4)
 return g.get_world_3d().direct_space_state.intersect_ray(test).is_empty()

func begin(g,feed):
 if feed:daily.fed(g)
 petting=true
 feeding=feed
 elapsed=0.
 start=g.actor.position
 camera_dir=Vector3.ZERO
 g.canine.velocity=Vector3.ZERO
 g.actor.velocity=Vector3.ZERO
 g.nervous=0.
 g.hand_anim=0.
 g.dog_target=rig.root.position
 g.dog_timer=6.
 routine="sit"
 following=false
 bark_left=0.
 voice.stop()

func finish():
 petting=false
 rig.meal.visible=false

var activities=[]
func choose(g):
 if routine in ["walk","run"]:
  if activities.is_empty():activities=["sniff","sit","bark","lie","sleep"]
  routine=activities.pop_at(rng.randi_range(0,activities.size()-1))
  if routine=="bark":bark()
  g.dog_target=rig.root.position
  g.dog_timer={"sniff":1.85,"sit":2.2,"bark":.69,"lie":2.5,"sleep":3.25}[routine]*rng.randf_range(.72,1.36)
 else:
  var here=rig.root.position
  var target=g.dry_walk(here,g.dog_home,8.5,38.)
  routine="run" if target.distance_to(here)>4. or rng.randf()<.34 else "walk"
  g.dog_target=target
  g.dog_timer=target.distance_to(here)/(.96 if routine=="walk" else 3.64)+1.2

func tick(g,dt,where,playing,invited,fed):
 var step=minf(dt,.067)
 clock+=dt
 cooldown=maxf(0.,cooldown-dt)
 bark_left=maxf(0.,bark_left-dt)
 var dog=rig.root
 var here=dog.position
 var delta=where-here
 delta.y=0.
 var distance=delta.length()
 if petting:
  elapsed+=dt
  if elapsed>=DURATION or not playing or not invited or start.distance_to(where)>.24 or distance>1.57 or not g.board.is_empty():
   finish()
 var danger=not playing and absf(g.player_vehicle_speed)>4. and distance<1.25+minf(absf(g.player_vehicle_speed),8.)*.42
 if danger:
  g.nervous=1.5
  g.dog_target=here-3.6*delta.normalized()
  g.dog_timer=2.8
 var night=g.mins>=1260. or g.mins<320.
 var accompany=fed and playing and distance<28. and g.river_depth(where.x,where.z)<.05
 var stop_distance=1.62
 if accompany:stop_distance=1.21 if following else 1.93
 var nearby=playing and absf(where.y-here.y)<.9 and distance<stop_distance
 var dest=here
 var pace=0.
 var face=false
 var holding=petting or (nearby and invited)
 if not nearby:watching=0.
 if not accompany:following=false
 var plan=daily.tick(g,self,dt,where,playing,fed,holding,nearby)
 if holding:
  state=("feed" if feeding else "pet") if petting else "sit"
  face=true
  g.nervous=0.
  watching=3.
  following=false
 elif g.nervous>0.:
  state="run"
  dest=g.dog_target
  pace=4.6
 elif rig.shake.busy():
  state="shake"
  following=false
 elif plan:
  state=plan.state
  dest=plan.dest
  pace=plan.pace
  if plan.get("look",false):
   delta=plan.focus-here
   distance=delta.length()
   face=true
  following=false
 elif night and (not nearby or watching==0. or watching>9.):
  state="sleep"
 elif nearby:
  if watching==0. and not night and rig.sleep<.1:bark()
  watching+=dt
  state="greet" if watching<1.2 else ("sit" if watching<9. else "lie")
  if watching>16.:state="sleep"
  face=watching<9.
  following=false
 elif accompany:
  following=true
  state="follow"
  dest=where-delta.normalized()*1.06
  pace=clampf((distance-1.08)*1.95,.0,4.32)
 else:
  g.dog_timer-=dt
  var gap=g.dog_target-here
  gap.y=0.
  if g.dog_timer<=0. or (routine in ["walk","run"] and gap.length()<.19):choose(g)
  state=routine
  if state in ["walk","run"]:
   dest=g.dog_target
   pace=3.64 if state=="run" else .96
 g.nervous=maxf(0.,g.nervous-dt)
 # Cut planar momentum on contact, even if a run, bell or traffic alert
 # was active. Still resolve vertical floor contact through the same body.
 if pace==0.:
  g.canine.velocity=Vector3.ZERO
 elif g.nervous<=0.:
  pace*=1.-smoothstep(.07,.74,maxf(rig.down,rig.sit))
 var velocity=g.steer_animal(g.canine,dest,pace,10.,step)
 dog.position=g.canine.position
 var movement=g.canine.get_position_delta()
 var speed=Vector2(movement.x,movement.z).length()/maxf(.001,g.get_physics_process_delta_time())
 var gaze=.16*sin(clock*1.25)
 if face or velocity.length()>.08:
  var dir=delta if face else velocity
  var yaw=atan2(-dir.x,-dir.z)
  # At close range turn one cheek towards the person to keep the muzzle
  # clear of their knees. The head can look back independently.
  var offset=1.37*(1.-smoothstep(.51,.95,distance)) if face else 0.
  dog.rotation.y=rotate_toward(dog.rotation.y,yaw+offset,step*(7. if face else 5.))
  gaze=angle_difference(dog.rotation.y,yaw)
 var call=sin(PI*bark_left/.33)
 rig.pose(g,step,clock,minf(speed,4.6),state,gaze,call,g.nervous>0.)

func weight():
 return smoothstep(.02,.83,elapsed)*(1.-smoothstep(2.34,DURATION,elapsed))

func touch():
 if feeding:return rig.head.to_global(Vector3(0,-.071,-.218))
 var stroke=.053*sin(elapsed*7.6)
 return rig.head.to_global(Vector3(0,.147-3.5*stroke*stroke,stroke-.016))

func animate(g,dt):
 if not petting:return
 var m=g.hero
 if g.mode!="foot" or not g.board.is_empty() or m.root.position.distance_to(start)>.24:
  finish()
  return
 var w=weight()
 var aim=touch()
 var delta=aim-m.root.global_position
 var scale0=m.root.scale.y
 var gap=Vector2(delta.x,delta.z).length()/scale0
 var yaw=atan2(-delta.x,-delta.z)+asin(clampf(.191/maxf(gap,.21),0.,.72))
 m.root.rotation.y=rotate_toward(m.root.rotation.y,yaw,7.*dt)
 var lean=clampf(.22+.95*(gap-.32),.23,1.25)
 var crouch=clampf(1.18-delta.y/scale0-.21*lean,.084,.48)
 var hip=Vector3(0,.761-crouch,.105-.16*gap)
 var resting=m.body.position+m.body.basis*U*.79
 m.body.rotation=Vector3(lerpf(m.body.rotation.x,-lean,w),m.body.rotation.y*(1.-w),0.)
 m.body.position=resting.lerp(hip,w)-m.body.basis*U*.79
 m.head.rotation.x=lerpf(m.head.rotation.x,.53*lean-.27,w)
 m.lap_mix=w*crouch*1.6
 # Rotate a real wrist at the end of the two forearm links so the palm
 # lies flat over the crown during a stroke, or faces up with an offering.
 var side=m.root.global_basis.orthonormalized().x
 var up=U if not feeding else -U
 var fingers=-m.root.global_basis.orthonormalized().z
 var wrist=aim-fingers*.052*scale0
 var arm=m.arms[1]
 var fore=m.fore[1]
 var reach=wrist-arm.global_position
 var extra=clampf(reach.length()/scale0-.506,0.,.20)
 m.body.position+=m.root.basis.orthonormalized().inverse()*reach.normalized()*extra*w
 for i in 2:
  var ankle=m.root.to_global(Vector3((2*i-1)*.111,.063,(1.-2.*i)*.105*w))
  ankle.y=g.surface_height(ankle.x,ankle.z)+.063*scale0
  g.plant(m,i,ankle,fingers)
 # Brace above the left knee with the free palm nearly flat. The wrist
 # stays outside the folded mundu, including during a deep crouch.
 var brace=m.knees[0].global_position+(U*.168-side*.135-fingers*.076)*scale0
 var support=m.arms[0]
 var left=m.fore[0]
 var bent=g.limb_joint(support.global_position,brace,-side*1.35-U*.46-fingers*.47,.284*scale0,.23*scale0)
 g.aim_down(support,bent-support.global_position,scale0,w)
 g.aim_down(left,brace-bent,scale0,w)
 var flat=Basis(-U,-fingers,-fingers.cross(U))
 m.hands[0].basis=m.hands[0].basis.slerp(left.global_basis.orthonormalized().inverse()*flat,w)
 var elbow=g.limb_joint(arm.global_position,wrist,side*.85-U+fingers*.12,.284*scale0,.23*scale0)
 g.aim_down(arm,elbow-arm.global_position,scale0,w)
 g.aim_down(fore,wrist-elbow,scale0,w)
 var palm=Basis(up,-fingers,fingers.cross(up))
 m.hands[1].basis=m.hands[1].basis.slerp(fore.global_basis.orthonormalized().inverse()*palm,w)
 g.finish_clothes(m)
 if feeding:
  rig.meal.visible=elapsed>.25 and elapsed<1.88
  rig.meal.global_position=m.hands[1].to_global(Vector3(0,-.052,0))+U*.022
  rig.meal.scale=Vector3.ONE*maxf(.001,1.-smoothstep(1.3,1.88,elapsed))

func camera(g):
 var w=weight()
 var focal=rig.root.position.lerp(start,.48)+U*.646
 var mask=1|2|4|32
 if camera_dir==Vector3.ZERO:
  var side=(rig.root.position-start).cross(U).normalized()
  if side.length_squared()<.001:side=Vector3.RIGHT
  if side.dot(g.cam.position-focal)<0.:side=-side
  var best=-1.
  for k in [side,-side]:
   var angle=(k+U*.44).normalized()
   var room=g.sight.reach(g,focal,angle,2.12,mask)
   if room>best:
    best=room
    camera_dir=angle
 var target=Transform3D(Basis.looking_at(-camera_dir,U),focal+camera_dir*2.12)
 g.cam.global_transform=g.cam.global_transform.interpolate_with(target,w)
 var line=g.cam.position-focal
 if line.length()>.1:
  var safe=g.sight.reach(g,focal,line.normalized(),line.length(),mask)
  if safe<line.length():g.cam.position=focal+line.normalized()*safe
 if w>.28:g.hero.root.visible=true
