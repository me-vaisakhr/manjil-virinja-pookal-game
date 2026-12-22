extends RefCounted
# Shared by scheduled commuters and the market shoppers. Occupancy and
# fares belong to the caller. Only one passenger may use the steps.
const TRANSIT=["enter","ride","exit"]

static func advance(g,r,dt,speed):
 var left=dt*speed
 while left>0. and r.index<r.path.size():
  var end=r.path[r.index]
  var p=r.at.move_toward(end,left)
  var delta=p-r.at
  if delta.length_squared()>.000001:
   if not g.traffic_brain.cross_safe(r.at,p):
    r.a.walking=false
    return false
   r.a.yaw=atan2(-delta.x,-delta.z)
   r.a.walking=true
   left-=delta.length()
   r.at=p
  if p.is_equal_approx(end):r.index+=1
  else:break
 return r.index>=r.path.size()

static func rig(g,r):
 if not r.a.m:g.households.cast.build(g,r.a)
 r.m=r.a.m
 r.m.pedestrian=false
 g.households.cast.show_tool(g,r.a,"")
 if r.a.child:r.m.bag.show()
 r.a.on_bus=true

static func ashore(g,r,point):
 var a=r.a
 r.at=point
 if a.m:
  a.m.root.show()
  a.m.root.scale=Vector3.ONE*a.m.profile.height/178.
  a.m.pedestrian=true
  a.m.grounded=[null,null]
 a.on_bus=false
 r.m=null

static func update(g,r,dt,service):
 var p=g.passengers
 if r.state=="ride":
  # Keep the ticket active on distant stretches without evaluating an
  # articulated pose every physics tick on the other side of the district.
  if g.bus.position.distance_squared_to(g.actor.position)>80.*80. and g.stop_idx!=r.alight:
   r.m.root.hide()
   r.at=g.bus.position
   return false
  r.m.root.show()
  p.seat_pose(r,dt)
  if g.stop_idx==r.alight and p.try_exit(r):service.crossing=r
 else:
  g.bus_wait=maxf(g.bus_wait,1.4)
  p.move_rider(r,dt)
  if r.state=="ride":service.crossing=null
  elif r.state=="walk":
   service.crossing=null
   service._arrived(g,r,r.stop)
   return true
 r.at=r.m.root.position
 return false
