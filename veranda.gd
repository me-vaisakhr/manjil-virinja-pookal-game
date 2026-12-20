extends RefCounted
# One layout for render geometry, collision ramps and foot placements.
const RUN=.31
const RISE=.105
const EXTENT=.94
const TOP=.34
const U=Vector3.UP
var runs=[]

func add(edge,turn,radius):
 runs.append({"start":edge+turn.z*EXTENT,"inside":-turn.z,"side":turn.x,"width":radius})

func near_run(p):
 for flight in runs:
  var d=p-flight.start
  if absf(d.x)>1.95 or absf(d.z)>1.95 or absf(d.y)>.54:continue
  if absf(d.dot(flight.side))>flight.width:continue
  var s=d.dot(flight.inside)
  if s>-.74 and s<1.69:return flight
 return null

static func weight(d):
 return smoothstep(-.70,-.26,d)*(1.-smoothstep(1.20,1.65,d))

func pace(p,v):
 var r=near_run(p)
 if not r:return 1.
 var s=(p-r.start).dot(r.inside)
 var w=smoothstep(-.35,-.075,s)*(1.-smoothstep(EXTENT,EXTENT+.18,s))
 return 1.-w*smoothstep(.24,.80,absf(v.dot(r.inside)))

static func height(index):
 return 0. if index<0 else (TOP if index>=3 else RISE*(index+1))

# A stance holds through one tread. The moving foot clears both edges
# before descending onto the centre of the next tread, also in reverse.
static func contact(r,p,facing,size,i,motion=1.):
 var d=p-r.start
 var dist=d.dot(r.inside)
 var cross0=d.dot(r.side)
 var q=dist/RUN
 var phase=fposmod(q+float(i),2.)
 var prev=roundi(q-phase)
 var t=smoothstep(1.04,1.93,phase)
 var a=height(prev)
 var b=height(prev+2)
 var y=lerpf(a,b,smoothstep(1.015,1.58,phase))
 var arc=sin(PI*clampf((phase-1.)/.98,0.,1.))
 var lift=.092*arc+.034*sin(PI*t)
 var right=(2.*i-1.)*signf(facing.dot(r.inside))
 var along=RUN*(float(prev)+.5+2.*t)
 # When a climb pauses, lower the swinging foot onto the occupied step.
 if motion<1. and phase>1.:
  along=lerpf(RUN*(floorf(q)+.5),along,motion)
  y=lerpf(height(floori(q)),y,motion)
  lift*=motion
 var heel=r.start+r.inside*along+r.side*(cross0+right*.108*size)-facing*.051*size
 return heel+U*(y+lift+.061*size)
