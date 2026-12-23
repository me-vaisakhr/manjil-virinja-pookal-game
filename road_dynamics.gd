extends RefCounted
# Driver dynamics for the road fleet. SI units except litres, RPM and °C.
# +Z is forward, +X is to the driver's left. Axle geometry is measured from
# the meshes. Engine, tyre and load data are game tuning, not factory specs.
const G=9.81
# z front, z rear, rolling radius, track
const AXLES={
 "taxi":[1.304,-1.160,.338,1.374], "saloon":[1.315,-1.025,.311,1.194],
 "auto":[1.043,-.812,.233,.992], "pinkauto":[1.043,-.812,.233,.992],
 "matador":[1.289,-1.289,.342,1.492],
 "bus":[2.133,-3.130,.481,2.008], "privatebus":[2.133,-3.420,.481,1.974],
 "lorry":[2.464,-1.530,.447,1.748], "goods":[2.464,-1.530,.447,1.748],
 "classic":[2.464,-1.530,.447,1.748]}
# ready mass, payload, static front load fraction, CG height, drag area,
# maximum steer, steering rate, service brake deceleration and spring frequency
const CHASSIS={
 "taxi":[1280.,74.,.533,.599,.965,.574,1.35,7.42,1.31],
 "saloon":[951.,69.,.552,.538,.844,.596,1.57,7.68,1.51],
 "auto":[317.,0.,.315,.558,.987,.719,2.32,6.22,1.91],
 "pinkauto":[369.,20.,.309,.585,1.082,.696,2.17,6.03,1.71],
 "matador":[1754.,285.,.601,.806,1.824,.589,1.16,6.67,1.44],
 "bus":[6890.,1110.,.419,1.024,4.956,.654,.758,5.91,1.14],
 "privatebus":[6530.,835.,.416,1.111,4.985,.651,.796,5.72,1.23],
 "lorry":[4540.,2140.,.355,1.067,4.018,.594,.849,6.02,1.41],
 "goods":[4410.,3220.,.321,1.276,4.563,.591,.807,5.47,1.11],
 "classic":[4505.,1710.,.373,1.051,4.112,.603,.889,5.88,1.32]}
# peak torque Nm, RPM at peak, idle, redline, capacity, final drive,
# reverse ratio, forward gears (slot zero is neutral), shift time
const ENGINES={
 "taxi":[110.,2540.,803.,5060.,42.,4.56,3.92,[0.,3.78,2.31,1.48,1.],.336],
 "saloon":[76.,3070.,867.,5620.,35.,4.44,4.02,[0.,4.03,2.22,1.40,1.],.275],
 "auto":[11.7,3630.,1270.,5950.,8.,5.43,5.21,[0.,5.05,2.82,1.82,1.38],.214],
 "pinkauto":[13.3,3370.,1180.,5490.,9.,5.18,5.44,[0.,5.32,2.99,1.86,1.4],.231],
 "matador":[111.,2190.,769.,3920.,54.,5.13,5.17,[0.,5.14,2.82,1.54,1.],.341],
 "bus":[374.,1590.,632.,2860.,145.,6.61,6.55,[0.,6.48,3.71,2.25,1.46,1.],.452],
 "privatebus":[348.,1730.,659.,3020.,133.,6.44,6.61,[0.,6.57,3.72,2.14,1.41,1.],.414],
 "lorry":[333.,1580.,672.,2790.,122.,6.76,6.45,[0.,6.12,3.87,2.39,1.51,1.],.451],
 "goods":[329.,1570.,653.,2790.,118.,7.12,6.45,[0.,6.12,3.87,2.39,1.51,1.],.478],
 "classic":[306.,1620.,685.,2650.,113.,6.86,6.62,[0.,6.21,3.79,2.33,1.48,1.],.502]}

var key=""
var airborne=false
var speed=0.
var lateral=0.
var steer=0.
var condition_loss=0.
var yaw_rate=0.
var roll=0.
var pitch=0.
var accel=0.
var side_accel=0.
var running=false
var gear=1
var rpm=0.
var automatic=true
var throttle=0.
var clutch=0.
var shift=0.
var fuel=0.
var charge=1.
var temp=32.
var coolant=1.
var fan=false
var lamps=false
var braking=false
var status="Off"
var wheelbase=0.
var radius=0.
var track=0.
var front_z=0.
var rear_z=0.
var mass=0.
var capacity=0.
var limit=0.
var max_gear=0
var air_cooled=false
var reverse=0.
var idle=0.
var payload=0.
var crank=0.
var _body
var _engine
var _heavy=false
var _diesel=false
var _cg_z=0.
var _inertia=0.
var _brake=0.
var walker_brake=false
var _roll_rate=0.
var _pitch_rate=0.
var _lag=0.

