extends RefCounted
# One set of needs per animal, never shared by a litter or a species.
# Only goals and poses are chosen here. The herd still owns the feet,
# collision checks, route integration and the player's inventory.
const DAY=1440.
const DRY_DELAY=4.
const TRAIL_SPACING=1.35

func state(g,r):
 if r.has("needs"):return r.needs
 var now=g.day*DAY+g.mins
 var feed_key="fed_"+(r.title if r.has("young") else r.kind)
 var fed_until=float(g.flags.get(feed_key,0.)) if "flags" in g else r.get("feed_until",0.)
 # Use a stable offset so the entire herd never grazes or dozes in unison.
 var offset=float(r.title.hash()%97)/97.
 var peak=1.-smoothstep(0.,123.,absf(g.mins-449.))
 var hunger=.35+.26*offset+.27*peak
 if fed_until>now:hunger=.05
 r.needs={"hunger":hunger,"fatigue":.15+.24*offset,"now":now,"activity":"Roam",
  "review":0.,"wet":0.,"recover":0.,"meal":0.,"dozing":false,"interested":false,"trail":[r.home],
  "cover":Vector3.INF,"forage":Vector3.INF,"waypoint":Vector3.INF}
 return r.needs

func fed(g,r):
 # The caller has already checked reach, deducted food and saved the cooldown.
 var s=state(g,r)
 s.hunger=.035
 s.meal=0.
 s.activity="Fed"
 s.forage=Vector3.INF
 s.review=0.

func _flat(p):
 return Vector3(p.x,0.,p.z)

func _remember(s,here):
 # Keep breadcrumbs only at walking distance. Erase loops when the animal
 # crosses an earlier part of its walk. A blocked return can retrace the trail.
 var trail=s.trail
 if _flat(trail.back()-here).length_squared()<TRAIL_SPACING*TRAIL_SPACING:return
 for i in trail.size()-1:
  if _flat(trail[i]-here).length_squared()<1.:
   trail.resize(i+1)
   return
 if trail.size()>=64:trail.remove_at(1)
 trail.append(here)

func _scare(f,g,r):
 # A cat flushes a squirrel. A moving dog startles small animals, while
 # cattle tolerate it. Do not interrupt the player's hand contact.
 if r.bovine or r.get("pup",false):return false
 var p=r.root.position
 var threat=Vector3.INF
 for other in f.herd:
  if other==r:continue
  var predator=(r.squirrel and other.cat) or (other.get("pup",false) and other.speed>.45)
  if predator and p.distance_squared_to(other.root.position)<(5.76 if r.squirrel else 2.25):
   threat=other.root.position
   break
 if "canine" in g and g.canine is CharacterBody3D and g.canine.velocity.length_squared()>.5:
  if p.distance_squared_to(g.canine.position)<6.25:threat=g.canine.position
 if not threat.is_finite():return false
 r.alarm=1.9
 f.choose_point(g,r,threat)
 r.timer=2.1
 r.needs.recover=5.
 return true

# The ordinary watch radius exceeds the reach of the player's hand. Let an
# interested animal take the last few steps, still using all collision checks.
func approaching(r,distance):
 return r.needs.interested and distance>(1.06 if r.squirrel else .72)

