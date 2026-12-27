extends RefCounted

# A single handover owns a real vehicle, its seat, wheel pivots and collision body.
# The normal route controller yields it until the driver hands it back.
const Separation=preload("res://separation.gd")
const Dynamics=preload("res://road_dynamics.gd")
const Contact=preload("res://wheel_contact.gd")
const Cab=preload("res://cab_driver.gd")
const Sound=preload("res://road_voice.gd")
const COACHES=["bus","privatebus"]
const PERSONAL=["jeep","bike","canoe","bullet","scooter"]
const U=Vector3.UP
var g
var key=""
var body
var art
var blocker
var car
var coach=false
var active=false
var dyn
var contact
var driver
var saved={}
var label=""
var parked=0.
var horn=0.
var beams=[]
var rear
var front
var voice=Sound.new()
var door_request=false
var slot=""
var hold_timer=0.
var camera_lead=0.
var last_warning=""
var entry=0.
var door
var open=false

func setup(game):
 g=game
 voice.setup(g)
 for c in g.traffic:Cab.style_driver(c)

func snapshot():
 if dyn and slot!="":saved[slot]=dyn.snapshot()
 return saved.duplicate(true)

func restore(d):
 if d is Dictionary:saved=d.duplicate(true)

func on_loan(node):
 return body!=null and node==body

func choose(key0):
 if key0 in COACHES:return null
 for c in g.traffic:
  if c.model==key0 and not c.get("hospital_run",false) and not c.has("sand_run") and not c.get("clearing",false) and not c.body.has_meta("clearing"):return c
 return null

func title_for(k):
 for row in preload("res://vehicle_view.gd").RECORDS:
  if row[0]==k:return row[1]
 return k.capitalize()

func exit_studio():
 if g.viewer:
  g.viewer.close()
  g.viewer=null
 g.frozen=false
 g.help=false
 g.show_map=false
 g.dialogue=""
 g.actions=[]
 g.use_view=false
 g.travel_view=false
 g.gaze_return=0.
 g.speech_wait=4.
 if g.hailed:
  g.hailed.hold=0.
  g.hailed.called=false
 g.hailed=null
 g.nearby_car=null
 g.in_house=false
 g.actor.velocity=Vector3.ZERO
 g.left=0.

func can_pick():
 if not g.board.is_empty() or g.passengers.boarding(g.passengers.chosen):return false
 if g.mode=="foot":return true
 return active and stopped() and not (coach and g.passengers.boarding(g.passengers.porter))

func stopped():
 return absf(dyn.speed)<.16 and absf(dyn.lateral)<.18

# The studio is a shortcut to the real machine, including its stored fuel and paint.
func from_studio(k):
 var selected=g.viewer.truck.get("cargo","") if g.viewer and g.viewer.item[0]==k else ""
 if not _take_vehicle(k):return false
 if selected!="" and car:
  g.traffic_brain.jobs.set_load(car,selected,5)
  dyn.set_payload(car.kg)
  label=title_for(k)+" · "+selected.capitalize()
 return true

func _take_vehicle(k):
 if k in COACHES and g.bus.has_meta("clearing") or k=="bike" and g.bicycle.has_meta("clearing") or (k not in PERSONAL and k not in COACHES and not choose(k)):
  g.message("A driver is moving the bicycle. Wait for the road to clear.")
  return false
 if not can_pick():return false
 if k in PERSONAL:
  if body and not release(true):return false
  exit_studio()
  return personal(k)
 if active and k==key:
  exit_studio()
  g.pitch=.27
  return true
 if body and key==k and not active:return begin(key,car,false)
 if body and key!=k and not release(true):return false
 if k in COACHES:
  # Complete any reserved stair transition before moving the bus.
  for j in 600:
   if not g.passengers.boarding(g.passengers.porter):break
   g.passengers.transport_bus(1./60.)
  g.select_service(k)
 return begin(k,choose(k),true)

