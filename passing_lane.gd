extends RefCounted
# Moving overtakes use the same trajectory and swept hulls as the ordinary
# planner. Reserve enough road for the leader's travel before cutting back.
const Geometry=preload("res://separation.gd")
const Contact=preload("res://wheel_contact.gd")
const THROUGH=["auto","pinkauto","lorry","classic","goods","matador","saloon","taxi"]
const SLOW=["cart","bike","bicycle","scooter","bullet"]

static func profile(c):
 # Stable differences between drivers, independent of the paint/spawn RNG.
 # Named drivers keep their habits if a delivery changes their lane.
 var name=c.get("driver",str(c.get("model",""))+"/"+str(c.get("lane",0)))
 var n=posmod(hash(name),1009)
 c.urgency=float(n)/1008.
 c.rhythm=n*.072
 c.hesitation=0.

static func pace(c,goal,dt):
 if c.get("coach",false) or c.has("sand_run") or c.has("bay") or c.get("called",false) or not c.plan.is_empty():return goal
 c.rhythm+=dt*(.23+.14*c.urgency)
 # A cautious driver leaves extra room and hesitates after a prolonged
 # stop. Other drivers hurry and occasionally ease off mid-stretch.
 var variation=.095 if c.get("model","")!="scooter" else .19
 var coast=smoothstep(.26,1.,sin(c.rhythm))
 return goal*(.925+.146*c.urgency-variation*coast)

static func forward(o):
 return Vector2(-o.x.y,o.x.x)*(-1. if o.role in ["cart","bus","bicycle"] else 1.)

static func consider(g,b,c,me,dir,goal):
 if (c.reason not in SLOW and c.reason not in THROUGH) or c.headway>12.6 or c.headway<4.1 or c.retry>0.:return false
 if not c.plan.is_empty() or c.get("coach",false) or c.has("sand_run") or c.has("bay") or c.has("pickup") or c.get("called",false) or c.rollback>0. or c.give_way:return false
 if c.get("model","") in ["bike","police"] or c.get("accident_until",0.)>0. or c.has("recovery_pace"):return false
 var lead=b.by_body.get(c.sees)
 if not lead or lead.speed<.46 or forward(lead).dot(dir)<.95:return false
 # Only pass other motor traffic that is cruising steadily on a
 # clear road. Never skip a queuing driver, a lay-by or a scheduled stop.
 if c.reason in THROUGH:
  if lead.speed<2.6 or goal<lead.speed+2.25 or c.vel<lead.speed*.9:return false
  if lead.controlled:
   if absf(g.speed)<2.6:return false
  else:
   var driver=b.driver_for(g,lead.body)
   if not driver or driver.has("bay") or driver.has("pickup") or driver.get("called",false):return false
   if driver.get("headway",INF)<21. or not driver.get("plan",{}).is_empty() or driver.get("hold",0.)>0.:return false
   if driver.has("duty") and driver.duty.state!="travel":return false
   if lead.speed<driver.get("target",lead.speed)*.78:return false
 # A car following the oxen at their walking speed can still pull out.
 # Allow the rider to finish accelerating before judging the speed gain.
 if goal<lead.speed+lerpf(1.28,.65,c.urgency) or c.vel<maxf(.8,lead.speed*.72):return false
 if c.curve<minf(goal*.76,6.5):return false
 c.retry=lerpf(.65,.34,c.urgency)
 var along=(lead.p-me.p).dot(dir)
 var lateral=(lead.p-me.p).dot(me.x)
 if along<0. or absf(lateral)>1.15:return false
 var width=me.h.x+lead.h.x+lerpf(.86,.63,c.urgency)
 var shift=-maxf(width,width-lateral)
 if absf(shift)>3.45:return false
 var peak=minf(goal*1.48,maxf(11.3,goal))
 # Solve relative motion during acceleration first. A cart can be
 # cleared before we reach passing speed, even from a slow follow.
 var acceleration=1.25 if c.get("kind","")=="lorry" else 1.75
 if g.get("raining"):acceleration*=.76
 var gain=c.vel-lead.speed
 var clearance=along+me.h.y+lead.h.y+1.9
 var ramp=maxf(0.,peak-c.vel)
 var seconds=(sqrt(gain*gain+2.*acceleration*clearance)-gain)/acceleration
 if seconds>ramp/acceleration:
  seconds=(clearance+ramp*ramp/(2.*acceleration))/(peak-lead.speed)
 var taper=clampf(c.headway+me.h.y*.4,5.,10.6)
 var merge=maxf(taper+3.,clearance+lead.speed*seconds)
 var end=merge+maxf(8.4,taper)
 var length=c.path.get_baked_length()
 if seconds>8.2 or end>minf(length*.46,86.) or (not c.loop and c.d+end+me.h.y>length):return false
 for turn in c.get("turns",[]):
  var gap=fposmod(turn.d-c.d,length)
  if gap<end+4. or length-gap<PI*turn.radius+me.h.y+2.:return false
 # Local cycles turn across both lanes even though through traffic has
 # no turn listed on its own path. Protect their entire turnaround apron.
 var commuters=b.get("commuters")
 if commuters:
  for rider in commuters:
   for turn in rider.get("turns",[]):
    var rel=turn.centre-me.p
    if rel.dot(dir)>-turn.radius-me.r and rel.dot(dir)<end+turn.radius+me.r+4. and absf(rel.cross(dir))<turn.radius+me.r+3.5:return false
 # Do not overtake an ox team about to turn across both lanes.
 if lead.role=="cart" and g.get("market_beat"):
  var haul=g.market_beat.haul
  if haul.journey<0.:return false
  for j in range(0,haul.route.turns.size(),2):
   if haul.journey>haul.route.turns[j+1]+1.:continue
   if haul.route.turns[j]-haul.journey<seconds*1.62+5.:return false
 var duration=seconds+(end-merge)/minf(peak,c.vel+seconds*acceleration)+.85
 # Reject oncoming traffic *before* pulling out. Include the time to get
 # back into lane and a margin for a currently slow vehicle speeding up.
 var nearby=b.neighbours(me,end+duration*19.+14.)
 var fixed=[]
 for o in nearby:
  if o==lead:continue
  var rel=o.p-me.p
  var ahead=rel.dot(dir)
  var side=rel.dot(me.x)
  if ahead< -me.r-o.r-2. or absf(side)>end*.29+6.:continue
  if not o.person and o.speed>.2:
   var towards=forward(o).dot(dir)
   if towards<-.6 and ahead>0. and side<2. and side> -7. and ahead<end+maxf(8.,o.speed)*duration+o.r+me.r:return false
   if absf(towards)<.65 and ahead<end+6. and absf(side)<o.speed*duration+5.:return false
   if towards>.72 and ahead>0. and ahead<end+me.r+o.r+3. and absf(side)<4.6:return false
  if ahead<end+o.r+me.r+4.:fixed.append(o)
 if not g.walls.has_meta("district_grid"):
  var survey=Contact.new()
  survey.g=g
  survey._map()
 var grid=g.walls.get_meta("district_grid")
 c.plan={"from":c.d,"taper":taper,"shift":shift,"exit":merge,"end":end,"speed":peak,"moving":lead.body}
 if not _road_clear(g,b,c,me,lead,dir,grid,fixed):
  c.plan={}
  return false
 b.decisions.passes+=1
 c.pause=0.
 c.next_scan=0.
 return true

