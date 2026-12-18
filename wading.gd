extends RefCounted

# Axle immersion tolerances in metres. These are gameplay estimates for
# the modelled air intakes, not road-going wading ratings.
const LIMIT={
 "scooter":.19,"bullet":.28,"auto":.25,"pinkauto":.25,
 "taxi":.32,"saloon":.29,"matador":.4,"jeep":.49,
 "lorry":.62,"classic":.6,"goods":.64,"bus":.55,"privatebus":.52
}
const Guard=preload("res://separation.gd")
var depth=0.
var stalled=false
var _body_id=0
var _dry=[]
var _next_splash=0.
var _edge=0
var _spray=null

func _clear(id=0):
 depth=0.
 stalled=false
 _dry.clear()
 _body_id=id
 _next_splash=0.
 if is_instance_valid(_spray):_spray.emitting=false

func _body(g):
 match g.mode:
  "jeep":return g.jeep
  "drive":return g.loan.body
  "moto":return g.riding.active.art if g.riding.active and g.riding.active.state=="ride" else null
 return null

func _model(g):
 if g.mode=="drive":return g.loan.key
 if g.mode=="moto":return g.riding.active.kind
 return "jeep"

func prompt(g):
 if not _body_id or depth<=0. or not g.mode in ["moto","jeep","drive"]:return ""
 if stalled:return "Engine flooded   ·   R   Recover"
 return "Water %d cm   ·   Back out or R to recover"%maxi(1,roundi(depth*100.))

func request(g,key):
 if depth<=0. or key not in [KEY_R,KEY_I,KEY_E,KEY_X,KEY_U,KEY_Q]:return false
 var vehicle=_body(g)
 if not vehicle or _body_id!=vehicle.get_instance_id():return false
 if key==KEY_I and not stalled:return false
 if key==KEY_R:
  if not _tow(g,vehicle):
   _clear()
   g.rescue()
  return true
 g.message("Recover with R before restarting." if stalled else "Reverse to dry ground or press R for recovery.",1.7)
 return true

func _tow(g,vehicle):
 # Restore an actual, recently driven pose and verify it is still clear.
 # If every candidate is occupied, use the village's normal rescue.
 var key=_model(g)
 for safe in _dry:
  var p=safe.origin
  var course=atan2(safe.basis.z.x,safe.basis.z.z)
  if g.mode=="drive":
   if g.loan.coach:course+=PI
   if g.loan.contact.obstruction(p,course)!="":continue
  else:
   if not Guard.parking_clear(g,vehicle,key,p,course):continue
   var occupied=false
   for person in g.cast:
    if person==g.hero or not person.root.visible:continue
    if person.root.position.distance_squared_to(p)<5.3:occupied=true;break
   if occupied:continue
  vehicle.global_transform=safe
  if g.mode=="drive":
   var l=g.loan
   l.dyn.impact()
   l.dyn._off("Off")
   l.dyn.steer=0.
   l.contact.first_step=true
   l.contact.velocity=Vector3.ZERO
   l.contact.advance(0.,l.dyn)
   l.blocker.global_transform=vehicle.global_transform
   g.actor.position=l.art.to_global(l.driver.seat)
  elif g.mode=="moto":
   var m=g.riding.active
   m.speed=0.
   m.running=false
   m.steer=0.
   m.lean=0.
   m.yaw=course
   m.reverse=0.
   m.gear=1
   g.riding.align_chassis(g,m)
   g.actor.position=vehicle.position
  else:
   g.jeep.linear_velocity=Vector3.ZERO
   g.jeep.angular_velocity=Vector3.ZERO
   g.jeep.brake=45.
   g.jeep.engine_force=0.
   g.motor.stop()
   g.engine_on=false
   g.motor.gear=1
   g.car_velocity=0.
   g.actor.position=g.jeep.to_global(Vector3(-.331,-.015,.081))
  g.speed=0.
  g.yaw=course+PI
  g.message("Back on dry ground   ·   I   Restart engine",3.5)
  _clear()
  return true
 return false

func _checkpoints(body):
 if not _dry.is_empty() and body.position.distance_squared_to(_dry.front().origin)<.81:return
 _dry.push_front(body.global_transform)
 if _dry.size()>12:_dry.pop_back()

static func immersion(g,q):
 if g.crossing_at(q.x,q.z):return 0.
 return g.river_depth(q.x,q.z)

static func drag(v,depth0,limit,dt):
 # Dynamic pressure grows with speed squared. More shell area enters
 # the water as immersion increases. Integrate the drag term exactly.
 var ratio=clampf(depth0/limit,0.,2.)
 return v/(1.+dt*ratio*(.36+.49*absf(v)))

