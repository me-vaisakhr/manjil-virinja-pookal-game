extends RefCounted

static func run(g):
 var model=g.hero
 var bench=g.passengers.riders[0]
 var fleet=g.traffic.slice(0,4)
 fleet.append({"kind":"jeep","art":g.jeep_art,"seat":g.JEEP_SEAT})
 fleet.append({"kind":"jeep","art":g.jeep_art,"seat":bench.seat})
 var m=model
 for car in fleet:
  var kind=car.kind
  if kind=="auto":
   g.check(not car.door,"rickshaw has a clear side opening without a hinged leaf")
   continue
  var side=signf(car.seat.x)
  var fit=g.RIDE_SCALE.get(kind,.844 if side<0. else bench.size)
  m=bench.m if kind=="jeep" and side>0 else model
  var label=kind if kind!="jeep" else ("Balan" if side>0 else "jeep driver")
  var current=g.Hinge.plan(car.art,kind,side,-.477,car.seat,fit,2.56)
  var mirror=car.art.get_node_or_null("FrontL" if side<0. else "FrontR")
  var dt=1./60.
  for leaving in [false,true]:
   var phase=" exit" if leaving else " entry"
   var worst=0.
   var moved=0.
   var counts=[0,0]
   var step_open=true
   var control=true
   var prior=0.
  
   for tick in (ceili(current.duration*60.)+1):
    g.Hinge.play(g,m,current,dt*tick,leaving,dt)
    var angle=absf(current.hinge.rotation.y)
    if current.phase=="step":step_open=step_open and angle>1.2
    if angle>.001 and prior==0. and current.grip<.9:control=false
    if current.grip>.999 and current.phase!="step":
     worst=maxf(worst,current.gap)
     counts[0 if current.phase=="outside" else 1]+=1
    moved=maxf(moved,angle)
    prior=angle
   print(label,phase," palm target error ",worst," contact frames ",counts)
   g.check(control and moved>1.2 and step_open,label+phase+" has hand contact before first hinge motion and an open passage")
   g.check(worst<.008 and counts[0]>=11 and counts[1]>=24,label+phase+" keeps palm on moving fitting during grasp")
   g.check(is_zero_approx(current.hinge.rotation.y) and (not mirror or is_zero_approx(mirror.rotation.y)),label+phase+" relatches without moving the opposite door")
 g.reset_doors()
 g.passengers.reset()
 g.rescue()