func personal(k):
 if k=="bike" and g.bicycle.has_meta("clearing"):return false
 var p
 if k in ["bullet","scooter"]:
  for m in g.riding.machines:
   if m.kind!=k:continue
   for s in [1.,-1.]:
    if not g.riding.safe_side(g,m,s):continue
    p=m.art.to_global(preload("res://rider.gd").start(k,s))
    g.leave_vehicle(p)
    g.yaw=m.yaw+PI
    g.pitch=.31
    g.riding.interact(g)
    if g.mode=="moto":return true
   g.leave_vehicle(m.art.to_global(Vector3(1.,0,0)))
   g.message("The seat is blocked. R returns the bikes to the tea shop.")
   return false
 if k=="bike":
  g.leave_vehicle(g.bicycle.position)
  g.mode="bike"
  g.heading=g.bicycle.rotation.y
  g.oars_and_pedals.mount_cycle(g)
  g.yaw=g.heading
  g.pitch=.32
  g.message("W   Pedal      A D   Steer      Space   Brake      E   Park")
 elif k=="canoe":
  p=g.markers.Canoe+U*.014
  g.leave_vehicle(p)
  g.start_board(g.canoe,Vector3(0,.33,0),1.,false,"boat",p,signf(p.x-g.canoe.position.x))
  g.mode="boat"
  g.speed=0.
  g.actor.position=g.canoe.to_global(U*.33)
  g.destination_port=2 if g.passengers.chosen and g.passengers.chosen.kind=="boat" else (g.moored+1)%g.PORTS.size()
  g.heading=0.
  g.yaw=.43
  g.pitch=.247
  g.pos=g.actor.position
  g.message("G   Landing      W S   Paddle      A D   Steer      E   Moor")
 else:
  g.bonnet=false
  g.jeep_art.get_node("FrontL").rotation.y=0.
  p=g.jeep_art.to_global(Vector3(-1.77,0,.02))
  p.y=g.surface_height(p.x,p.z)+.04
  g.leave_vehicle(p)
  g.start_board(g.jeep_art,g.JEEP_SEAT,.844,false,"jeep",p,-1.)
  g.mode="jeep"
  g.motor.gear=1
  g.yaw=g.jeep.rotation.y+PI
  g.pitch=.31
  g.hand_anim=0.
  g.message("W S   Drive      A D   Steer      Space   Brake      V   Cabin      I   Ignition")
 return true

func at_door(c):
 if g.mode!="foot" or not g.board.is_empty():return
 var k=c.model if c else g.service_model
 if c and (c.vel>.03 or not g.near_door(c,g.pos)):return
 if not c and (g.bus_speed>.05 or g.passengers.boarding(g.passengers.porter)):return
 if body and body!=(c.body if c else g.bus) and not release(true):return
 begin(k,c,false)

func begin(k,c,quick):
 if k in COACHES:
  if g.bus.has_meta("clearing"):return false
 elif not c or c.has("sand_run") or c.get("clearing",false) or c.body.has_meta("clearing"):return false
 _release_crew()
 var reentry=key==k and body and not active and (coach or car==c)
 if body and not reentry and not release(true):return false
 if reentry and "bodywork" in g and not g.bodywork.can_enter(g):return false
 if bay:
  g.message("Close the service cover with O before taking the wheel.")
  return false
 if not reentry:
  key=k
  coach=k in COACHES
  car=c
  body=g.bus if coach else c.body
  art=g.bus_art if coach else c.art
  blocker=g.bus_body if coach else c.collider
  label=title_for(k)
  slot=key+("_2" if c and c.driver=="Salim" else "")
  dyn=Dynamics.new()
  dyn.setup(key)
  if car and car.has("kg"):dyn.set_payload(car.kg)
  if saved.has(slot):dyn.restore(saved[slot])
  if coach:
   body.set_meta("borrowed",true)
   g.bus_speed=0.
   g.bus_wait=0.
   g.bus_invited=false
   g.bus_door=0.
   g.bus_panel(art,0.)
  else:
   if not c.body.visible:g.traffic_brain.service(c,true)
   c["borrowed"]=true
   c.hold=0.
   c.called=false
   c.vel=0.
   c.open=0.
   if c.door:c.door.rotation.y=0.
  if coach and "service_contact" in g:g.service_contact.release()
  contact=Contact.new()
  contact.setup(g,key,body,art)
  if quick:
   clear_start()
   contact.setup(g,key,body,art)
  make_lights()
  door=art.get_node_or_null("FrontR")
  open=false
  door_request=false
  g.inertia.states.erase(art)
 elif not dyn.running:dyn.ignition()
 exit_studio()
 if reentry:Cab.occupant(art,true)
 driver=Cab.new()
 driver.setup(g,key,art)
 # A far taxi can be handed over before the next visibility tick.
 # Remove its simplified shell before placing a camera inside it.
 if "distance_lod" in g:g.distance_lod.select_meshes(g)
 active=true
 g.mode="drive"
 g.hero.root.visible=false
 g.speed=0.
 g.yaw=heading()+PI
 g.pitch=.294 if coach else .26
 g.view_dist=11. if coach else 8.
 g.actor.position=art.to_global(driver.seat)
 g.pos=g.actor.position
 blocker.global_transform=body.global_transform
 parked=0.
 hold_timer=0.
 camera_lead=0.
 door_request=false
 open=false
 entry=.34
 if not dyn.running and dyn.crank<=0. and dyn.fuel>.01:dyn.ignition()
 driver.tick(.016,dyn,false)
 g.message("W S   Drive     A D   Steer     Space   Brake     V   Cab     T   Gears     E   Park",4.2)
 g.update_goal()
 g.update_prompt()
 camera(.04)
 return true