func plan(f,g,r,dt,night):
 var s=state(g,r)
 var now=g.day*DAY+g.mins
 # Integrate village minutes even on accelerated days and off-camera ticks.
 # Skip clock rewinds and treat long time skips as a break, not a forced nap.
 var minutes=clampf(now-s.now,0.,45.)
 s.now=now
 s.review=maxf(0.,s.review-dt)
 s.recover=maxf(0.,s.recover-dt)
 var rain=("raining" in g and g.raining) or ("weather_amount" in g and g.weather_amount>.27)
 s.wet=DRY_DELAY if rain else maxf(0.,s.wet-dt)
 if s.wet<=0.:s.cover=Vector3.INF
 var young=r.has("young") and r.get("stage","")!="adult"
 s.hunger=minf(1.,s.hunger+minutes*(.65+.6*r.walk)/(235. if young else 318.))
 if r.nap>.6:s.fatigue=maxf(0.,s.fatigue-maxf(dt*.028,minutes*.018))
 else:s.fatigue=minf(1.,s.fatigue+minutes*(.42+1.5*r.walk)/(155. if young else 240.))
 var here=r.root.position
 var dist2=here.distance_squared_to(g.pos)
 var visiting=f.handling==r or r.calm>0.
 var alarm=g.mode!="foot" and dist2<8.53 or (dist2<2.83 and g.speed>(.8 if r.squirrel else 2.41))
 if not night and not visiting and not alarm and r.alarm<=0. and s.recover<=0.:
  _scare(f,g,r)
 var danger=alarm or r.alarm>0.
 var heading_home=g.mins>=1020.
 if not heading_home and not night:_remember(s,here)
 var close=dist2<3.9
 s.interested=false
 if not (visiting or heading_home or danger or night) and s.hunger>.53 and dist2<36. and s.wet<=0.:
  var food=(r.squirrel and "fruit" in g and g.fruit>0) or ((r.cat or r.get("pup",false)) and "fish" in g and g.fish>0)
  s.interested=food and g.mode=="foot" and g.speed<.9 and not g.in_house and now>=f.food_limit(g,r)
 var at_cover=s.cover.is_finite() and _flat(s.cover-here).length_squared()<.1
 if night or visiting or danger or close or (s.wet>0. and not at_cover) or heading_home:
  s.dozing=false
 elif s.dozing:
  if s.fatigue<=.24 or s.hunger>.92:s.dozing=false
 elif s.fatigue>=.84 and s.hunger<.85 and s.meal<=0.:s.dozing=true
 var sleep=night or s.dozing
 r.nap=move_toward(r.nap,1. if sleep else 0.,dt*.82)
 if sleep or visiting or danger or close or s.wet>0. or heading_home:
  s.meal=0.
  s.forage=Vector3.INF
 if sleep:s.activity="Sleep" if night else "Rest"
 elif visiting:s.activity="Fed" if r.chew>0. else "Visit"
 elif danger:s.activity="Flee"
 elif close and not approaching(r,sqrt(dist2)):s.activity="Watch"
 # Rise before taking a step. Danger always takes precedence over a siesta.
 return sleep or (r.nap>.24 and not danger and not visiting)

func _safe(f,g,r,point):
 var here=r.root.position
 if not g.in_region(point.x,point.z,2.) or g.river_depth(point.x,point.z)>.05:return false
 if "walls" in g and g.walls:
  if g.road_distance(point.x,point.z)<3.55:return false
  if f._blocked_by_wall(g.walls,r,here,point):return false
 return true

func _cover(f,g,r):
 # Match the veranda footprint used by rain_cover. Stay away from the
 # central steps, door, raised floor, and the two rows of wooden posts.
 var here=r.root.position
 var at=Vector3.INF
 var best=17.*17.
 if not r.bovine and "rooms" in g:
  for room in g.rooms:
   if here.distance_squared_to(room.center)>22.*22.:continue
   for side in [-1.,1.]:
    var candidate=room.center+room.rot*Vector3(side*2.85,0.,3.84)
    var d=candidate.distance_squared_to(here)
    if d<best and _safe(f,g,r,candidate):
     best=d
     at=candidate
 # Cattle need room around their horns and shoulders. The broad mango
 # crowns give them a route to shade without squeezing into a doorway.
 if "mango_sites" in g:
  for tree in g.mango_sites:
   if here.distance_squared_to(tree.center)>19.*19.:continue
   var direction=_flat(here-tree.center).normalized()
   if direction==Vector3.ZERO:direction=Vector3.RIGHT
   var candidate=tree.center+direction*(2.24 if r.bovine else 1.13)
   var d=candidate.distance_squared_to(here)
   if d<best and _safe(f,g,r,candidate):
    best=d
    at=candidate
 return at

