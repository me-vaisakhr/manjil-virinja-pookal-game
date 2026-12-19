extends RefCounted
# Vertical motion in metres. The ground can push a tyre up but cannot
# pull it down over a crest. Spring deflection is relative to static sag.
var y=0.
var speed=0.
var previous=0.
var flying=false
var ready=false

func reset(ground):
 previous=ground
 y=ground
 speed=0.
 flying=false
 ready=true

func step(dt,ground,travel,hz):
 if not ready or dt<=0.:
  reset(ground)
  return y
 var rate=(ground-previous)/dt
 var count=maxi(1,ceili(dt*180.))
 var h=dt/count
 var omega=TAU*hz
 for i in count:
  var surface=previous+rate*h*i
  var load=(surface-y)*omega*omega+(rate-speed)*1.16*omega
  var accel=-9.81 if y>surface+travel else clampf(load,-9.81,42.)
  speed+=accel*h
  y+=speed*h
  var bottom=surface+rate*h-travel*.84
  if y<bottom:
   y=bottom
   speed=maxf(speed,minf(rate,4.))
 previous=ground
 flying=y>ground+travel+.002
 return y