func heading():
 return atan2(art.global_basis.z.x,art.global_basis.z.z)

# Garage transfers favour an open lane in the player's current district.
# Check both travel directions along Keralam's left-hand traffic pattern.
func lane_points():
 var places=[]
 var at=g.actor.position
 if absf(at.x)>62. or absf(at.z)>65.:
  var nearest=INF
  var cross_road=false
  var street=0
  for i in g.SPINES.size():
   var d=absf(at.x-g.road_x(i,at.z))
   if d<nearest:
    nearest=d
    street=i
    cross_road=false
   d=absf(at.z-g.road_z(i,at.x))
   if d<nearest:
    nearest=d
    street=i
    cross_road=true
  for step in [0.,15.,-15.,28.,-28.,42.,-42.,60.,-60.]:
   places.append([street,cross_road,(at.x if cross_road else at.z)+step])
 for z in [18.,4.,-24.,-34.,31.,-1.,-17.,10.,24.,-29.,-39.,-5.,-83.,85.,-115.,115.,-160.,159.,-225.,222.]:
  places.append([2,false,z])
 return places

func clear_start():
 var best=null
 var best_score=-1.
 for row in lane_points():
  var i=row[0]
  var t=row[2]
  var point:Vector3
  var path:Vector3
  if row[1]:
   point=Vector3(t,0,g.road_z(i,t))
   path=Vector3(3.6,0,g.road_z(i,t+1.8)-g.road_z(i,t-1.8))
  else:
   point=Vector3(g.road_x(i,t),0,t)
   path=Vector3(g.road_x(i,t+1.8)-g.road_x(i,t-1.8),0,3.6)
  if not g.in_region(point.x,point.z,19.):continue
  for sign0 in [-1.,1.]:
   var axis=path.normalized()*sign0
   var angle=atan2(axis.x,axis.z)
   var p=point+U.cross(axis)*1.63
   p.y=g.surface_height(p.x,p.z)+(.03 if coach else .49)
   var u=Separation.axis(angle)
   var center=Separation.flat(p+axis*contact.offset)
   if Separation.obstacle(g,body,center,u,contact.half_size,center,u,1.28)!="":continue
   if contact.obstruction(p,angle)!="" or not contact._ground(p,angle):continue
   # Reserve a little room for the driver to steer as they pull away.
   var clear=0.
   for j in range(1,21):
    var q=p+axis*(.5*j)
    if contact.obstruction(q,angle)!="" or not contact._ground(q,angle):break
    if j<10 and (contact.obstruction(q,angle+.055)!="" or contact.obstruction(q,angle-.055)!=""):break
    clear=j*.5
   if clear>best_score:
    best_score=clear
    best=Transform3D(Basis(U,angle+(PI if coach else 0.)),p)
   if clear>=10.:break
  if best_score>=10.:break
 if best:body.global_transform=best

func make_lights():
 if coach:
  front=g.lamp_pair(art,Vector3(.943,.891,3.489) if key=="bus" else Vector3(.918,.759,3.498),.086,Color("ffedc1"))
  rear=g.lamp_pair(art,Vector3(.90,.914,-5.168),.037,Color("fd402b"))
 else:
  front=car.front
  rear=car.rear
 var loc=front.get_child(0).position
 for side in ([-1.,1.] if loc.x>.01 else [0.]):
  var light=SpotLight3D.new()
  light.position=Vector3(loc.x*side,loc.y,loc.z+.117)
  light.rotation=Vector3(-.097,PI,0)
  light.spot_range=23.
  light.spot_angle=27.
  light.light_color=Color("ffe4aa")
  light.light_energy=4.2
  light.visible=false
  art.add_child(light)
  beams.append(light)
func sync_lights():
 var lit=dyn.lamps and dyn.charge>.015 and active
 for light in beams:light.visible=lit
 front.visible=lit
 rear.visible=active and (dyn.braking or lit)


