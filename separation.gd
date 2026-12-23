extends RefCounted

# Signed minimum overlap of planar vehicle hulls. The vehicles' longitudinal
# axes are perpendicular to their respective normalized width axes u and v.
# A negative value leaves clearance on at least one of the four test axes.
static func depth(p:Vector2,u:Vector2,h:Vector2,q:Vector2,v:Vector2,k:Vector2)->float:
 var d=p-q
 var c=absf(u.dot(v))
 var s=absf(u.cross(v))
 return minf(minf(h.x+k.x*c+k.y*s-absf(d.dot(u)),h.y+k.x*s+k.y*c-absf(d.cross(u))),
  minf(k.x+h.x*c+h.y*s-absf(d.dot(v)),k.y+h.x*s+h.y*c-absf(d.cross(v))))

static func overlaps(p:Vector2,u:Vector2,h:Vector2,q:Vector2,v:Vector2,k:Vector2,margin=0.)->bool:
 return depth(p,u,h,q,v,k)>-margin

# World metres from the vehicle parent. Include the mirrors here even
# where the walkable physics hull is narrower than the mirror brackets.
const ENVELOPE={
 "taxi":Vector3(.96,2.17,2.17), "saloon":Vector3(.89,1.98,1.99),
 "auto":Vector3(.68,1.33,1.37), "pinkauto":Vector3(.73,1.33,1.35),
 "matador":Vector3(1.09,2.29,2.32),
 "lorry":Vector3(1.27,2.69,3.48), "classic":Vector3(1.29,2.69,3.48),
 "goods":Vector3(1.27,2.69,3.49),
 "bus":Vector3(1.48,4.43,4.39), "privatebus":Vector3(1.48,4.43,4.39)
}
const SMALL={"jeep":Vector2(.91,1.83),"bike":Vector2(.37,.99),
 "scooter":Vector2(.38,.95),"bullet":Vector2(.40,1.08)}

static func flat(p:Vector3)->Vector2:
 return Vector2(p.x,p.z)

static func axis(course:float)->Vector2:
 return Vector2(cos(course),-sin(course))

# A player can retreat from existing contact, never push farther through it.
static func blocks(p:Vector2,u:Vector2,h:Vector2,q:Vector2,v:Vector2,k:Vector2,old:Vector2,last:Vector2,margin:float=0.)->bool:
 var amount=depth(p,u,h,q,v,k)+margin
 if amount<=.00001:return false
 if old==p and last==u:return true
 var was=depth(old,last,h,q,v,k)+margin
 if amount<was-.000003:return false
 return not (was>0. and amount<=was+.000003 and p.distance_squared_to(q)>old.distance_squared_to(q))

static func body_blocks(p:Vector2,u:Vector2,h:Vector2,other,key,old:Vector2,last:Vector2,margin:float,art=null)->bool:
 if not other.visible:return false
 var q=flat(other.position)
 if p.distance_squared_to(q)>pow(5.4+h.length()+margin,2.):return false
 var v=flat(other.basis.x).normalized()
 var k:Vector2
 if SMALL.has(key):
  k=SMALL[key]
 else:
  var e=ENVELOPE[key]
  var dir=-1. if key in ["bus","privatebus"] else 1.
  q+=Vector2(-v.y,v.x)*((e.z-e.y)*.5*dir)
  k=Vector2(e.x,(e.z+e.y)*.5)
 if art:
  var e=extra_width(art,key,k.x)
  k.x+=e.x
  q+=v*e.y
 return blocks(p,u,h,q,v,k,old,last,margin)

