extends RefCounted
# A small petrol four with a dry clutch. Positive gear numbers are forward.
const RATIOS=[0.,3.88,2.38,1.52,1.]
# The wheel geometry, RPM readout, shift decisions and axle torque must
# all use the same rolling radius and final drive.
const RADIUS=.356
const FINAL_DRIVE=4.54
const RPM_PER_MPS=60.*FINAL_DRIVE/(TAU*RADIUS)
var gear=1
var four_wheel_drive=false
var low_range=false
var automatic=true
var rpm=0.
var temp=32.
var fuel=9.
var charge=.76
var antifreeze=1.
var fan=false
var crank_time=0.
var running=false
var shift=0.
var clutch=0.
var throttle=0.
var brake_request=false
var status="Off"
var lamps=false
func stop(reason="Off"):
 running=false
 crank_time=0.
 throttle=0.
 clutch=0.
 status=reason

func start():
 if running or crank_time>0.:return
 if fuel<=0.:status="Empty tank";return
 if charge<.13:status="Battery low";return
 if temp>109.:status="Cooling down";return
 charge-=.016
 crank_time=.53
 status="Cranking"

func service():
 charge=1.
 antifreeze=1.
 fuel=12.
 status="Serviced"

func change(next,velocity):
 if shift>0 or next==gear or next< -1 or next>4:return false
 if (next<0 and velocity>.45) or (next>0 and velocity<-.45):return false
 if next!=0 and absf(velocity)*RPM_PER_MPS*ratio(next)>4310.:return false
 gear=next
 shift=.29
 clutch=0.
 return true

func ratio(k):
 var ratio0=3.79 if k==-1 else RATIOS[k]
 return ratio0*(1.82 if low_range else 1.)

func update(dt,v,axis,brake,wet):
 var kph=absf(v)*3.6
 # Key-off has no ignition load. Manual lamps or a hot fan still draw current.
 var load=(.0002 if running or crank_time>0. else 0.)+(.0026 if lamps else 0.)+(.004 if fan else 0.)
 charge=clampf(charge+dt*((.012 if rpm>1100 else .005) if running else 0.)-dt*load,0.,1.)
 if crank_time>0.:
  crank_time=maxf(0.,crank_time-dt)
  rpm=210.
  if crank_time<=0.:
   running=true
   rpm=850.
   status="Running"
 if automatic and running:
  if absf(v)<.37 and axis<-.1:change(-1,v)
  elif absf(v)<.37 and axis>.1:change(1,v)
  elif gear<=0 and v>.37 and shift<=0. and axis>=0.:
   # Switching from manual neutral while moving must pick a usable gear.
   var match_gear=1
   while match_gear<4 and v*RPM_PER_MPS*ratio(match_gear)>3460.:match_gear+=1
   change(match_gear,v)
  elif gear>0 and shift<=0.:
   # Engine RPM drops while changing gears. Use road speed to avoid a
   # false downshift as the clutch takes up. Leave room for hysteresis.
   var driven=absf(v)*RPM_PER_MPS*ratio(gear)
   var up=lerpf(2560.,3460.,throttle)
   var down=lerpf(1170.,1830.,throttle)
   if driven>up and gear<4:change(gear+1,v)
   elif gear>1 and driven<down and absf(v)*RPM_PER_MPS*ratio(gear-1)<up*.92:change(gear-1,v)
 shift=maxf(0.,shift-dt)
 # On a slope the jeep can roll slightly while taking up the clutch.
 # Do not cut power repeatedly when the requested gear is already in.
 var catching=low_range and gear*axis>0. and absf(v)<.65
 brake_request=brake or (axis*v<-.16 and not catching if automatic else axis<-.1)
 var demand=absf(axis) if automatic else maxf(0.,axis)
 if automatic and gear*axis<0:demand=0.
 if brake_request or not running:demand=0.
 throttle=move_toward(throttle,demand,dt*3.)
 if running:
  var road_rpm=absf(v)*RPM_PER_MPS*ratio(gear)
  var rev_target=825.+throttle*(3340. if gear==0 else 760.)
  var engaged=gear!=0 and shift<=0.
  clutch=move_toward(clutch,1. if engaged and (road_rpm>750 or throttle>.04) else 0.,dt*5.7)
  rpm=move_toward(rpm,maxf(rev_target,road_rpm*clutch),dt*5400.)
  if not automatic and gear>1 and road_rpm<580. and clutch>.9 and throttle>.45:stop("Stalled")
  fuel=maxf(0.,fuel-dt*(.00065+.0046*throttle*rpm/1500.))
  if fuel<=0:stop("Empty tank")
  elif charge<=0:stop("Battery flat")
 elif crank_time<=0.:rpm=move_toward(rpm,0.,dt*5600.)
 if temp>92. and charge>.02:fan=true
 if temp<84. or charge<.015:fan=false
 var heat=(.97+1.88*throttle+.23*rpm/2400.) if running else 0.
 var thermostat=smoothstep(73.,88.,temp)
 var cooling=(temp-29.)*(.005+antifreeze*thermostat*(.006+.00089*kph+(.036 if fan else 0.)+(.004 if wet else 0.)))
 temp=clampf(temp+(heat-cooling)*dt,29.,125.)
 if temp>108.:antifreeze=maxf(0.,antifreeze-.002*dt)
 if temp>=118:stop("Overheated")
 if not running or brake_request or gear==0 or shift>0.:return 0.
 var torque=maxf(0.,126.-.000011*pow(rpm-2250.,2.))
 var limit=1.-(smoothstep(2520.,3100.,rpm) if gear<0 else smoothstep(3840.,4300.,rpm))
 var thermal=1.-.77*smoothstep(102.,117.,temp)
 # Godot applies the requested longitudinal force at each driven tyre.
 return signf(gear)*torque*ratio(gear)*FINAL_DRIVE*.85/(RADIUS*2.)*throttle*clutch*thermal*limit

func snapshot():
 return [charge,fuel,temp,antifreeze,automatic,lamps]

func restore(a):
 if a is Array and a.size()==6:
  charge=clampf(a[0],0.,1.)
  fuel=clampf(a[1],0.,12.)
  temp=clampf(a[2],29.,125.)
  antifreeze=clampf(a[3],0.,1.)
  automatic=bool(a[4])
  lamps=bool(a[5])