# Rotate the route steering into the actual heading on return. Rejoin only
# at a free point so that traffic cannot appear on top of another vehicle.
func available(p,course,margin):
 var h=contact.half_size
 var u=Separation.axis(course)
 var origin=Separation.flat(p)+Vector2(-u.y,u.x)*contact.offset
 if Separation.obstacle(g,body,origin,u,h,origin,u,margin)!="":return false
 if contact.obstruction(p,course)!="":return false
 # A returning vehicle should not suddenly appear in the player's path.
 if Separation.flat(g.actor.position).distance_to(origin)<h.length()+2.:return false
 return true

func release(force=false):
 if not body:return true
 var target=-1.
 # Prefer ample space for a driver to merge. If every preferred gap is
 # occupied, recheck the actual hull. A forced handover never drops a
 # vehicle into another one at the route origin.
 for margin in ([3.,.45] if force else [3.]):
  if coach:
   for i in g.traffic_brain.service12.nearest(g,body.position):
    var course=g.traffic_brain.service12.yaw(i)+PI
    if available(g.route[i],course,margin):
     target=i
     break
  else:
   var length=car.path.get_baked_length()
   for i in 64:
    var d=fposmod(car.d+length*i/64.,length-1.)
    var here=car.path.sample_baked(d)
    var f=car.path.sample_baked(d+1.)-here
    if available(here,atan2(f.x,f.z),margin):
     target=d
     break
  if target>=0.:break
 if target<0.:
  if force:
   g.message("The route is blocked. Waiting for a safe gap.")
  return false
 if "bodywork" in g:g.bodywork.release(g)
 if active:disengage()
 if bay:
  bay.clear()
  bay=null
 contact.clear()
 Cab.occupant(art,true)
 if coach:
  body.remove_meta("borrowed")
  g.traffic_brain.reset(g.traffic_brain.coach)
  g.stop_idx=int(target)
  g.traffic_brain.coach.d=g.traffic_brain.stops[g.stop_idx]
  body.position=g.route[g.stop_idx]
  body.rotation=Vector3(0,g.traffic_brain.service12.yaw(g.stop_idx),0)
  g.bus_door=0.
  g.bus_panel(art,0.)
  g.bus_speed=0.
  g.bus_wait=4.8
  g.passengers.last_stop=-1
  front.queue_free()
  rear.queue_free()
 else:
  g.traffic_brain.reset(car)
  car.d=target
  car["borrowed"]=false
  car.vel=0.
  car.hold=.7
  car.stopped=true
  body.position=car.path.sample_baked(target)
  var f=car.path.sample_baked(target+1.)-body.position
  body.rotation=Vector3(0,atan2(f.x,f.z),0)
  if door:door.rotation.y=0.
 if art.has_node("Steering"):art.get_node("Steering").basis=Basis.IDENTITY
 blocker.global_transform=body.global_transform
 for light in beams:light.queue_free()
 beams.clear()
 g.inertia.states.erase(art)
 key=""
 slot=""
 body=null
 art=null
 car=null
 coach=false
 blocker=null
 contact=null
 dyn=null
 driver=null
 door=null
 return true

func disengage():
 saved[slot]=dyn.snapshot()
 active=false
 voice.stop()
 if dyn.running or dyn.crank>0.:dyn.ignition()
 dyn.impact()
 driver.clear()
 driver=null
 if door:door.rotation.y=0.
 if coach:
  g.bus_door=0.
  g.bus_panel(art,0.)
  g.bus_wait=0.
  g.bus_speed=0.
 if car:car.vel=0.
 Cab.occupant(art,false)
 sync_lights()
 g.travel_view=false
 g.hero.root.visible=true
 g.hero.root.scale=Vector3.ONE*(g.hero.profile.height/178.)
 g.mode="foot"
 g.speed=0.
 g.pitch=.29
 g.gaze_return=0.
 parked=0.

func nearest_stop():
 var d=3.8
 var idx=-1
 for i in g.route.size():
  var f=g.route[i]-body.position
  f.y=0.
  if f.length()<d and art.global_basis.z.dot(g.traffic_brain.service12.forward(i))>.71 and absf(f.dot(art.global_basis.x))<1.15:
   d=f.length()
   idx=i
 return idx

func park():
 if not stopped():g.message("Brake to a stop before stepping out.",1.7);return
 if coach and g.passengers.boarding(g.passengers.porter):g.message("Wait for the steps to clear.");return
 var p=landing()
 if p==null:
  g.message("Leave some space beside the cab, or use R to return to the shop.")
  return
 var facing=heading()
 disengage()
 g.leave_vehicle(p)
 g.yaw=facing+PI
 g.message("E   Drive again     O   Open "+preload("res://service_bay.gd").HINGES[key][3]+"     U   Service",4.)
 g.save_game()