static func _road_clear(g,b,c,me,lead,dir,grid,fixed):
 var end=c.plan.end
 for j in ceili(end/.64)+1:
  var d=minf(j*.64,end)
  var t=b.pose(c,c.d+d)
  var x=b.axis(t)
  var p=b.centre(t,x,me)
  if g.road_distance(p.x,p.y)+me.h.x>3.68 or b.conflict(me,t,fixed,.36):return false
  # The bend of the unshifted road, independent of our steering arc.
  var base=Geometry.flat(b.point(c,c.d+d+.53)-b.point(c,c.d+d-.53))
  if base.normalized().dot(dir)<.956:return false
  if absf(p.x-g.CHANNEL_X)<g.DECK_HALF+me.r and absf(p.y-g.closest_span(p.y))<4.+me.r:return false
  for zone in b.junctions:
   if p.distance_squared_to(zone)<pow(5.8+me.h.y,2.):return false
  for wall in grid.get(Vector2i(floori(p.x/8.),floori(p.y/8.)),[]):
   if wall[3] and wall[3].disabled:continue
   if Geometry.overlaps(p,x,me.h,wall[0],Vector2.RIGHT,wall[1],.16):return false
  # Refuse a late decision even if the slower rider brakes immediately.
  if d<c.plan.exit and Geometry.overlaps(p,x,me.h,lead.p,lead.x,lead.h,.22):return false
 return true

static func hold_merge(b,c,me,dir):
 # A rider can accelerate mid-pass. Do not steer back across their nose.
 var s=c.plan
 var lead=b.by_body.get(s.moving)
 if not lead:return
 var distance=(me.p-lead.p).dot(dir)
 if distance>me.h.y+lead.h.y+1.4:return
 var progress=fposmod(c.d-s.from,c.path.get_baked_length())
 if progress<s.exit-1.1 or progress>s.exit:return
 s.exit+=1.65
 s.end+=1.65
