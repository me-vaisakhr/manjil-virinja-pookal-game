extends RefCounted
# Shared by the physical Jeep, swept manual drives, two-wheelers and traffic.
# Probes never enter this file. Only committed movement can create an incident.
const Contact=preload("res://impact_contact.gd")
const Hull=preload("res://separation.gd")
const U=Vector3.UP
var station=preload("res://police_station.gd").new()
var people=preload("res://pedestrian_response.gd").new()
var cases=preload("res://road_cases.gd").new()
var recovery=preload("res://road_recovery.gd").new()
var aid=preload("res://road_aid.gd").new()
var warrant=preload("res://road_warrant.gd").new()
var custody_time=-1.
var caption=""
var last={}
var cooldown={}
var debris={}
var velocity=Vector3.ZERO
var nearby=0.
var startled={}
var clock=0.

func setup(g):station.setup(g)
func alert():return warrant.alert(self)
func cinematic(g,dt):warrant.cinematic(g,self,dt)
func snapshot():
 var state=cases.snapshot()
 state.recovery=recovery.snapshot()
 state.grace=warrant.grace
 return state

func restore(data):
 cases.restore(data)
 if data is Dictionary and typeof(data.get('grace')) in [TYPE_INT,TYPE_FLOAT]:warrant.grace=clampf(data.grace,0.,60.)
 recovery.restore(data.get("recovery") if data is Dictionary else null)
func prompt(g):return cases.prompt(g,self)
func use(g):cases.use(g,self)

func _unit(node,art,key,speed,car=null):
 return {"node":node,"art":art,"key":key,"velocity":art.global_basis.z*speed,"car":car}

func _vehicle(g,node):
 if not is_instance_valid(node):return null
 if node==g.jeep:
  var j=_unit(node,g.jeep_art,"jeep",0.)
  j.velocity=node.linear_velocity
  return j
 if node==g.bus or node==g.bus_body:return _unit(g.bus,g.bus_art,g.service_model,g.bus_speed,g.traffic_brain.coach)
 if node==station.jeep or node==station.collider:return _unit(station.jeep,station.art,"jeep",station.speed,station.car if station.phase in ["driving","returning"] else null)
 if node==g.bicycle:return _unit(node,node.get_node("Bike"),"bike",-g.speed if g.mode=="bike" else 0.)
 for m in g.riding.machines:
  if node==m.art or node==m.blocker:return _unit(m.art,m.art,m.kind,m.speed)
 for list in [g.traffic,g.traffic_brain.commuters]:
  for car in list:
   if node==car.body or node==car.get("collider"):
    if g.loan.active and g.loan.body==car.body:return _unit(car.body,car.art,car.model,g.loan.dyn.speed,car)
    return _unit(car.body,car.art,car.model,car.vel,car)
 return null

func _apply(g,unit,world,relative,paint,amount):
 var slot="npc_"+str(unit.node.get_instance_id())
 var player=true
 if unit.node==g.jeep:slot="jeep"
 elif unit.node==g.bicycle:slot="bike"
 elif unit.key in ["scooter","bullet"]:slot=unit.key
 elif g.loan.active and unit.art==g.loan.art:slot=g.loan.slot
 else:player=false
 var info=Contact.record(unit.key,unit.art,world,relative,paint)
 info.paired=true
 info.speed*=amount
 info.transient=not player
 if g.damage.hit(g,slot,unit.key,unit.art,info.speed,0.,"Collision",info):
  recovery.hit_vehicle(g,unit.art,info.speed,unit.car)
  if not player:debris[slot]={"node":unit.node,"until":clock+35.}
 if unit.car and not player:
  unit.car.vel=0.
  # Do not accelerate back into the scene during the driver's recovery.
  var hold=clampf(info.speed*.42,1.,6.)
  if "inertia" in g:hold=maxf(hold,g.inertia.condition(unit.art).remaining)
  unit.car.accident_until=maxf(unit.car.get("accident_until",0.),g.game_time+hold)
  unit.car.next_scan=0.

func _accept(art,other,reason):
 var token=str(art.get_instance_id())+"/"+(str(other.get_instance_id()) if is_instance_valid(other) else reason)
 var before=cooldown.get(token,-1.)
 cooldown[token]=clock+.7
 return before<=clock