func landing():
 var dims=blocker.get_child(0).shape.size
 var world=g.get_world_3d().direct_space_state
 var space=PhysicsShapeQueryParameters3D.new()
 space.shape=g.actor.get_child(0).shape
 space.collision_mask=1|2|4|16
 var seat_z=driver.seat.z
 for side in ([1.,-1.] if coach else [-1.,1.]):
  for z in ([g.bus_entry(art),g.bus_entry(art)+.6,g.bus_entry(art)-.6,seat_z] if coach else [seat_z,seat_z-.65,seat_z+.7,0.]):
   for dx in [.74,1.08,1.44]:
    var v=art.to_global(Vector3(side*(dims.x*.5+dx),0,z))
    var hit=world.intersect_ray(PhysicsRayQueryParameters3D.create(v+U*.95,v-U*1.9,1))
    if not hit or hit.normal.y<.76 or absf(hit.position.y-v.y)>1.01:continue
    var p=hit.position
    if not g.riding.dry(g,p):continue
    var q=Separation.flat(p)
    if Separation.obstacle(g,body,q,Vector2.RIGHT,Vector2(.34,.34),q,Vector2.RIGHT,.08)!="":continue
    space.transform=Transform3D(Basis.IDENTITY,p+U*.928)
    if not world.intersect_shape(space,1).is_empty():continue
    var clear=true
    for w in g.walker:
     if w.m.root.position.distance_to(p)<.73:clear=false
    if clear:return p+U*.05
 return null

func near():
 if not body or active or g.mode!="foot":return false
 var r=blocker.get_child(0)
 var p=r.to_local(g.actor.position)
 var d=r.shape.size*.5
 return absf(p.x)<d.x+1.82 and absf(p.y)<d.y+1.55 and absf(p.z)<d.z+.87

func control(code):
 if code==KEY_E:park()
 elif code==KEY_R:g.rescue()
 elif code==KEY_V:
  detail=0
  g.travel_view=not g.travel_view
  g.pitch=.233 if g.travel_view else .274
  g.yaw=heading()+PI
  g.gaze_return=0.
 elif code==KEY_C:
  detail=0
  g.travel_view=false
  g.pitch=.28
  g.dist=3.15 if g.dist>6. else (8.4 if g.dist>4. else 5.05)
 elif code==KEY_L:dyn.lamps=not dyn.lamps
 elif code==KEY_I:
  dyn.ignition()
  g.message(dyn.status,1.1)
 elif code==KEY_T:
  dyn.automatic=not dyn.automatic
  g.message("Auto   ·   W forward, S brake then reverse" if dyn.automatic else "Manual   ·   J down, K up through R  N  1     W throttle     S brake",3.4)
 elif code in [KEY_J,KEY_K] and not dyn.automatic:
  if not dyn.change(dyn.gear+(1 if code==KEY_K else -1)):g.message("Gear unavailable at this speed.",1.3)
 elif code==KEY_U:
  if not stopped() or dyn.running or dyn.crank>0.:g.message("Stop and turn the ignition off with I for service.")
  else:
   dyn.service()
   if "damage" not in g or not g.damage.repair(g,slot):g.message("Tank full and battery charged. I starts the engine.")
   g.save_game()
 elif code==KEY_B and horn<=0.:
  horn=.6
  g.bell_lock=2.
  voice.honk(g,key)
 elif code==KEY_X:
  if not stopped():g.message("Stop before opening a door.",1.25)
  elif coach:
   if g.passengers.boarding(g.passengers.porter):g.message("Wait for the last step.")
   elif not door_request and not coach_door_clear():
    g.message("Leave room for the rear bus door.",1.65)
   else:
    door_request=not door_request
    if door_request and nearest_stop()<0:g.message("Park at a marked stop to pick up passengers.")
  elif door:
   if open:open=false
   elif door_clear():open=true
   else:g.message("Another vehicle is too close to the door.",1.65)
  else:g.message("Open-sided cab",1.)

func coach_door_clear():
 var hinge=Separation.flat(art.get_node("BusDoor").global_position)
 var u=Separation.axis(heading())
 var p=hinge+u*.47
 return Separation.obstacle(g,body,p,u,Vector2(.51,.95),p,u,.10)==""