func set_payload(kg):
 payload=kg
 mass=_body[0]+payload
 _inertia=mass*(wheelbase*wheelbase*.239+track*track*.078)

func setup(model):
 airborne=false
 condition_loss=0.
 key=model
 _body=CHASSIS[key]
 _engine=ENGINES[key]
 var axle=AXLES[key]
 front_z=axle[0]
 rear_z=axle[1]
 wheelbase=front_z-rear_z
 radius=axle[2]
 track=axle[3]
 _cg_z=rear_z+wheelbase*_body[2]
 set_payload(_body[1])
 _heavy=mass>4000.
 _diesel=_heavy or key=="matador"
 air_cooled=key=="auto" or key=="pinkauto"
 limit=_engine[3]
 idle=_engine[2]
 reverse=_engine[6]
 max_gear=_engine[7].size()-1
 capacity=_engine[4]
 service()
 fuel=capacity*.74
 charge=.88
 gear=1
 automatic=true
 lamps=false
 running=true
 status="Running"
 rpm=idle
 crank=0.
 steer=0.
 roll=0.
 pitch=0.
 _roll_rate=0.
 _pitch_rate=0.
 impact()

# Contact resolution leaves the motor idling. Disengage the clutch before
# another throttle request so the driver can reverse away immediately.
func impact():
 walker_brake=false
 speed=0.
 lateral=0.
 yaw_rate=0.
 accel=0.
 side_accel=0.
 clutch=0.
 throttle=0.
 _brake=0.
 braking=false
 shift=0.
 _lag=0.
 if automatic:gear=1

# Apply a single impulse to the existing suspension. The wheel sweep
# remains stopped and immediately reversible. Scale by spring frequency
# and axle reach so a bus cannot dip as far as a car in angular terms.
func jolt(point:Vector3,normal:Vector3,closing:float):
 if closing<=2.35:return
 var kick=TAU*_body[8]*smoothstep(2.35,16.,closing)
 var corner=clampf(point.x*2./track,-1.,1.)
 var pitch_kick=.135/maxf(1.1,maxf(absf(front_z),absf(rear_z)))
 var roll_kick=.064/maxf(.5,track*.5)
 # A front strike dives the nose (+pitch), with extra compression at
 # the struck wheel. A rear strike dips the tail instead.
 _pitch_rate-=normal.z*pitch_kick*kick
 _roll_rate+=(normal.x-.5*absf(normal.z)*corner)*roll_kick*kick

func service():
 condition_loss=0.
 fuel=capacity
 charge=1.
 coolant=1.
 temp=32.
 fan=false
 if not running:status="Serviced"

func _off(why):
 status=why
 crank=0.
 running=false
 clutch=0.
 throttle=0.
 
func ignition():
 if condition_loss>=1.:
  _off("Needs repair")
  return
 if running or crank>0.:
  _off("Off")
 elif fuel<=0.:status="Empty tank"
 elif charge<.12:status="Battery low"
 elif temp>=110.:status="Cooling down"
 else:
  status="Cranking"
  crank=.654 if _diesel else .385
  charge-=.025 if _diesel else .014

func _ratio(n):
 return (reverse if n<0 else _engine[7][n])*_engine[5]

func _wheel_rpm():
 return absf(speed)*60./(TAU*radius)

func change(n):
 if n is not int or n < -1 or n>max_gear or shift>0. or gear==n:return false
 if (n<0 and speed>.24) or (n>0 and speed<-.24):return false
 if n!=0 and _wheel_rpm()*_ratio(n)>limit*.986:return false
 gear=n
 shift=_engine[8]
 clutch=0.
 _lag=shift+.35
 return true

