extends RefCounted

# Hall fixtures follow the same streaming radius as family interiors.
# Their circuits are keyed by plot, so a reused model never carries a
# neighbour's breaker or regulator setting to the next village.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WALL=Vector3(-1.12,1.64,1.337)
const HUB=Vector3(0,2.57,-1.55)
const BRASS=Color("bd8d56")
const TEAK=Color("633f2a")
const CREAM=Color("e1d4ad")
const DARK=Color("34322e")
const SPEED=[0.,5.8,10.7,16.4]
var rigs={}
var spare=[]
var last_scan=Vector3.INF
var motion={}
const CONTACT=.33
const RELEASE=.53
const FINISH=.86

func _id(h):
 return "home" if h.player else h.get("key",str(h.index))

func powered(g,h):
 return not g.flags.get("mains_"+_id(h),false)

func night_fill(g):
 # The player carries an invisible navigation light at night. Fade it out
 # over the approach so it cannot light an unpowered hall or veranda.
 var amount=1.
 for h in g.households.near:
  if h.frame.origin.distance_squared_to(g.actor.position)>100. or powered(g,h):continue
  var q=h.frame.basis.transposed()*(g.actor.position-h.frame.origin)
  var edge=maxf(absf(q.x)-4.65,absf(q.z)-4.65)
  amount=minf(amount,smoothstep(0.,2.,edge))
 return amount

func keep_settings(flags,saved):
 for key in flags:
  if key=="dark_HOME" or key.begins_with("mains_") or key.begins_with("regulator_") or key.begins_with("fan_off_"):
   saved[key]=flags[key]

func _level(g,id):
 return clampi(int(g.flags.get("regulator_"+id,2)),1,3)

func _build(g):
 var root=Node3D.new()
 root.name="House electrics"
 g.add_child(root)
 var c=Craft.new()
 # Regulator on a separate teak block across the hall from the lights.
 c.box(WALL,Vector3(.253,.198,.073),TEAK)
 c.rod(WALL+U*.093,WALL+U*1.218,.012,DARK,-1,6)
 c.rod(WALL+U*1.218,HUB+U*.288,.009,DARK,-1,6)
 var switch=WALL-X*.061-Z*.064
 var knob=WALL+X*.055-Z*.067
 c.rod(switch+Z*.034,switch,.044,CREAM,.041,12)
 c.rod(knob+Z*.035,knob,.058,CREAM,.051,12)
 c.rod(knob,knob-Z*.026,.039,DARK,.036,12)
 for i in 3:
  var notch=knob+Basis(Z,(i-1)*1.17).y*.045
  c.rod(notch,notch-Z*.004,.004,TEAK,-1,4)
 c.rod(HUB+U*.03,HUB+U*.32,.015,DARK,-1,8)
 c.rod(HUB+U*.199,HUB+U*.31,.034,CREAM,.094,10)
 c.rod(HUB+U*.054,HUB+U*.155,.093,CREAM,.027,12)
 c.rod(HUB+U*.094,HUB+U*.101,.069,BRASS,.066,12)
 c.flush(root).visibility_range_end=18.
 c.rod(Vector3.ZERO,-Z*.051,.012,DARK,.016,8)
 var lever=c.flush(root,switch)
 c.box(-Z*.03+U*.022,Vector3(.008,.03,.006),CREAM)
 var dial=c.flush(root,knob)
 # A shallow motor shell, brass rim and three pressed metal blades,
 # pitched slightly around their long axes.
 c.rod(-U*.065,U*.049,.115,CREAM,.135,16)
 c.rod(-U*.011,U*.009,.133,BRASS,.133,16)
 c.rod(-U*.081,-U*.063,.042,BRASS,.093,12)
 for j in 3:
  var rot=Basis(U,TAU*j/3.)
  c.box(rot.x*.163,Vector3(.146,.018,.051),BRASS,rot)
  var blade=rot*Basis(X,.155)
  c.box(blade.x*.391,Vector3(.429,.009,.125),CREAM,blade)
  c.box(blade.x*.617,Vector3(.026,.009,.109),CREAM,blade)
  for d in [-1.,1.]:
   var p=blade*Vector3(.217,0,d*.026)
   c.rod(p-U*.012,p,.006,BRASS,-1,6)
 var rotor=c.flush(root,HUB)
 rotor.name="Hall ceiling fan"
 rotor.visibility_range_end=20.
 # Bakelite paddle pivots on the weatherproof box under the meter.
 c.rod(Vector3.ZERO,Z*.094,.019,DARK,.016,8)
 c.rod(Z*.098-X*.056,Z*.098+X*.056,.026,DARK,-1,10)
 c.box(Z*.124,Vector3(.04,.008,.005),CREAM)
 var handle=c.flush(root)
 for part in [handle,lever,dial]:part.visibility_range_end=12.
 return {"root":root,"handle":handle,"lever":lever,"dial":dial,"rotor":rotor,"speed":0.}