func door_clear():
 var hinge=Separation.flat(door.global_position)
 var u=Separation.axis(heading())
 var depth=Separation.LEAVES[key].x
 var p=hinge-(u+Vector2(-u.y,u.x))*depth*.5
 return Separation.obstacle(g,body,p,u,Vector2.ONE*(depth*.5+.08),p,u,.12)==""

func update_doors(dt):
 if coach:
  var boarding=g.passengers.boarding(g.passengers.porter)
  var stop=nearest_stop()
  if stop>=0 and stopped():g.stop_idx=stop
  if boarding:door_request=true
  var old=g.bus_door
  g.bus_door=move_toward(g.bus_door,1. if door_request else 0.,dt*1.95)
  g.bus_wait=2.5 if (stop>=0 and door_request and stopped()) else 0.
  g.bus_panel(art,g.bus_door)
  art.get_node("ConductorHead").rotation.y=lerp_angle(art.get_node("ConductorHead").rotation.y,1.35 if door_request else -.37,dt*4.)
  if door_request and old<.95 and g.bus_door>=.95:g.sound(447.,.21,.72,.12)
  return boarding or g.bus_door>.002 or door_request
 if door:
  door.rotation.y=move_toward(door.rotation.y,1.08 if open else 0.,dt*2.6)
  return open or absf(door.rotation.y)>.002
 return false

func idle(dt):
 if g.mode!="jeep" or not g.board.is_empty():_release_jeep()
 if g.mode not in ["ride","bus"]:_release_crew()
 if view_mode!=g.mode:detail=0
 if not body or active:return
 # The stopped motor sheds residual heat. An electric fan draws power
 # if its switch was still closed when the engine stopped.
 if dyn.temp>29. or dyn.fan:
  dyn.temp=move_toward(dyn.temp,29.,dt*(1.92 if dyn.fan else .61))
  if dyn.fan:
   dyn.charge=maxf(0.,dyn.charge-dt*.0038)
   if dyn.temp<84. or dyn.charge<.015:dyn.fan=false
 if bay:
  if bay.changed():
   bay.clear()
   bay=null
  else:
   bay.advance(dt,dyn)
   if not bay.opened and bay.amount<=0.:
    bay.clear()
    bay=null
 parked+=dt
 if parked>3. and g.actor.position.distance_to(body.position)>23. and g.board.is_empty():
  release()

func step(dt,move,brake):
 horn=maxf(0.,horn-dt)
 entry=maxf(0.,entry-dt)
 var held=update_doors(dt)
 var was=dyn.running
 var axis=move.y if not held else 0.
 dyn.condition_loss=g.damage.loss(slot) if "damage" in g else 0.
 if dyn.condition_loss>=1. and (dyn.running or dyn.crank>0.):dyn._off("Needs repair")
 dyn.update(dt,axis,-move.x,brake or held,g.weather_amount,contact.grade,contact.grip)
 if was and not dyn.running:g.message(dyn.status+"   ·   I to start or U to service when stopped.")
 if held and absf(move.y)>.01 and g.left<.2:g.message("Close the door with X before pulling away.",1.6)
 var approach=dyn.speed
 contact.advance(dt,dyn)
 if contact.blocked!="":
  if last_warning!=contact.blocked or hold_timer<=0.:
   last_warning=contact.blocked
   g.message(last_warning+"   ·   Steer clear or back away",1.4)
   hold_timer=2.
  if g.get("incidents"):
   g.incidents.committed(g,slot,key,art,contact.blocked,contact.impact)
   if contact.blocked=="Pedestrian" and not contact.impact.get("walker_hit",false):dyn.impact()
  elif "damage" in g:g.damage.hit(g,slot,key,art,approach,dyn.steer,contact.blocked)
 hold_timer=maxf(0.,hold_timer-dt)
 if car:car.vel=absf(dyn.speed)
 else:g.bus_speed=absf(dyn.speed)
 blocker.global_transform=body.global_transform
 g.actor.position=art.to_global(driver.seat)
 g.speed=dyn.speed
 # A sudden stop should not snap the chase camera a metre backwards.
 camera_lead=lerpf(camera_lead,clampf(dyn.speed*.078,-.65,1.22),1.-exp(-dt*8.))
 sync_lights()
 if g.gaze_return<=0.:g.yaw=lerp_angle(g.yaw,heading()+PI,1.-exp(-dt*5.1))