func _auto_shift(axis,grade):
 if absf(speed)<.17:
  if axis<-.075:change(-1)
  elif axis>.075:change(1)
  elif gear>1:change(1)
 elif gear<=0:
  if speed>.24:
   var n=1
   while n<max_gear and _wheel_rpm()*_ratio(n)>.86*limit:n+=1
   change(n)
  elif speed<-.24:change(-1)
 elif _lag<=0.:
  var driven=_wheel_rpm()*_ratio(gear)
  var incline=smoothstep(.038,.21,grade)*throttle
  var up=lerpf(lerpf(.643,.85,throttle),.948,incline)*limit
  var down=lerpf(lerpf(.29,.376,throttle),.63,incline)*limit
  if gear<max_gear and driven>up:change(gear+1)
  elif gear>1 and driven<down and _wheel_rpm()*_ratio(gear-1)<up*.925:change(gear-1)

# Low and high sides of the engine's torque curve meet at peak torque.
func _torque():
 var below=maxf(0.,_engine[1]-rpm)/_engine[1]
 var above=maxf(0.,rpm-_engine[1])/(limit-_engine[1])
 var available=1.-(.74 if _diesel else 1.14)*below*below-.325*above*above
 var derate=1.-.78*smoothstep(102.,118.,temp)
 return _engine[0]*maxf(0.,available)*(1.-smoothstep(.935,1.,rpm/limit))*derate

func _systems(h,wet,torque):
 # Cranking draw and fan/lamps versus alternator output. Time is compressed
 # for service gameplay. Water jackets and fan hysteresis on liquid engines.
 var load=.00003+(.0027 if lamps else 0.)+(.0038 if fan else 0.)
 var supply=(.004+.009*smoothstep(idle,idle*1.65,rpm)) if running else 0.
 charge=clampf(charge+h*(supply-load),0.,1.)
 if running:
  var kw=torque*rpm*TAU/60000.
  var litres_hr=(1.62 if _heavy else (.247 if air_cooled else .68))+kw*(.303 if _diesel else .394)
  fuel=maxf(0.,fuel-h*litres_hr*5./3600.)
 if not air_cooled and temp>92. and charge>.025:fan=true
 if temp<84. or charge<.015 or air_cooled:fan=false
 var heat=(.87+1.65*throttle+.235*rpm/idle) if running else 0.
 var airflow=minf(25.,absf(speed))
 var cooling=.005
 if air_cooled:
  cooling+=.022+.013*rpm/limit+.00185*airflow
 else:
  cooling+=coolant*smoothstep(73.,89.,temp)*(.005+.00338*airflow+(.053 if fan else 0.))
 temp=clampf(temp+h*(heat-(temp-29.)*(cooling+.004*wet)),29.,125.)
 if not air_cooled and temp>108.:coolant=maxf(0.,coolant-h*.002)
 if running:
  if fuel<=0.:_off("Empty tank")
  elif charge<=0.:_off("Battery flat")
  elif temp>=118.:_off("Overheated")
 
func _drivetrain(h,axis,brake,wet,grade):
 shift=maxf(0.,shift-h)
 _lag=maxf(0.,_lag-h)
 if crank>0.:
  crank=maxf(0.,crank-h)
  rpm=219.
  if crank<=0.:
   running=true
   rpm=idle
   status="Running"
 if automatic and shift<=0. and running:_auto_shift(axis,grade)
 braking=brake or ((axis*speed<-.065) if automatic else (axis<-.075))
 _brake=move_toward(_brake,1. if braking else 0.,h*(4.85 if _heavy else 8.25) if braking else h*13.5)
 var request=absf(axis) if automatic else maxf(0.,axis)
 if not running or braking or (automatic and gear*axis<0.):request=0.
 throttle=move_toward(throttle,request,h*(3.65 if _heavy else 5.26))
 var ratio=_ratio(gear)
 var driven=_wheel_rpm()*ratio
 var curve=0.
 if running:
  var linked=gear!=0 and shift<=0. and speed*gear>=-.16
  var engage=linked and not braking and (driven>idle*.91 or throttle>.06)
  clutch=move_toward(clutch,1. if engage else 0.,h*(5.3 if engage else 13.))
  var free=lerpf(idle,limit*.967,throttle)
  # Feed more revs into the clutch for a steep bridge launch.
  var boost=smoothstep(.04,.26,grade*signf(gear)) if absi(gear)==1 else 0.
  var launch=lerpf(idle*1.723,_engine[1],boost)
  var coupled=maxf(driven,lerpf(idle,launch,throttle))
  var revs=coupled if linked else (free if gear==0 else idle)
  rpm=lerpf(rpm,minf(revs,limit*1.045),1.-exp(-h*11.8))
  if not automatic and gear>2 and driven<idle*.55 and clutch>.93 and throttle>.5:_off("Stalled")
  curve=_torque()*throttle*(1.-condition_loss)
 elif crank<=0.:rpm=move_toward(rpm,0.,h*5200.)
 _systems(h,wet,curve)
 if not running or shift>0. or gear==0 or braking:return 0.
 var drag=_engine[0]*(.092 if _diesel else .081)*(1.-throttle)*smoothstep(idle,limit,driven)
 var effort=(signf(gear)*curve-signf(speed)*drag)*ratio*.866*clutch/radius
 if gear<0:effort*=1.-smoothstep(3.15,4.25,absf(speed))
 return effort