func _go(f,g,r,activity,point,radius):
 var s=r.needs
 var here=r.root.position
 var arrived=_flat(point-here).length_squared()<=radius*radius
 var changed=s.activity!=activity
 s.activity=activity
 if arrived:
  r.target=here
  r.timer=.65
  s.waypoint=Vector3.INF
  return true
 if not changed and s.review>0.:return true
 # A physical stop clears r.target. Retry on a short cadence, never every
 # frame. If a wall intervenes, prefer a known section of the home route.
 var stopped=s.waypoint.is_finite() and r.target==here and s.waypoint.distance_squared_to(here)>.08
 s.review=.59 if stopped else .31
 var target=point
 if activity=="Return":
  var trail=s.trail
  while trail.size()>1 and _flat(trail.back()-here).length_squared()<.3:trail.pop_back()
  if trail.size()>1:target=trail.back()
 var towards=_flat(target-here)
 var segment=towards.limit_length(1.62)
 for a in [0.,.73,-.73,1.39,-1.39]:
  if stopped and a==0.:continue
  var next=here+segment.rotated(Vector3.UP,a)
  if not _safe(f,g,r,next):continue
  r.target=next
  r.timer=1.
  s.waypoint=next
  return true
 s.waypoint=Vector3.INF
 r.target=here
 r.timer=.7
 return true

func _kin(f,g,r):
 if not r.has("young") or r.stage=="adult":return Vector3.INF
 var leader=Vector3.INF
 if r.cat:
  for other in f.herd:
   if other.cat and not other.has("young"):
    leader=other.root.position
    break
 elif r.get("pup",false) and "canine" in g and is_instance_valid(g.canine):
  leader=g.canine.position
 if not leader.is_finite():return leader
 var d=leader.distance_squared_to(r.root.position)
 if d>81. or d<(1.21 if r.needs.activity=="Follow" else 7.29):return Vector3.INF
 return leader

func steer(f,g,r,dt):
 var s=r.needs
 var here=r.root.position
 if r.alarm>0.:
  s.activity="Flee"
  return false
 if s.wet>0.:
  if not s.cover.is_finite():
   s.cover=_cover(f,g,r)
   if not s.cover.is_finite():s.cover=r.home
  return _go(f,g,r,"Shelter",s.cover,.22)
 if g.mins>=1020.:return _go(f,g,r,"Return",r.home,.43)
 if s.interested:return _go(f,g,r,"Approach",g.pos,.62)
 if s.hunger>=.72 or s.meal>0.:
  if s.meal<=0.:
   if not s.forage.is_finite():
    var patch=here-r.root.basis.z.normalized()*(.83 if r.squirrel else 1.34)
    s.forage=here if (r.bovine and r.walk<.22) or not _safe(f,g,r,patch) else patch
   if _flat(s.forage-here).length_squared()>.09:return _go(f,g,r,"Forage",s.forage,.25)
   s.meal=9. if r.bovine else 5.
   s.forage=Vector3.INF
  s.activity="Graze" if r.bovine else "Forage"
  r.target=here
  r.timer=1.
  if r.walk<.15:
   s.meal=maxf(0.,s.meal-dt)
   s.hunger=maxf(.13,s.hunger-dt*(.085 if r.bovine else .15))
   if not r.bovine:r.chew=.42
  return true
 var kin=_kin(f,g,r)
 if kin.is_finite():return _go(f,g,r,"Follow",kin,1.)
 if s.activity!="Roam":
  r.target=here
  r.timer=.6
  s.activity="Roam"
 return false

func muzzle(r,head_low,observe,rest):
 if not r.bovine or observe or rest or r.calm>0. or r.chew>0.:return head_low
 if r.needs.activity=="Graze":
  # Pause to chew between mouthfuls, then reach down for the next one.
  return 1.-.48*smoothstep(.63,.98,sin(r.clock*2.8))
 if r.needs.hunger<.44 or r.needs.activity in ["Shelter","Return"]:return 0.
 return head_low