# Impact and braking are separate. Share just the normal momentum with
# a 70 kg walker. Tangential travel survives a glancing contact.
static func pedestrian_loss(closing:float,mass_tonnes:float)->float:
 return maxf(0.,closing)*1.08*.070/(maxf(.04,mass_tonnes)+.070)

func committed(g,slot,key,art,reason,raw):
 if reason in ["River bank","Steep ground","Flooded field","District edge","Animal","Dog","Chicken","Pedestrian courtyard",""]:return
 var node=raw.get("other")
 # A sustained contact is one impulse. Repeated sweep samples must not
 # turn a person into a stationary wall while the driver is braking.
 if reason=="Pedestrian" and is_instance_valid(node) and people.active(node):
  raw.walker_hit=true
  if raw.has("chassis"):raw.chassis.walker_brake=true
  elif key=="jeep":g.jeep.set_meta(&"walker_brake",true)
  elif key in ["scooter","bullet","bike"]:
   # The two-wheel integrator reads the old speed on a blocked sweep.
   # Consume a service-braking step here as it cannot integrate freely.
   var v=raw.velocity.length()
   art.set_meta(&"walker_retained",maxf(0.,1.-5.65*art.get_physics_process_delta_time()/maxf(.01,v)))
   art.set_meta(&"walker_brake",true)
  return
 var motion=raw.velocity
 motion.y=0.
 if motion.length_squared()<.12:return
 var walker=reason=="Pedestrian"
 var cart=reason=="Bullock cart"
 if cart:raw.cart=true
 var other=null if walker or cart else _vehicle(g,node)
 var world=Contact.solve(key,art,raw,other)
 motion+=U.cross(world.point-art.global_position)*raw.get("spin",0.)
 var rel=motion-other.velocity if other else motion
 rel.y=0.
 var hit=Contact.record(key,art,world,rel,Contact.paint(other.art if other else null))
 if hit.speed<.28 and (walker or hit.slide<3.2):return
 # The pre-physics sweep sees the vehicle body, while the solver may
 # return a separate collider for that same vehicle. Share one impulse.
 if not _accept(art,other.node if other else node,reason):return
 last={"slot":slot,"reason":reason,"point":hit.point,"speed":hit.speed,"slide":hit.slide}
 if walker:
  var mass=raw.chassis.mass*.001 if raw.has("chassis") else _mass(key)
  if key=="jeep":mass=g.jeep.mass*.001
  if is_instance_valid(node) and people.hit(g,node,motion,hit.speed,world.normal,mass):
   var loss=pedestrian_loss(hit.speed,mass)
   var impulse=world.normal*loss
   last.delta_v=loss
   if raw.has("chassis"):
    var dyn=raw.chassis
    var kick=art.global_basis.inverse()*impulse
    dyn.speed+=kick.z
    dyn.lateral+=kick.x
    dyn.walker_brake=true
    dyn.jolt(hit.point,hit.normal,minf(6.2,hit.speed*.7))
   elif key=="jeep":
    g.jeep.linear_velocity+=impulse
    g.jeep.engine_force=0.
    g.jeep.set_meta(&"walker_brake",true)
    g.car_velocity=g.jeep.linear_velocity.dot(g.jeep.global_basis.z)
   elif key in ["scooter","bullet","bike"]:
    art.set_meta(&"walker_retained",clampf(1.+impulse.dot(motion)/maxf(.01,motion.length_squared()),0.,1.))
    art.set_meta(&"walker_brake",true)
   recovery.hit_walker(g,node,hit.speed)
   cases.open(g,self,"Pedestrian",node.global_position,hit.speed,node,art,true)
   raw.walker_hit=true
  return
 if other:
  # Keep closing speed for the case. Share the impulse between moving
  # machines so a light bike can't crush a loaded bus like a masonry wall.
  var ratio=_mass(other.key)/(_mass(key)+_mass(other.key))
  hit.paired=true
  var reverse={"point":world.point,"normal":-world.normal,"span":world.get("span",0.)}
  _apply(g,other,reverse,-rel,Contact.paint(art),_impulse(1.-ratio))
  hit.speed*=_impulse(ratio)
 if raw.has("chassis"):
  raw.chassis.jolt(hit.point,hit.normal,hit.speed)
  if reason=="Tree or post" and raw.has("box"):
   var half=raw.box[1]
   hit.post=clampf(maxf(half.x,half.y),.055,.32)
 var pos=world.point
 pos.y=art.global_position.y
 if cart:
  g.market_beat.haul.speed=0.
  g.market_beat.haul.cart.set_meta("brake_until",g.game_time+3.)
 var object="Traffic" if other else reason
 if g.damage.hit(g,slot,key,art,motion.dot(art.global_basis.z),0.,object,hit):
  recovery.hit_vehicle(g,art,hit.speed)
 if last.speed>=3. and (cart or other or reason in ["Building","Bus stop","Jetty sign","Bridge rail","Police station"]):
  var kind="Cart damage" if cart else ("Vehicle damage" if other else "Property damage")
  var occupied=other!=null and (other.car!=null or (other.node==station.jeep and station.phase!="station"))
  cases.open(g,self,kind,pos,last.speed,null,art,true,occupied,other.art if other else null)