func camera(dt):
 var height=2.2 if coach else (1.42 if dyn.mass>3000. else (.79 if key=="matador" else .59))
 var a=g.yaw
 var incline=g.pitch
 var f=Vector3(-sin(a)*cos(incline),-sin(incline),-cos(a)*cos(incline))
 if g.travel_view:
  var eyes=art.to_global(driver.eye)
  g.cam.position=eyes
  g.cam.look_at(eyes+f)
  return
 var pivot=body.global_position+U*height+art.global_basis.z*camera_lead
 var length=(4.9 if coach else (3.47 if dyn.mass>3000. else 1.8))+g.dist
 if g.sight.drive(g,pivot,f,length,dt,contact.chassis_length*.55+.4):
  g.cam.position=art.to_global(driver.eye)
  g.cam.look_at(g.cam.position+f)
  driver.tick(0.,dyn,true)


var jeep_cab
var host
var detail=0
var canonical=Vector2.ZERO
var view_mode=""
var bay=null

func _release_jeep():
 if jeep_cab:
  jeep_cab.clear()
  jeep_cab=null

func _release_crew():
 if host:
  host.clear()
  host=null

func crew_tick(dt):
 if g.mode=="jeep" and g.board.is_empty():
  if not jeep_cab:
   jeep_cab=Cab.new()
   jeep_cab.jeep(g)
  jeep_cab.update_jeep(dt,g.travel_view and detail==0)
 else:_release_jeep()
 # Only replace the baked driver in the passenger's own vehicle. Distant
 # traffic keeps its cheaper batched occupants and shared source meshes.
 var van=g.ride if g.mode=="ride" else null
 var bus=g.mode=="bus"
 var target=g.bus_art if bus else (van.art if van else null)
 if host and host.art!=target:_release_crew()
 if not target:return
 if van and (van.get("clearing",false) or van.body.has_meta("clearing")):
  _release_crew()
  Cab.occupant(target,false)
  return
 if not host:
  host=Cab.new()
  host.setup(g,g.service_model if bus else van.model,target,"Rajan Nair" if bus else van.driver)
 var speed=g.bus_speed if bus else van.vel
 var steer=g.bus_steer
 if van:
  steer=0.
  for tyre in van.roll:
   if tyre.position.z>.25:
    steer=atan2(-tyre.basis.x.z,tyre.basis.x.x)
    break
  if host.last_axis.length_squared()>.1 and speed>.07:
   var angle=host.last_axis.signed_angle_to(target.global_basis.z.normalized(),U)
   var wb=Dynamics.AXLES[van.model][0]-Dynamics.AXLES[van.model][1]
   # The route is sampled by distance. Recover yaw rate through shallow
   # bends even when the short look-ahead crosses a path knot.
   if absf(angle)<.19 and absf(angle)>.00002:
    steer=lerpf(steer,clampf(atan(wb*angle/maxf(.001,dt*speed)),-.59,.59),.53)
  host.last_axis=target.global_basis.z.normalized()
 var stop=absf(speed)<.08 or (van and van.get("brake_lit",false))
 host.traffic(dt,speed,steer,stop,g.atmosphere.night>.55)

func jeep_camera():
 g.hero.root.show()
 g.hero.head.hide()
 var eye=g.jeep_art.to_global(jeep_cab.eye) if jeep_cab else g.seat_frame()*Vector3(0,.864,-.062)
 g.cam.position=eye
 var tilt=g.pitch+.167
 g.cam.look_at(eye+Vector3(-sin(g.yaw)*cos(tilt),-sin(tilt),-cos(g.yaw)*cos(tilt)))

func toggle_controls():
 view_mode=g.mode
 var bullet=g.mode=="moto" and g.riding.active and g.riding.active.kind=="bullet"
 detail=(detail+1)%(4 if bullet else 3)
 if g.mode=="moto" and detail>0:
  if bullet:g.message(["","Handlebars   ·   Z   Gear pedal","Gear pedal   ·   Z   Brake pedal","Brake pedal   ·   Z   Road"][detail],.9)
  else:g.message("Handlebars   ·   Z   Brake pedal" if detail==1 else "Brake pedal   ·   Z   Road",.9)
 elif detail==0:g.message("Back to the road",1.1)
 elif detail==1:g.message("Cab   ·   Z   Footwell",.9)
 else:g.message("Footwell   ·   Z   Road",.9)