func _sync(g,h,a):
 var off=not powered(g,h)
 var level=_level(g,a.id)
 var stopped=g.flags.get("fan_off_"+a.id,false)
 if not h.player and off and h.lamp:h.lamp.hide()
 # Leave stationary switch geometry alone until a control changes.
 var setting=level+(4 if stopped else 0)+(8 if off else 0)
 if a.get("setting",-1)==setting:return
 a.setting=setting
 a.handle.rotation.x=.92 if off else -.92
 a.lever.rotation.x=-.71 if stopped else .71
 a.dial.rotation.z=(level-2)*1.17
 a.target=0. if off or stopped else SPEED[level]

func tick(g,near,dt):
 if last_scan!=g.households.scan:
  last_scan=g.households.scan
  for i in rigs.keys():
   var a=rigs[i]
   if a.root.position.distance_squared_to(last_scan)<22.*22.:continue
   a.root.hide()
   spare.append(a)
   rigs.erase(i)
 for h in near:
  var a=rigs.get(h.index)
  if not a:
   a=spare.pop_back() if spare else _build(g)
   a.root.transform=h.frame
   a.root.show()
   a.id=_id(h)
   a.handle.visible=g.service_lines.meters.has(h.index)
   if a.handle.visible:a.handle.position=h.frame.affine_inverse()*g.service_lines.meters[h.index]
   rigs[h.index]=a
   _sync(g,h,a)
   a.speed=a.target
   a.rotor.rotation.y=fposmod(h.index*.708,TAU)
  else:_sync(g,h,a)
  var before=a.speed
  a.speed=move_toward(a.speed,a.target,(6.8 if before<a.target else 3.9)*dt)
  if before+a.speed>0.:a.rotor.rotation.y=fposmod(a.rotor.rotation.y+dt*(before+a.speed)*.5,TAU)

func nearby(g):
 if g.mode!="foot" or not g.board.is_empty() or g.groves.busy() or g.groves.holding or g.cafe.locked() or g.chaya.active:return []
 var p=g.actor.position
 for h in g.households.near:
  if h.frame.origin.distance_squared_to(p)>52.:continue
  var q=h.frame.affine_inverse()*p
  if q.z>1.9:
   var pivot=g.service_lines.meters.get(h.index)
   if pivot==null:continue
   var delta=h.frame.basis.transposed()*(p-pivot)
   if delta.z>-.36 and absf(delta.y)<1.9 and Vector2(delta.x,delta.z).length()<1.31:return [h,"main"]
  elif q.x> -1.48 and q.z<1.27 and absf(q.y-.35)<.66 and Vector2(q.x-WALL.x,q.z-WALL.z).length()<.84:
   return [h,"fan"]
 return []

func prompt(g):
 var pick=nearby(g)
 if pick.is_empty():return false
 var h=pick[0]
 var id=_id(h)
 g.active="Switchboard"
 if pick[1]=="main":g.prompt="Main switch   ·   Turn power "+("off" if powered(g,h) else "on")
 elif not powered(g,h):g.prompt="Fan   ·   Main switch off"
 else:g.prompt="Turn fan "+("on" if g.flags.get("fan_off_"+id,false) else "off")+"   ·   X   Speed %d / 3"%_level(g,id)
 return true

func use(g,adjust):
 if motion:return true
 var pick=nearby(g)
 if pick.is_empty():return false
 var h=pick[0]
 var id=_id(h)
 var main=pick[1]=="main"
 if main and adjust:return true
 if not main and not powered(g,h):
  g.message("Turn on the main switch beneath the porch meter.")
  return true
 if not rigs.has(h.index):return true
 var a=rigs[h.index]
 var part=a.handle if main else (a.dial if adjust else a.lever)
 var normal=h.frame.basis.z*(1. if main else -1.)
 var first=part.rotation.z if adjust else part.rotation.x
 var last=(_level(g,id)%3-1)*1.17 if adjust else -first
 # Leave a carried tea flask in the right hand. Face the control with
 # the working shoulder slightly forward, even at a rotated house.
 var hand=0 if g.tea else 1
 motion={"house":h,"part":part,"main":main,"adjust":adjust,"hand":hand,
  "normal":normal,"pivot":part.global_position,"first":first,"last":last,
  "time":0.,"approach":0.,"latched":false}
 g.hand_anim=FINISH
 g.call_gesture=0.
 return true

