extends "res://traffic_brain.gd"
var commuters=[]
var turning={}

func observe(g,player,rider,solo=false):
 super.observe(g,player,rider,solo)
 var market=g.get("market_beat")
 if market and market.working:
  var haul=market.haul
  add(haul.cart,haul.HALF,haul.speed,0.,false,false,"cart")
 # Derive priority from actual distance along the arc. Rebuild on each
 # observation so a despawn, route change or reload can't leave a lock.
 turning.clear()
 for c in commuters:
  if not add(c.body,c.half,c.vel,0.,false,false,c.model):continue
  for turn in c.turns:
   var progress=wrapf(c.d-turn.d,-16.,c.path.get_baked_length()-16.)
   if progress>=-1. and progress<PI*turn.radius+c.half.y:
    turning[c.body]=turn
    break

func driver_for(g,body):
 for c in commuters:
  if c.body==body:return c
 return super.driver_for(g,body)

func yield_distance(g,c,me:Hull,dir:Vector2,distance:float):
 var stop=super.yield_distance(g,c,me,dir,distance)
 # Check the exit lane before committing. Include a lorry starting out
 # from a lay-by, even if its centre is still off the carriageway.
 for turn in c.get("turns",[]):
  var remaining=fposmod(turn.d-c.d,c.path.get_baked_length())
  if remaining>16. or remaining<=1.:continue
  for other:Hull in neighbours(me,96.):
   # A parked two-wheeler on the verge has no priority over the road.
   # scan() still checks every physical footprint on the arc.
   if other.person or off_lane(g,other):continue
   var rel=other.p-turn.centre
   var side=rel.cross(turn.forward)
   if side>0. or side< -turn.radius-2.5-other.h.x:continue
   var along=rel.dot(turn.forward)
   if along< -5.-other.h.y:continue
   var heading=Vector2(-other.x.y,other.x.x)*(-1. if other.role in ["bus","cart"] else 1.)
   var closing=maxf(0.,-heading.dot(turn.forward)*other.speed)
   if along<other.h.y+turn.radius+3.3+5.6*closing:
    stop=minf(stop,maxf(0.,remaining-1.65))
    break
 # A driver arriving after a rider committed must wait outside the
 # swept turn. Anyone already inside must remain free to clear it.
 for body in turning:
  if body==c.body:continue
  var turn=turning[body]
  if dir.dot(turn.forward)>-.6:continue
  var rel=me.p-turn.centre
  if absf(rel.cross(turn.forward))>turn.radius+2.5+me.h.x:continue
  var nose=rel.dot(turn.forward)-me.h.y
  if nose>turn.radius+1. and nose<distance:
   stop=minf(stop,maxf(0.,nose-turn.radius-2.))
 return stop

func committed(c):
 return turning.has(c.body)

func try_pass(g,c,me,verge=0.):
 # Never layer a lateral overtaking curve over a rider's hairpin.
 for turn in c.get("turns",[]):
  var along=wrapf(c.d-turn.d,-42.,c.path.get_baked_length()-42.)
  if along<PI*turn.radius+c.half.y:return false
 return super.try_pass(g,c,me,verge)

# On reload a worker may be standing on the plank beside the cab. Keep
# the saved delivery in place instead of respawning it on a distant lane.
func service(c,active):
 if not c.has("sand_run"):super.service(c,active)

func advance(g,c,travel:float)->float:
 var moved=super.advance(g,c,travel)
 if c.has("sand_run") and moved!=0.:
  c.body.transform=preload("res://sand_truck.gd").ground(g,c.body.transform)
  by_body[c.body].set_pose(c.body.transform)
 return moved