func controls_camera():
 if canonical.x>0.:
  g.cam.fov=canonical.x
  g.cam.near=canonical.y
  canonical=Vector2.ZERO
 if detail==0:return false
 if view_mode!=g.mode or not g.board.is_empty():
  detail=0
  return false
 if g.mode=="moto":
  var m=g.riding.active
  if not m or m.state!="ride":
   detail=0
   return false
  canonical=Vector2(g.cam.fov,g.cam.near)
  g.cam.near=.023
  g.cam.fov=67. if detail==1 else 62.
  g.riding.show_cockpit(g,true)
  g.hero.root.visible=true
  var aim=preload("res://rider.gd").GRIP[m.kind] if detail==1 else preload("res://rider.gd").PEG[m.kind]
  aim.x=0.
  var eye=aim+Vector3(0.,.38,-.33)
  if detail>=2:
   # View from ahead and to the side of the brake/shift pedal.
   if m.kind=="bullet":
    var side0=-1. if detail==2 else 1.
    aim.x=.237*side0
    eye=aim+Vector3(.59*side0,.22,.29)
   else:
    aim.x=-.116
    eye=aim+Vector3(-.55,.21,.085)
  g.cam.global_position=m.art.to_global(eye)
  g.cam.look_at(m.art.to_global(aim),m.art.global_basis.y.normalized())
  return true
 var rig=driver if g.mode=="drive" else (jeep_cab if g.mode=="jeep" else host)
 if not rig or not is_instance_valid(rig.art):return false
 if g.mode in ["bus","ride"]:g.hero.root.hide()
 canonical=Vector2(g.cam.fov,g.cam.near)
 g.cam.fov=79. if detail==1 else 82.
 g.cam.near=.023
 # The auto lens sits beside the rider's cheek. CabDriver normally
 # restores the head on its next tick, including in passenger view.
 if rig.bars and detail==1:rig.m.head.hide()
 var cockpit=rig.art
 var wheel=rig.wheel.position
 var look=wheel
 var loc=wheel+Vector3(.485,.27,-.29)
 if detail==1:
  if rig.clocks.lever:look=look.lerp(cockpit.to_local(rig.clocks.knob()),.27)
  else:look+=Vector3(0,0,-.08)
  if rig.key=="jeep":
   loc=wheel+Vector3(.58,.185,-.284)
   look.y-=.07
  if rig.bars:loc=wheel+Vector3(.03,.37,-.235)
 else:
  look=rig.clocks.panel-Vector3(0.,0.,.061)
  look.y=rig.clocks.foot_floor+.117
  # Over the column, looking toward the backs of the pedals. A
  # passenger-side camera crosses the left shin in these narrow cabs.
  loc=look+Vector3(0.,.173,-.024)
  if rig.key=="jeep":loc=look+Vector3(0.,.181,-.029)
  if rig.bars:
   look=cockpit.to_local(rig.clocks.pads[1].global_position)+Vector3(0.,.041,-.049)
   loc=look+Vector3(-.313,.142,.066)
 g.cam.global_position=cockpit.to_global(loc)
 g.cam.look_at(cockpit.to_global(look),cockpit.global_basis.y.normalized())
 return true

func service_near():
 if not body or active or g.mode!="foot" or not g.board.is_empty():return false
 var p=art.to_local(g.actor.position)
 var marker=preload("res://service_bay.gd").HINGES[key][0]
 var z=marker.z if dyn.air_cooled or coach or key=="matador" else marker.z+1.
 return Vector2(p.x,p.z-z).length()<2.23 and absf(p.y)<1.4

func foot_prompt():
 var panel=preload("res://service_bay.gd").HINGES[key][3]
 if bay:return "Close "+panel+"   ·   U   Service"
 return ("Drive again" if near() else "Find cab door")+"   ·   O   Open "+panel

func service_key(code):
 if code not in [KEY_O,KEY_U,KEY_E] or not (near() or service_near()):return false
 if code==KEY_E and not bay:
  if not near():g.message("Walk beside the cab to get in.");return true
  return false
 if code==KEY_U:
  if not bay or not bay.opened or bay.amount<.9:g.message("Open the service cover with O first.")
  elif dyn.temp>85. and not dyn.air_cooled:g.message("Let the radiator cool before topping up.")
  else:
   dyn.service()
   if "damage" not in g or not g.damage.repair(g,slot):g.message("Tank full and battery charged." if dyn.air_cooled else "Fuel, coolant and battery topped up.")
   g.save_game()
  return true
 if not bay:
  bay=preload("res://service_bay.gd").new()
  bay.attach(art,key)
  g.message("Fuel %.1f L    Battery %d%%    %d°C    U   Service    O   Close"%[dyn.fuel,roundi(dyn.charge*100.),roundi(dyn.temp)],4.)
 elif code==KEY_E:bay.opened=false
 else:bay.opened=not bay.opened
 return true