func tick(g,dt):
 var body=_body(g)
 if not body or not g.board.is_empty():
  if _body_id:_clear()
  return
 var id=body.get_instance_id()
 if id!=_body_id:_clear(id)
 var p=body.position
 if p.x< -15. or p.x>73.:
  _checkpoints(body)
  return
 var key=_model(g)
 var points=[]
 if g.mode=="drive":
  for w in g.loan.contact.hubs:points.append(w.node.global_position)
 elif g.mode=="moto":
  var m=g.riding.active
  points=[m.front.global_position,m.rear.global_position]
 else:
  for w in g.tires:points.append(w.global_position)
 var max_depth=0.
 var splash=p
 var clear=true
 for q in points:
  var wet=immersion(g,q)
  if wet>max_depth:
   max_depth=wet
   splash=q
  if wet>0. or g.tyre_height(q.x,q.z)<-.025:clear=false
 if clear and not stalled and body.global_basis.y.y>.91:_checkpoints(body)
 depth=max_depth
 if depth<=0. and not stalled:
  if is_instance_valid(_spray):_spray.emitting=false
  _next_splash=0.
  return
 # A fast entry can leave a wheel airborne for a frame after stalling.
 var limit=LIMIT[key]
 if stalled:depth=maxf(depth,limit)
 if depth>=limit and not stalled:
  stalled=true
  g.message("Water reached the intake. Press R to recover.",3.5)
 _effects(g,dt,splash,absf(g.speed))
 if g.mode=="drive":
  var d=g.loan.dyn
  d.speed=drag(d.speed,depth,limit,dt)
  d.lateral=drag(d.lateral,depth,limit,dt)
  if stalled:
   d._off("Flooded")
   d.speed=move_toward(d.speed,0.,dt*7.)
   d.lateral=move_toward(d.lateral,0.,dt*7.)
   if absf(d.speed)<.1:d.impact()
  g.speed=d.speed
 elif g.mode=="moto":
  var m=g.riding.active
  m.speed=drag(m.speed,depth,limit,dt)
  if stalled:
   m.running=false
   m.speed=move_toward(m.speed,0.,dt*6.)
   m.reverse=0.
  g.speed=m.speed
 else:
  var v=g.jeep.linear_velocity
  var horizontal=Vector3(v.x,0.,v.z)
  var s=drag(horizontal.length(),depth,limit,dt)
  if stalled:
   g.motor.stop("Flooded")
   g.jeep.engine_force=0.
   g.jeep.brake=42.
   g.engine_on=false
   s=move_toward(s,0.,dt*7.)
  # Apply a resisting force, never overwrite the suspension impulses
  # that VehicleBody3D has already accumulated for this step.
  var force=(horizontal.normalized()*s-horizontal)*g.jeep.mass/maxf(dt,.001)
  g.jeep.apply_central_force(force)
  g.car_velocity=g.jeep.linear_velocity.dot(g.jeep.global_basis.z)
  g.speed=g.car_velocity

func _effects(g,dt,splash,speed):
 splash.y=-.225
 _next_splash-=dt
 if speed<.27 or depth<.011:
  if is_instance_valid(_spray):_spray.emitting=false
  return
 if _next_splash<=0.:
  _next_splash=clampf(.61/maxf(1.,speed),.17,.52)
  _edge=1-_edge
  if g.water_mat:g.water_mat.set_shader_parameter("blade_in" if _edge==0 else "blade_out",Vector3(splash.x,splash.z,g.water_clock))
  g.contacts.emit(g,"splash",splash,clampf(-13.+speed*1.5,-13.,-3.))
 if not is_instance_valid(_spray):
  _spray=CPUParticles3D.new()
  _spray.amount=48
  _spray.lifetime=.42
  _spray.local_coords=false
  _spray.direction=Vector3.UP
  _spray.spread=71.
  _spray.gravity=Vector3.DOWN*9.81
  _spray.mesh=SphereMesh.new()
  _spray.mesh.radius=.026
  _spray.mesh.height=.073
  _spray.scale_amount_min=.34
  _spray.scale_amount_max=1.
  _spray.mesh.material=StandardMaterial3D.new()
  _spray.mesh.material.albedo_color=Color("bbe0d7")
  _spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  g.add_child(_spray)
 _spray.emitting=true
 _spray.position=splash
 _spray.initial_velocity_max=clampf(speed*.63,.51,3.9)
 _spray.initial_velocity_min=_spray.initial_velocity_max*.4