# Dynamic single-track model. The front contact patch is rotated by steer.
# Compute slip from actual patch velocities, including yaw. A friction circle
# at each axle limits combined cornering, drive and braking demand.
func _step(h,axis,turn,brake,wet,grade,grip):
 var drive=_drivetrain(h,axis,brake,wet,grade)
 if airborne:
  # Engine still runs, but steering, drive and braking need contact.
  speed-=h*.61*_body[4]*speed*absf(speed)/mass
  accel*=exp(-h*8.)
  return
 var normal=G/sqrt(1.+grade*grade)
 var gravity=normal*grade
 # Slow tyres clear standing water more easily than fast ones.
 var wet_mu=lerpf(.762,.456,smoothstep(1.8,6.,absf(speed)))
 var mu=lerpf(.814,wet_mu,wet)*grip*(1.-.14*condition_loss)
 # Speed-sensitive steering and lower cornering limits for high-centred or
 # three-wheel vehicles. This is driver assistance, not a hard yaw-rate clamp.
 # Yield progressively on loose verges, retaining steering recovery at high slip.
 var loose=(1.-smoothstep(.65,.98,grip))*smoothstep(4.,10.,absf(speed))
 if air_cooled or mass>3000.:loose=0.
 var cap=minf(mu*(.9+.12*loose),track*.416/_body[3])
 if air_cooled:cap*=.64
 var angle=minf(_body[5],atan(cap*normal*wheelbase/maxf(.01,speed*speed)))
 steer=move_toward(steer,angle*turn,h*_body[6]*(1.23 if absf(turn)<.05 else 1.))
 var c=cos(steer)
 var s=sin(steer)
 var a=front_z-_cg_z
 var b=_cg_z-rear_z
 var centre=lateral+_cg_z*yaw_rate
 var front_speed=centre+a*yaw_rate
 var front_slip=atan2(front_speed*c-speed*s,maxf(1.32,absf(speed*c+front_speed*s)))
 var rear_slip=atan2(centre-b*yaw_rate,maxf(1.32,absf(speed)))
 var load=clampf(_body[2]-(accel+gravity)*_body[3]/(normal*wheelbase),.115,.824)
 var front_limit=normal*mass*load*mu
 var rear_limit=normal*mass*(1.-load)*mu
 var bias=clampf(_body[2]+.134,.295,.75)
 var braking_force=mass*_body[7]*_brake
 var front_drive=key=="matador"
 # Assist the keyboard driver by easing throttle and braking as the wheels
 # approach large slip angles. Keep more lateral authority at the rear.
 var corner=smoothstep(.015,.153,maxf(absf(front_slip),absf(rear_slip)))
 var front_cap=(.972-.285*corner)*front_limit
 var rear_cap=(.972-.431*corner)*rear_limit
 var front_x=clampf((drive if front_drive else 0.)-signf(speed)*braking_force*bias,-front_cap,front_cap)
 var rear_x=clampf((0. if front_drive else drive)-signf(speed)*braking_force*(1.-bias),-rear_cap,rear_cap)
 var front_y=-sqrt(maxf(0.,front_limit*front_limit-front_x*front_x))*tanh(front_slip/.122)
 var rear_y=-sqrt(maxf(0.,rear_limit*rear_limit-rear_x*rear_x))*tanh(rear_slip/(.096+.043*loose))
 var f_side=front_y*c+front_x*s
 var side=(f_side+rear_y)/mass
 var thrust=(rear_x+front_x*c-front_y*s)/mass
 var drag=.61*_body[4]*speed*absf(speed)/mass
 var rolling=(.015+.082*maxf(0.,1.-grip))*normal
 var v=speed+h*(thrust-drag-gravity+yaw_rate*centre)
 v=move_toward(v,0.,h*rolling)
 # Do not accelerate back through zero under braking. The static brake
 # can hold a slope only if the tyres can support the load.
 if _brake>.001 and (v*speed<=0. or absf(v)<.045):
  var holding=1. if brake and is_zero_approx(speed) else _brake
  if absf(gravity)<=minf(normal*mu,_body[7]*holding)+rolling:v=0.
 # Assisted clutch holds the brakes on hill starts until drive force
 # exceeds the slope load. Coasting in neutral can still roll downhill.
 var direction=axis if automatic else signf(gear)*maxf(0.,axis)
 if running and direction*grade>.015 and absf(speed)<.18 and direction*v<0. and absf(grade)<mu:
  v=0.
 # Service brake hold at bus stops. Release immediately on pedal input.
 if key in ["bus","privatebus"] and absf(axis)<.01 and absf(speed)<.22 and absf(grade)<mu:
  v=0.
 var angular=(a*f_side-b*rear_y)/_inertia
 var damping=.085+2.32*smoothstep(.071,.244,absf(rear_slip))
 var spin=(yaw_rate+angular*h)/(1.+damping*h)
 var slip=centre+h*(side-yaw_rate*speed)
 # Below walking pace an algebraic rolling solution avoids an unstable
 # slip angle at rest and preserves correct steering when backing up.
 var blend=smoothstep(.65,2.65,absf(v))
 var kinematic=v*tan(steer)/wheelbase
 yaw_rate=lerpf(kinematic,spin,blend)
 lateral=lerpf(kinematic*b,slip,blend)-_cg_z*yaw_rate
 var follow=1.-exp(-h*10.)
 accel=lerpf(accel,(v-speed)/h,follow)
 side_accel=lerpf(side_accel,lerpf(v*kinematic,side,blend),follow)
 speed=v
 # Paired damped second-order body modes. Positive pitch is nose down.
 var freq=TAU*_body[8]
 var compliance=_body[3]/(freq*freq)
 var pitch_target=clampf(-accel*compliance*1.28,-.081,.081)
 var roll_target=clampf(side_accel*compliance*1.39,-.117,.117)
 _pitch_rate+=h*((pitch_target-pitch)*freq*freq-1.51*freq*_pitch_rate)
 _roll_rate+=h*((roll_target-roll)*freq*freq-1.33*freq*_roll_rate)
 pitch+=h*_pitch_rate
 roll+=h*_roll_rate

