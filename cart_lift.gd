extends RefCounted
# The grain cart keeps its regular rounds, including loading and unloading.
# Passengers share its transform rather than following a parallel route.
const Hull=preload("res://separation.gd")
const Pose=preload("res://action_pose.gd")
const SEAT=Vector3(-.255,1.302,2.01)
const U=Vector3.UP
const DURATION=1.25
var pickup=Vector3.ZERO
var stage="riding"
var elapsed=0.
var requested=false
var closing=false
var landing=Vector3.ZERO
var heading=0.
var retry=0.

func board(g,h):
 if g.mode!="foot" or not g.board.is_empty():return
 if g.hailed:g.cancel_hail()
 pickup=g.actor.position
 heading=g.hero.root.rotation.y
 stage="boarding"
 elapsed=0.
 requested=false
 closing=false
 retry=0.
 g.actor.velocity=Vector3.ZERO
 g.speed=0.
 g.mode="cart"
 g.yaw=h.cart.rotation.y
 h.rest=maxf(h.rest,DURATION+.32)
 h.speed=0.
 g.message("Cart driver   ·   Hold the rail. Press E when you want to get off.",4.)

func goal(g):
 var h=g.market_beat.haul
 g.task="BULLOCK CART"
 if h.journey>=0. and h.next_stop<h.route.stops.size():
  var stop=h.route.stops[h.next_stop]
  g.goal_pos=h.route.pose(g,stop[0]).origin
  g.objective="Next stop   ·   "+str(stop[1])
 else:
  g.goal_pos=h.VISIT
  g.objective="West Bazaar" if h.journey>=0. else "Grain delivery   ·   West Bazaar"
 if requested or closing:g.objective="Stopping at a clear verge"

func prompt(g):
 g.active="Market beat"
 if stage=="boarding":g.prompt="Climbing aboard"
 elif stage=="leaving":g.prompt="Getting off"
 elif closing:g.prompt="End of shift   ·   Stopping soon"
 elif requested:g.prompt="Cancel stop"
 else:g.prompt="Ask the cart driver to stop"

func use(g):
 if stage!="riding" or closing:return
 requested=not requested
 retry=0.
 g.message("Cart driver   ·   I'll stop where it's safe." if requested else "Cart driver   ·   We'll carry on.")

func _clear(g,h,point):
 var shape=PhysicsShapeQueryParameters3D.new()
 shape.shape=g.actor.get_child(0).shape
 shape.transform=Transform3D(Basis.IDENTITY,point+U*.935)
 shape.collision_mask=1|2|4|16
 shape.exclude=[g.actor.get_rid()]
 if not g.get_world_3d().direct_space_state.intersect_shape(shape,1).is_empty():return false
 var p=Hull.flat(point)
 for other in g.traffic_brain.neighbours_point(p,9.):
  if other.body==g.actor or other.body==h.cart:continue
  if Hull.overlaps(p,Vector2.RIGHT,Vector2(.35,.35),other.p,other.x,other.h,.24):return false
 return true

func _landing(g,h):
 var p=h.cart.position
 # Only use the near shoulder on roads. Wait through hairpins, bridges
 # and the centre of a junction instead of stepping into opposing traffic.
 if h.journey>=0.:
  if h.route.turning(h.journey):return null
  if absf(p.x-g.CHANNEL_X)<g.DECK_HALF+3. and absf(p.z-g.closest_span(p.z))<5.:return null
  for j in g.traffic_brain.junctions:
   if Hull.flat(p).distance_squared_to(j)<36.:return null
 for x in [-1.62,-1.95,-2.32]:
  for z in [2.04,1.47,2.58]:
   var v=h.cart.to_global(Vector3(x,0.,z))
   if h.journey>=0. and g.road_distance(v.x,v.z)<3.1:continue
   var hit=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(v+U*.83,v-U*1.3,1))
   if hit and hit.normal.y>.81 and absf(hit.position.y-v.y)<.55 and _clear(g,h,hit.position):
    return hit.position+U*.049
 return null

func leave(g,at):
 g.leave_vehicle(at)
 g.hero.root.global_position=at
 g.hero.root.rotation=Vector3(0.,heading,0.)
 g.pose(g.hero,0.,0.)
 g.finish_clothes(g.hero)
 g.finished("Cart driver   ·   Safe travels!")

func tick(g,h,dt):
 if g.gaze_return<=0.:g.yaw=lerp_angle(g.yaw,h.cart.rotation.y,minf(1.,dt*3.3))
 elapsed+=dt
 retry-=dt
 if stage=="boarding" and elapsed>=DURATION:stage="riding"
 if (requested or closing) and stage=="riding" and retry<=0.:
  retry=.38
  var at=_landing(g,h)
  if at!=null:
   stage="leaving"
   landing=at
   elapsed=0.
   heading=h.cart.rotation.y+PI*.5
   h.speed=0.
 if stage!="riding":h.rest=maxf(h.rest,DURATION-elapsed+.45)
 if stage=="leaving" and elapsed>=DURATION:
  # A pedestrian can have walked up to the wheel during the descent.
  if _clear(g,h,landing):
   leave(g,landing)
   return
  stage="riding"
  g.message("Cart driver   ·   Wait, someone is in the way.")
 pose(g,h)

func pose(g,h):
 var m=g.hero
 var w=1.
 if stage=="boarding":w=smoothstep(0.,DURATION,elapsed)
 elif stage=="leaving":w=1.-smoothstep(0.,DURATION,elapsed)
 var seat=h.cart.to_global(SEAT)
 var at=seat
 var facing=h.cart.global_basis
 if w<1.:
  var ground=pickup if stage=="boarding" else landing
  at=ground.lerp(seat,w)+U*(sin(PI*w)*.46)
  facing=Basis(U,heading).slerp(facing,w)
 m.root.global_transform=Transform3D(facing.scaled(Vector3.ONE*(m.profile.height/178.)),at)
 # Keep the camera target near the passenger's head as the pelvis lowers.
 g.actor.position=at-U*(.63*w)
 g.pos=g.actor.position
 Pose.sit(g,m,w,m.root.to_global(U*lerpf(.758,.101,w)),stage=="leaving")
 g.finish_clothes(m)
