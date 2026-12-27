extends RefCounted
# Plan only while grounded. The current flight keeps its target, wing rhythm
# and touchdown, even when the weather or a nearby animal changes midair.
const Air=preload("res://breeze.gd")
const DIGEST=[.0055,.008,.0035,.006,.0045]
var wet=false
var dusk=false
var wind=Vector3.ZERO
var scan=0.
var threats=[]
var player=Vector3.ZERO
var shelters=[]
var reserved={}
var minutes=0.

func begin(g,flock,dt,observer,t):
 player=observer
 minutes=g.mins+1440.*(g.day if "day" in g else 0)
 dusk=g.mins>=1080. or g.mins<343.
 var rain=g.weather_amount if "weather_amount" in g else 0.
 wet=rain>(.31 if wet else .61)
 wind=Air.sample(t,Vector3.ZERO,rain)
 scan-=dt
 if scan>0.:return
 scan=.16
 if shelters.is_empty() and "mango_sites" in g:
  for tree in g.mango_sites:shelters.append(tree.center)
 threats.clear()
 if "yard_dog" in g and is_instance_valid(g.yard_dog):threats.append(g.yard_dog.position)
 if "fauna" in g and g.fauna:
  for a in g.fauna.herd:
   if a.get("cat",false) or a.get("pup",false):threats.append(a.root.position)
 if threats.is_empty():return
 for r in flock:
  if r.flight>0. or r.get("wire",false) or r.get("recovery",0.)>0.:continue
  if r.body.position.distance_squared_to(player)>88.*88.:continue
  for at in threats:
   if at.distance_squared_to(r.body.position)<(20.25 if r.kind==2 else 8.41):
    r.alarm_in=0.
    r.direct=true
    break

func rest(r,d,dt):
 if not r.has("hunger"):
  r.hunger=.5+.14*sin(r.phase)
  r.fatigue=.08
  r.appetite=1.
  r.recovery=0.
  r.sheltered=false
  r.delay=.24+absf(sin(r.phase))*1.8
  r.activity="feed"
  r.skip_cover=0.
 # Account for feeding grounds that were out of view, overnight skips
 # and the accelerated clock without running the flight engine in fast-forward.
 var age=maxf(dt,(minutes-r.get("last_visit",minutes))/.24)
 r.last_visit=minutes
 var wire=r.get("wire",false)
 r.skip_cover=maxf(0.,r.skip_cover-dt)
 r.recovery=maxf(0.,r.recovery-dt)
 r.alarm_in=r.get("alarm_in",-1.)
 if r.alarm_in>0.:r.alarm_in=maxf(0.,r.alarm_in-dt)
 var danger=d<10. and not wire
 r.direct=r.get("direct",false) or danger
 var cover=(wet or dusk) and r.skip_cover<=0.
 var safe=(wire and not wet) or r.sheltered or (shelters.is_empty() and not r.has("perch"))
 # Keep the launch sequence staggered across the flock. Let a bird on an
 # exposed wire descend even when an orchard hasn't been loaded yet.
 if cover and not safe:
  if not r.has("resume") and not wire:
   r.resume=r.body.position
   r.resume_site=r.site
  r.delay=maxf(0.,r.delay-dt)
 elif not cover:r.delay=.24+absf(sin(r.phase))*1.8
 if danger or r.alarm_in==0.:r.activity="escape"
 elif cover and safe:r.activity="shelter" if wet else "roost"
 elif cover:r.activity="return"
 elif wire:r.activity="perch"
 elif r.sheltered:r.activity="leave"
 elif r.fatigue>.68 or (r.activity=="rest" and r.fatigue>.29):r.activity="rest"
 elif r.hunger>.41 or (r.activity=="feed" and r.hunger>.11):r.activity="feed"
 else:r.activity="watch"
 var feeding=r.activity=="feed" and r.alarm_in<0.
 r.appetite=move_toward(r.appetite,1. if feeding else 0.,dt*3.)
 r.hunger=clampf(r.hunger+age*DIGEST[r.kind]-(.077*dt*r.appetite if feeding else 0.),0.,1.)
 var resting=r.activity in ["rest","roost","perch","shelter"]
 r.fatigue=maxf(0.,r.fatigue-age*(.065 if resting else .008))
 if wire and r.activity=="perch" and r.hunger>.72:r.wait=minf(r.wait,1.3)
 if r.activity=="leave":r.wait=minf(r.wait,.95+absf(sin(r.phase))*1.9)
 if r.activity=="shelter" and not wire:
  var facing=atan2(wind.x,wind.z)
  r.body.rotation.y=lerp_angle(r.body.rotation.y,facing,1.-exp(-dt*2.))
 return r.appetite

func stay(r,d):
 if r.activity=="escape":return false
 if r.activity=="return":return r.delay>0.
 if r.activity in ["rest","roost","shelter"]:return true
 return r.wait>0. and d>10.

func perch(r,from_wire,d,rng):
 if from_wire or not r.has("perch") or wet:return false
 if dusk or r.activity=="escape" or d<10.:return true
 if r.activity=="leave" and r.has("resume"):return false
 if r.hunger>.72:return false
 return rng.randf()<.56

func safe_site(p):
 if p.distance_squared_to(player)<16.:return false
 for at in threats:
  if p.distance_squared_to(at)<24.:return false
 for at in reserved.values():
  if Vector2(p.x-at.x,p.z-at.z).length_squared()<.86:return false
 return true

func landing(g,r,usual):
 if r.activity=="leave" and r.has("resume") and safe_site(r.resume):
  r.site=r.resume_site
  return r.resume
 if r.activity!="return":return usual
 # Choose a free place on the near side of a real mango crown. Keep the
 # route clear of the trunk and reserve this landing until the bird leaves.
 var best=INF
 var goal=usual
 for center in shelters:
  var offset=(r.start-center)*Vector3(1.,0.,1.)
  var dist=offset.length_squared()
  if dist>=best:continue
  var bearing=atan2(offset.x,offset.z)
  for spread in [0.,.54,-.54,1.08,-1.08]:
   var angle=bearing+spread+.14*sin(r.phase)
   var p=center+Vector3(sin(angle),0.,cos(angle))*1.92
   if not safe_site(p):continue
   best=dist
   goal=p
   break
 if best==INF:
  if not shelters.is_empty():r.skip_cover=6.
  return usual
 goal.y=g.surface_height(goal.x,goal.z)+r.feet-.003
 reserved[r.body.get_instance_id()]=goal
 return goal

func depart(r,flock):
 var escape=r.activity=="escape"
 r.sheltered=r.activity=="return" and not r.wire and r.skip_cover<=0.
 if not r.sheltered:
  reserved.erase(r.body.get_instance_id())
  r.erase("resume")
  r.erase("resume_site")
 r.recovery=2.
 r.fatigue=minf(1.,r.fatigue+.17+.004*r.start.distance_to(r.finish))
 r.hunger=minf(1.,r.hunger+.048)
 if wet:
  # Resolve the crosswind once per trip, leaving both endpoints fixed.
  var normal=(r.finish-r.start).cross(Vector3.UP).normalized()
  r.bend+=normal*wind.dot(normal)*minf(1.15,.065*r.start.distance_to(r.finish))
 if escape:
  r.skip_cover=7.
  if r.direct:
   for other in flock:
    if other==r or other.flight>0. or other.get("wire",false):continue
    if other.get("recovery",0.)>0. or other.get("alarm_in",-1.)>=0.:continue
    var distance=r.start.distance_to(other.body.position)
    if distance<6.:other.alarm_in=.093+.049*distance
 r.direct=false
 r.alarm_in=-1.