func update(dt,axis,turn,brake,wet,grade,grip):
 # wheel_contact supplies road pitch as an angle in radians.
 var slope=tan(clampf(grade,-.704,.704))
 var moisture=clampf(float(wet),0.,1.)
 var elapsed=clampf(dt,0.,.25)
 if elapsed<=0.:return
 if walker_brake:
  axis=0.
  brake=true
  if absf(speed)<.045:walker_brake=false
 var steps=maxi(1,ceili(elapsed*120.-.000001))
 for step in steps:
  _step(elapsed/steps,clampf(axis,-1.,1.),clampf(turn,-1.,1.),brake,moisture,slope,clampf(grip,.15,1.1))

func snapshot():
 return [fuel,charge,temp,coolant,automatic,lamps]

func restore(data):
 if not data is Array or data.size()!=6:return
 for i in 4:
  if not (data[i] is float or data[i] is int) or not is_finite(data[i]):return
 if not data[4] is bool or not data[5] is bool:return
 fuel=clampf(data[0],0.,capacity)
 charge=clampf(data[1],0.,1.)
 temp=clampf(data[2],29.,125.)
 coolant=clampf(data[3],0.,1.)
 automatic=data[4]
 lamps=data[5]
 if fuel<=0.:_off("Empty tank")
 elif charge<.12:_off("Battery low")
 elif temp>=110.:_off("Cooling down")
 if not running:rpm=0.

