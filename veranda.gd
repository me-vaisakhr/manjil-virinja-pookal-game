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

# The tread index fixes the support foot. Both the pitch and position
# functions use the same spatial phase, including on a rotated flight.
# Positive pitch raises the toes. On descent lead with the toes instead.
static func pitch(r,p,facing,i,motion=1.):
 var q=(p-r.start).dot(r.inside)/RUN
 var k=floori(q)
 if posmod(k,2)==i:return 0.
 var u=q-k
 var bend=0.
 if facing.dot(r.inside)>0.:
  bend=-.30*smoothstep(0.,.115,u)*(1.-smoothstep(.115,.31,u))
  bend+=.255*smoothstep(.20,.49,u)*(1.-smoothstep(.49,.97,u))
 else:
  bend=.16*smoothstep(.57,.84,u)*(1.-smoothstep(.84,1.,u))
  bend-=.36*smoothstep(.014,.31,u)*(1.-smoothstep(.31,.73,u))
 return bend*clampf(motion,0.,1.)

# The foot crosses two risers per swing. Clear the first lip before
# travelling and wait until the heel is safely over the next one to land.
# Reversing direction follows the same path from the higher step down.
static func contact(r,p,facing,size,i,motion=1.,sole=.061,angle=0.):
 var d=p-r.start
 var q=d.dot(r.inside)/RUN
 var k=floori(q)
 var centre=height(k)
 var along=RUN*(k+.5)
 var y=centre
 var width=.108
 if posmod(k,2)!=i and motion>0.:
  var u=q-k
  var w=clampf(motion,0.,1.)
  var t=smoothstep(.141,.917,u)
  var a=height(k-1)
  var b=height(k+1)
  var rise=lerpf(a,centre,smoothstep(.005,.192,u))
  rise+=(b-centre)*smoothstep(.195,.50,u)
  var arc=sin(PI*u)
  # During a pause lift from the low tread before closing the stance.
  # Keep the upper foot high until the whole sole clears the upper edge.
  var v=smoothstep(.76,1.,w) if rise<centre else smoothstep(0.,.24,w)
  y=lerpf(centre,rise,v)+(.055+.016*size)*arc*arc*w
  along+=RUN*(2.*t-1.)*smoothstep(.24,.76,w)
  width+=.014*arc*arc*w
 var side=(2.*i-1.)*signf(facing.dot(r.inside))
 var lateral=d.dot(r.side)+side*width*size
 # Project the rotated sole centre back to the ankle pivot. The neutral
 # values preserve the original contact API for unpitched sandals.
 var pivot=.051*cos(angle)+.035*sin(angle)
 return r.start+r.inside*along+r.side*lateral-facing*(pivot*size)+U*(y+sole*size)