# Along the contact normal, delta-v = (1+restitution) * closing speed
# times the OTHER vehicle's mass fraction. Keep sliding speed independent.
static func _impulse(share):
 return 1.11*share

static func _mass(key):
 if key in ["bus","privatebus","lorry","classic","goods"]:return 5.
 if key in ["bike","scooter","bullet"]:return .18
 return .55 if key in ["auto","pinkauto"] else 1.

# Physical contact from the solver, using the pre-braking velocity and the
# actual contact point. A tyre touching the road must never become a crash.
func jeep_contacts(g):
 var incoming=velocity
 velocity=g.jeep.linear_velocity
 if incoming.length_squared()<1. or g.jeep.get_contact_count()==0:return
 var s=PhysicsServer3D.body_get_direct_state(g.jeep.get_rid())
 if not s:return
 var best={}
 var strongest=.2
 for i in s.get_contact_count():
  var n=s.get_contact_local_normal(i)
  if absf(n.y)>.72:continue
  n.y=0.
  n=n.normalized()
  var other=s.get_contact_collider_object(i)
  var strength=-(incoming-s.get_contact_collider_velocity_at_position(i)).dot(n)
  if strength<=strongest:continue
  strongest=strength
  best={"point":s.get_contact_local_position(i),"normal":n,"velocity":incoming,"other":other}
  if other==g.walls and other is StaticBody3D:
   var index=other.shape_find_owner(s.get_contact_collider_shape(i))
   if index>=0:
    var shape=other.shape_owner_get_owner(index)
    if shape is CollisionShape3D and shape.shape is BoxShape3D:
     best.building=maxf(shape.shape.size.x,shape.shape.size.z)>4.
 if best:
  var reason="Building" if best.get("building",false) else "Chassis"
  if g.market_beat.working and best.other==g.market_beat.haul.collider:
   reason="Bullock cart"
   best.other=g.market_beat.haul.cart
  committed(g,"jeep","jeep",g.jeep_art,reason,best)

func jeep_walker(g,p,u,q,v):
 if g.jeep.linear_velocity.length_squared()<.12:return
 for group in [g.cast,g.presence.rows]:
  for row in group:
   var node=row.root
   if node==g.hero.root or node.has_meta(&"road_patient_seated") or not node.is_visible_in_tree() or row.get("ride_active",false):continue
   if node.global_position.distance_squared_to(g.jeep.position)>14.:continue
   if Hull.blocks(q,v,Vector2(.905,1.92),Hull.flat(node.global_position),Vector2.RIGHT,Vector2(.33,.33),p,u,.05):
    var touch={"velocity":g.jeep.linear_velocity,"other":node}
    committed(g,"jeep","jeep",g.jeep_art,"Pedestrian",touch)
    return touch.get("walker_hit",false)

func small_wall(g,key,art,motion,p,frame,shape,body):
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=shape
 query.collision_mask=1|2|4
 query.exclude=[body.get_rid()]
 query.transform=Transform3D(frame,p+frame.y*(.495 if key=="bike" else .892))
 var info=g.get_world_3d().direct_space_state.get_rest_info(query)
 var raw={"velocity":motion}
 if info and absf(info.normal.y)<.8:
  raw.normal=Vector3(info.normal.x,0.,info.normal.z).normalized()
  raw.point=info.point
  raw.other=instance_from_id(info.collider_id)
 committed(g,key,key,art,"Obstacle",raw)