# Use live scene transforms instead of a frame-old physics server snapshot
# when the route controller or player has just changed a vehicle's transform.
static func obstacle(g,body,p:Vector2,u:Vector2,h:Vector2,old:Vector2,last:Vector2,margin:float=.035,contact=null)->String:
 # Borrowed cars, the jeep and two-wheelers share this swept footprint.
 # Check additional streamed walkers at each substep, retaining an escape
 # direction when someone stepped against a parked vehicle.
 var presence=g.get("presence") if body else null
 if presence:
  var reach=h.length()+margin+.44
  var positions=presence.pedestrians(g)
  for i in positions.size():
   var at=flat(positions[i])
   if p.distance_squared_to(at)>reach*reach:continue
   if blocks(p,u,h,at,u,Vector2(.31,.31),old,last,margin):return _found(contact,"Pedestrian",presence.people[i])
 var incidents=g.get("incidents")
 if incidents and incidents.station.jeep and incidents.station.jeep!=body and body_blocks(p,u,h,incidents.station.jeep,"jeep",old,last,margin):
  return _found(contact,"Police Jeep",incidents.station.jeep)
 var market=g.get("market_beat")
 if market and market.working:
  var cart=market.haul.cart
  if blocks(p,u,h,flat(cart.position),flat(cart.basis.x),market.haul.HALF,old,last,margin):return _found(contact,"Bullock cart",cart)
 if g.get("road_life") and g.road_life.active:
  for c in g.traffic_brain.commuters:
   if c.body==body:continue
   var q=flat(c.body.global_position)
   if p.distance_squared_to(q)<100. and blocks(p,u,h,q,flat(c.body.global_basis.x).normalized(),c.half,old,last,margin):return _found(contact,"Local traffic",c.body)
 if g.get("feast"):
  for site in g.feast.sites:
   if p.distance_squared_to(flat(site.position))>42.*42.:continue
   var q=flat(site.to_global(Vector3(0,0,8.)))
   if blocks(p,u,h,q,flat(site.basis.x),Vector2(8.,17.),old,last,margin):return "Pedestrian courtyard"
 for car in g.traffic:
  if car.body!=body and body_blocks(p,u,h,car.body,car.model,old,last,margin,car.art):return _found(contact,car.label,car.body)
 if g.bus!=body and body_blocks(p,u,h,g.bus,g.service_model,old,last,margin,g.bus_art):return _found(contact,"Bus",g.bus)
 if g.jeep!=body and body_blocks(p,u,h,g.jeep,"jeep",old,last,margin,g.jeep_art):return _found(contact,"Jeep",g.jeep)
 if g.bicycle!=body and body_blocks(p,u,h,g.bicycle,"bike",old,last,margin):return _found(contact,"Bicycle",g.bicycle)
 for m in g.riding.machines:
  if m.art!=body and body_blocks(p,u,h,m.art,m.kind,old,last,margin):return _found(contact,m.label,m.art)
 return ""

# Supply identity only to callers committing movement. Clearance, parking
# and driver planning queries remain read-only.
static func _found(contact,label,other)->String:
 if contact!=null:contact.other=other
 return label

static func passage(g,body,kind:String,pos:Vector3,course:float,original:Vector3,yaw:float,margin:float=.035,contact=null)->bool:
 var origin=flat(original)
 var destination=flat(pos)
 var previous=axis(yaw)
 var delta=wrapf(course-yaw,-PI,PI)
 var h=SMALL[kind]
 var steps=maxi(1,ceili((origin.distance_to(destination)+absf(delta)*h.length())/.115))
 for i in steps:
  var t=float(i+1)/steps
  var p=origin.lerp(destination,t)
  var u=axis(yaw+delta*t)
  var reason=obstacle(g,body,p,u,h,origin.lerp(destination,float(i)/steps),previous,margin,contact)
  if reason!="":
   if contact!=null:contact.reason=reason
   return false
  previous=u
 return true

static func parking_clear(g,body,key,pos:Vector3,yaw:float)->bool:
 var p=flat(pos)
 var u=axis(yaw)
 return obstacle(g,body,p,u,SMALL[key],p,u,.04)==""

# Use the measured hinge-to-outer-corner distances of the moving leaves.
# Return additional half width and displacement toward the open side.
const LEAVES={
 "taxi":Vector2(.99,.18),"saloon":Vector2(.95,.20),
 "jeep":Vector2(.73,.07),"matador":Vector2(.96,.08),
 "lorry":Vector2(1.04,.11),"classic":Vector2(1.04,.11),"goods":Vector2(1.04,.11)}
static func extra_width(art,key,half_width:float)->Vector2:
 if key in ["bus","privatebus"]:
  # This coach is rotated 180 degrees under the route body. The rear
  # entrance opens toward negative body X. Reserve room for closing too.
  var door=art.get_node("BusDoor")
  if absf(door.rotation.y)<.001:return Vector2.ZERO
  var extra=maxf(0.,door.position.x+.94-half_width)*.5
  return Vector2(extra,-extra)
 if not LEAVES.has(key):return Vector2.ZERO
 var left=0.
 var right=0.
 var extent=LEAVES[key]
 var leaves=["RearL","FrontR"] if key=="taxi" else ["FrontL","FrontR"]
 if key=="matador":leaves.append("CabL")
 for name in leaves:
  var leaf=art.get_node_or_null(NodePath(name))
  if not leaf:continue
  var angle=absf(leaf.rotation.y)
  if angle<.01:continue
  var spread=maxf(0.,absf(leaf.position.x)+sin(angle)*extent.x+cos(angle)*extent.y-half_width)
  if leaf.position.x>0.:left=maxf(left,spread)
  else:right=spread
 return Vector2((left+right)*.5,(left-right)*.5)

static func add_doors(_body,art,obj):
 if not obj:return
 var e=extra_width(art,art.get_meta("fleet_key",""),obj.h.x)
 if e.x>0.:
  obj.h.x+=e.x
  obj.side=e.y
  obj.p+=obj.x*e.y
  obj.r=obj.h.length()