func _latch(g,h,main,adjust):
 var id=_id(h)
 if adjust:
  g.flags["regulator_"+id]=_level(g,id)%3+1
  g.flags.erase("fan_off_"+id)
  g.message("Ceiling fan   ·   Speed %d / 3"%_level(g,id),1.4)
 else:
  var key=("mains_" if main else "fan_off_")+id
  if g.flags.get(key,false):g.flags.erase(key)
  else:g.flags[key]=true
  g.message(("Main supply" if main else "Ceiling fan")+(" off" if g.flags.has(key) else " on"),1.4)
 if main:
  g.switches.sync(g)
  g.atmosphere.update_fill(g)
  if not h.player and h.lamp:
   h.lamp.visible=powered(g,h) and (h.light==1 or (h.light<0 and (g.mins<391. or g.mins>1082.)))
 if rigs.has(h.index):_sync(g,h,rigs[h.index])
 g.sound(470. if main else 1310.,.061,.29,.24)
 g.save_game()

func cancel(g):
 if not motion:return
 var h=motion.house
 # A released or interrupted handle rests at the last committed detent.
 if rigs.has(h.index):
  var a=rigs[h.index]
  a.erase("setting")
  _sync(g,h,a)
 motion={}
 g.hand_anim=0.

# Approach through the usual collision and walking code. Only adjust the
# stance if the player is too close, out of arm's reach or beside the post.
func approach(g,dt,input):
 var m=motion
 if not input.is_zero_approx() or g.mode!="foot" or not g.board.is_empty() or not rigs.has(m.house.index) or g.swimming.air>0.:
  cancel(g)
  return input
 var delta=g.actor.position-m.pivot
 delta.y=0.
 if m.approach>1.7 or delta.length()>1.55 or (m.time>0. and delta.distance_to(m.stance)>.08):
  cancel(g)
  return input
 if m.time>0.:return Vector3.ZERO
 m.approach+=dt
 var size0=g.hero.profile.height/178.
 var extra=.04 if m.main else 0.
 var distance=clampf(delta.length(),.36*size0+extra,.54*size0+extra)
 var side=U.cross(m.normal)
 var offset=clampf(delta.dot(side),-.22,.22)
 var step=side*offset+m.normal*sqrt(distance*distance-offset*offset)-delta
 var target=delta+step
 var yaw=atan2(target.x,target.z)+(2*m.hand-1)*.31
 var root=g.hero.root
 root.rotation.y=rotate_toward(root.rotation.y,yaw,dt*9.)
 if step.length()>.028:return (step*7.).limit_length()
 if absf(angle_difference(root.rotation.y,yaw))<.015 and g.speed<.12:
  m.stance=delta
  m.time=.001
 return Vector3.ZERO

func animate(g,dt):
 var m=motion
 if m.time<=0.:return
 m.time+=dt
 if m.time>=FINISH:
  cancel(g)
  return
 var turn=smoothstep(CONTACT,RELEASE,m.time)
 if turn>=.5 and not m.latched:
  m.latched=true
  _latch(g,m.house,m.main,m.adjust)
 var angle=lerpf(m.first,m.last,turn)
 if m.adjust:m.part.rotation.z=angle
 else:m.part.rotation.x=angle
 # The grip follows the rotating crossbar, not the hinge in the box.
 var tip=m.part.to_global(Z*(.098 if m.main else (-.03 if m.adjust else -.051)))
 var weight=smoothstep(0.,CONTACT,m.time)*(1.-smoothstep(RELEASE,FINISH,m.time))
 _reach(g,m,tip,weight,turn)

func _reach(g,m,tip,weight,turn):
 var hero=g.hero
 var i=m.hand
 var side=2.*i-1.
 var frame=hero.root.global_basis.orthonormalized()
 var size0=hero.root.global_basis.get_scale().x
 var arm=hero.arms[i]
 var fore=hero.fore[i]
 var hand=hero.hands[i]
 # Push from above to turn off and lift from underneath to turn on.
 # The regulator turns at the wrist instead of moving vertically.
 var push=signf(m.last-m.first)*(1. if m.main else -1.)
 var across=U.cross(m.normal)
 var palm=Basis(U*push*side,m.normal,across*push*side)
 var contact=tip+m.normal*.026+U*push*(.035 if m.main else .016)
 if m.adjust:
  palm=Basis(m.normal,(turn-.5)*signf(m.first-m.last)*1.12)*Basis(across*side,m.normal,-U*side)
  contact=tip+m.normal*.042
 var wrist=hand.global_position.lerp(contact+m.normal*.052*size0,weight)
 wrist+=(across*side*.085-m.normal*.035)*sin(PI*weight)
 var reach=wrist-arm.global_position
 arm.global_position+=reach.normalized()*clampf(reach.length()-.505*size0,0.,.06*size0)*weight
 var pole=frame*Vector3(.86*side,-1.,.39)
 var elbow=g.limb_joint(arm.global_position,wrist,pole,.284*size0,.23*size0)
 var blend=smoothstep(0.,.38,weight)
 var resting=hand.global_basis.orthonormalized()
 g.aim_down(arm,elbow-arm.global_position,size0,blend)
 g.aim_down(fore,wrist-elbow,size0,blend)
 hand.basis=fore.global_basis.orthonormalized().inverse()*resting.slerp(palm,weight)