func traffic_contact(g,c,me,hit,step):
 if not is_instance_valid(hit.body) or not is_instance_valid(me.body) or step==0.:return
 if g.actor.position.distance_squared_to(c.body.position)>45.*45.:return
 var unit=_vehicle(g,c.body)
 if not unit:return
 var motion=Vector3(-me.x.y,0.,me.x.x)*signf(step)*absf(c.vel)*(-1. if c.get("coach",false) else 1.)
 var world=Contact.plane(me.p,me.x,me.h,hit.p,hit.x,hit.h)
 if hit.person:
  if hit.role in ["dog","hen"] or -motion.dot(world.normal)<.8:return
  if people.active(hit.body) and c.get("walker_brake",false):return true
  if not _accept(unit.art,hit.body,"Pedestrian"):return
  var closing=-motion.dot(world.normal)
  var mass=_mass(unit.key)
  if people.hit(g,hit.body,motion,closing,world.normal,mass):
   c.vel=move_toward(c.vel,0.,pedestrian_loss(closing,mass)*closing/motion.length())
   c.accident_until=g.game_time+clampf(absf(c.vel)*.62,1.2,6.)
   c.walker_brake=true
   recovery.hit_walker(g,hit.body,closing)
   cases.open(g,self,"Pedestrian",hit.body.global_position,closing,hit.body,unit.art,false)
   return true
  return
 var other=_vehicle(g,hit.body)
 if not other:return
 var rel=motion-other.velocity
 var impact=-rel.dot(world.normal)
 if impact<2.35 or not _accept(unit.art,other.node,"Collision"):return
 var share=_mass(other.key)/(_mass(unit.key)+_mass(other.key))
 _apply(g,unit,world,rel,Contact.paint(other.art),_impulse(share))
 _apply(g,other,{"point":world.point,"normal":-world.normal,"span":world.get("span",0.)},-rel,Contact.paint(unit.art),_impulse(1.-share))
 cases.open(g,self,"Vehicle damage",world.point,impact,null,unit.art,false,true,other.art)

func _near(g):
 if absf(g.speed)<4.5:return
 var art
 var key
 match g.mode:
  "drive":
   art=g.loan.art
   key=g.loan.key
  "jeep":
   art=g.jeep_art
   key="jeep"
  "moto":
   art=g.riding.active.art
   key=g.riding.active.kind
  "bike":
   art=g.bicycle
   key="bike"
  _:return
 if not art:return
 var hull=Contact.shape(key,art)
 var front=Vector2(-hull[1].y,hull[1].x)*signf(g.speed)*(-1. if key=="bike" else 1.)
 for group in [g.cast,g.presence.rows]:
  for m in group:
   var r=m.root
   if r==g.hero.root or m.get("ride_active",false) or not r.is_visible_in_tree():continue
   if r.global_position.distance_squared_to(art.global_position)>100. or absf(r.global_position.y-art.global_position.y)>1.7:continue
   var delta=Hull.flat(r.global_position)-hull[0]
   var gap=delta.dot(front)-hull[2].y
   if gap<0. or gap>minf(4.,absf(g.speed)*.48) or absf(delta.dot(hull[1]))>hull[2].x+.73:continue
   var id=r.get_instance_id()
   if not startled.has(id) and people.startle(g,r,art.global_position):startled[id]=clock+5.

func tick(g,dt):
 clock+=dt
 if g.mode!="jeep":velocity=Vector3.ZERO
 station.tick(g,dt)
 cases.tick(g,self,dt)
 warrant.tick(g,self,dt)
 nearby-=dt
 if nearby<=0.:
  nearby=.13
  for set0 in [cooldown,startled]:
   for k in set0.keys():
    if set0[k]<=clock:set0.erase(k)
  for slot in debris.keys():
   var d=debris[slot]
   if not is_instance_valid(d.node) or (d.until<clock and d.node.global_position.distance_squared_to(g.actor.position)>32.*32.):
    g.damage.clear_transient(slot)
    debris.erase(slot)
  _near(g)
 aid.tick(g,self,dt)
 people.tick(g,dt)
 recovery.tick(g,people,dt)
