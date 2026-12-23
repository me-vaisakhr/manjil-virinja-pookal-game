extends "res://living.gd"

var wading=preload("res://wading.gd").new()
var jeep:VehicleBody3D
var tires=[]
var traffic=[]
var car_steer=0.
var throttle=0.
var bus_body:AnimatableBody3D
var engine_on=false
var truck_start=Vector3(12.,.84,-3.54)
var bike_angle=0.
var crank=0.
var boat_yaw=0.
var weather_amount=0.
var wind=0.
var darkening=0.
var cars_clock=0.
var crossings=0
var passed=[0,0,0,0]
var yielding=0
var stopped_for_people=0
var paths=[]
var motor_sound:AudioStreamPlayer3D
var park_time=0.
var car_velocity=0.
var car_target=0.
const Chrome=Color("d6d9d2")
const Rubber=Color("1e2120")
const Glass=Color("35484b")
var jeep_art
var open_side=0
var ride=null
var hailed=null
var talk_clock=0.
var board={}
var contacts=preload("res://foley.gd").new()
var ride_exit=false
const JeepGuard=preload("res://separation.gd")
func create_motor():
 jeep=VehicleBody3D.new()
 jeep.mass=985.
 jeep.collision_layer=2
 jeep.collision_mask=1|4
 jeep.position=truck_start
 jeep.rotation.y=PI*.5
 jeep.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
 jeep.center_of_mass=Vector3(0,-.164,0)
 jeep.continuous_cd=true
 # The combined world and body linear damping used to consume the entire
 # third-gear tractive effort near 37 km/h. Apply road loads explicitly.
 jeep.linear_damp_mode=RigidBody3D.DAMP_MODE_REPLACE
 jeep.linear_damp=0.
 jeep.angular_damp=.64
 var body=CollisionShape3D.new()
 body.shape=BoxShape3D.new()
 body.shape.size=Vector3(1.70,.822,3.579)
 body.position.z=-.036
 body.position.y=.264
 jeep.add_child(body)
 add_child(jeep)
 jeep_art=Fleet.mount(jeep,"jeep")
 build_engine()
 for z in [1.016,-1.016]:
  for side in [-1,1]:
   var tire=VehicleWheel3D.new()
   tire.position=Vector3(side*.629,.137,z)
   tire.wheel_radius=motor.RADIUS
   tire.wheel_rest_length=.356
   tire.suspension_travel=.23
   tire.suspension_stiffness=28.
   tire.suspension_max_force=8500.
   tire.damping_compression=3.45
   tire.damping_relaxation=4.6
   tire.wheel_friction_slip=2.45
   tire.wheel_roll_influence=.12
   tire.use_as_traction=z<0
   tire.use_as_steering=z>0
   jeep.add_child(tire)
   var wheel=jeep_art.get_node("Wheel%d%s"%[int(z<0),"R" if side<0 else "L"])
   wheel.reparent(tire,false)
   wheel.position=Vector3.ZERO
   tires.append(tire)
 jeep.brake=45.
 motor_sound=AudioStreamPlayer3D.new()
 jeep.add_child(motor_sound)
 var pcm=AudioStreamWAV.new()
 pcm.mix_rate=22050
 pcm.format=AudioStreamWAV.FORMAT_16_BITS
 var samples=PackedByteArray()
 samples.resize(44100)
 for i in 22050:
  var a=TAU*i/22050.
  var v=.32*sin(a*36+.23*sin(6*a))+.27*sin(a*72)+.09*sin(a*144)+.042*sin(a*216)+.031*rr(-1.,1.)
  samples.encode_s16(i*2,int(v*20700))
 pcm.data=samples
 pcm.loop_mode=AudioStreamWAV.LOOP_FORWARD
 pcm.loop_end=22050
 motor_sound.stream=pcm
 motor_sound.max_distance=34.
 motor_sound.unit_size=7.
 motor_sound.volume_db=-14.

# Wheel braking alone lets the chassis slide sideways and yaw on a camber.
# Keep suspension travel, pitch and roll free so a restored jeep can settle.
func set_jeep_parked(held:bool):
 park_time=0.
 jeep.freeze=false
 jeep.sleeping=false
 jeep.axis_lock_linear_x=held
 jeep.axis_lock_linear_z=held
 jeep.axis_lock_angular_y=held
 if held:
  jeep.engine_force=0.
  jeep.brake=45.
  jeep.linear_velocity=UP*jeep.linear_velocity.y
  jeep.angular_velocity.y=0.
  car_velocity=0.

# Once supported, keep the settled stance through map/pause transitions.
# Unfreezing a VehicleBody3D resets the suspension impulses for one step.
func update_jeep_hold(dt):
 if jeep.axis_lock_linear_x:
  if park_time>=.4:return
  if absf(jeep.linear_velocity.y)<.025 and jeep.angular_velocity.length()<.045 and tires.filter(func(w):return w.is_in_contact()).size()>=3:
   park_time+=dt
   if park_time>=.4:
    jeep.linear_velocity=Vector3.ZERO
    jeep.angular_velocity=Vector3.ZERO
    jeep.freeze=true
    return
  else:park_time=0.
 if jeep.freeze:jeep.freeze=false

func motor_tick(dt,move,braking,wet):
 if jeep.has_meta(&"walker_brake"):
  braking=true
  move.y=0.
  if jeep.linear_velocity.length_squared()<.04:jeep.remove_meta(&"walker_brake")
 var velocity=jeep.linear_velocity.dot(jeep.global_basis.z)
 car_velocity=velocity
 var v=absf(velocity)
 var loose=smoothstep(2.59,3.80,road_distance(jeep.position.x,jeep.position.z))
 var damp=lerpf(1.,lerpf(.85,.71,smoothstep(2.,9.,v)),1. if wet else monsoon.fill*.6)
 # Engage the front hubs on loose ground at low speed. Hysteresis
 # keeps the transfer case from hunting on the edge of a dirt track.
 motor.four_wheel_drive=loose>(.29 if motor.four_wheel_drive else .66) and v<(9. if motor.four_wheel_drive else 7.)
 motor.low_range=motor.four_wheel_drive and motor.gear<=1 and v<(3.2 if motor.low_range else 1.8)
 var crawl=(1.-smoothstep(1.8,4.2,v)) if motor.four_wheel_drive else 0.
 var mu=lerpf(.79,.59+.085*crawl,loose)*damp
 # Keep the maximum commanded lateral acceleration within tyre grip.
 var steering_limit=minf(.577,atan((.78+.14*loose)*mu*9.81*2.032/maxf(.1,v*v)))
 var rate=clampf(steering_limit*5.5,.15,1.5)
 car_steer=move_toward(car_steer,-move.x*steering_limit,dt*rate)
 jeep.steering=car_steer
 jeep_art.get_node("Steering").basis=Basis(Vector3(0,-.57,.82).normalized(),car_steer*1.27)
 var drive_force=motor.update(dt,velocity,move.y,braking,wet)
 # Stay parked through boarding, cranking and gear selection.
 if jeep.axis_lock_linear_x and drive_force!=0. and absf(move.y)>.1:set_jeep_parked(false)
 engine_on=motor.running
 var contacts_count=0
 for wheel in tires:
  wheel.use_as_traction=not wheel.use_as_steering or motor.four_wheel_drive
  var scrub=loose*smoothstep(4.,10.,v)*absf(move.x)
  wheel.wheel_friction_slip=mu*(1.32-.15*scrub if wheel.use_as_traction else 1.32)
  if wheel.is_in_contact():contacts_count+=1
 # Aero drag scales with v². Rolling resistance needs tyre contact.
 var rolling=jeep.mass*9.81*lerpf(.018,.054-.017*crawl,loose)*contacts_count*.25
 var drag=.61*1.53*v*v+rolling
 if v>0.:jeep.apply_central_force(-jeep.global_basis.z*signf(velocity)*minf(drag,jeep.mass*v/maxf(dt,.001)))
 # VehicleBody3D applies engine_force to each driven wheel in contact.
 # Share the available torque across both axles without doubling it.
 var corner=clampf(v*v*absf(tan(car_steer))/(2.032*mu*9.81),0.,.9)
 var grip=mu*9.81*sqrt(1.-corner*corner)
 var available=.5*jeep.mass*grip*(.56 if motor.gear>0 else .43)
 if motor.four_wheel_drive:
  drive_force*=.5
  available=.25*jeep.mass*grip
 jeep.engine_force=clampf(drive_force,-available,available)
 var compression=.38*motor.clutch*motor.ratio(motor.gear) if motor.throttle<.04 else 0.
 var decel=6.85 if braking else (4.28 if motor.brake_request else compression)
 if motor.low_range and motor.running and v<.47 and absf(move.y)>.1 and (motor.shift>0. or motor.clutch<.48):
  decel=maxf(decel,4.4)
 # VehicleWheel3D brake is an impulse per wheel, per physics tick.
 jeep.brake=45. if jeep.axis_lock_linear_x else minf(decel,grip*.94)*jeep.mass*dt*.25
 if motor_sound.playing:
  motor_sound.pitch_scale=clampf(.46+motor.rpm/2190.,.5,2.4)
  motor_sound.volume_db=-16.+motor.throttle*6.
  if not engine_on and motor.crank_time<=0:motor_sound.stop()
 # The bicycle is a visible, unpowered prop, not a physics body. Also
 # reserve clearance for rims and mirrors before the physics step runs.
 var course=atan2(jeep.basis.z.x,jeep.basis.z.z)
 var predicted=jeep.position+jeep.linear_velocity*dt
 if absf(velocity)<.1 and absf(move.y)>.01:
  predicted=jeep.position+jeep.basis.z*signf(move.y)*.016
 var yaw=course+jeep.angular_velocity.y*dt
 var detail={}
 if not JeepGuard.passage(self,jeep,"jeep",predicted,yaw,jeep.position,course,.065,detail):
  if get("incidents"):
   detail.velocity=jeep.linear_velocity
   detail.spin=jeep.angular_velocity.y
   get("incidents").committed(self,"jeep","jeep",jeep_art,detail.reason,detail)
   if detail.get("walker_hit",false):return
  elif "damage" in self:
   var reason=JeepGuard.obstacle(self,jeep,JeepGuard.flat(predicted),JeepGuard.axis(yaw),JeepGuard.SMALL.jeep,JeepGuard.flat(jeep.position),JeepGuard.axis(course),.065)
   get("damage").hit(self,"jeep","jeep",jeep_art,velocity,car_steer,reason)
  jeep.linear_velocity=UP*jeep.linear_velocity.y
  jeep.angular_velocity.y=0.
  jeep.engine_force=0.
  jeep.brake=46.
  car_velocity=0.

func make_barrier(p,w,h,l):
 var rigid=AnimatableBody3D.new()
 rigid.collision_layer=4
 rigid.collision_mask=0
 rigid.sync_to_physics=false
 var body=CollisionShape3D.new()
 body.shape=BoxShape3D.new()
 body.shape.size=Vector3(w,h,l)
 body.position.y=h*.32
 rigid.add_child(body)
 add_child(rigid)
 rigid.global_transform=p.global_transform
 return rigid

var traffic_brain=preload("res://traffic_brain.gd").new()
func build_traffic():
 bus_body=make_barrier(bus,2.48,2.87,8.84)
 for idx in 4:
  paths.append(preload("res://village_circuits.gd").circuit(self,idx))
 for i in 9:
  var lane=i%4
  var start=[22.,8.,26.,5.,72.,39.,83.,42.5,5.][i]
  spawn_traffic(i,lane,paths[lane],start)
 traffic_brain.setup(self)

func spawn_traffic(i:int,route_i:int,path:Curve3D,start:float):
 var car=Node3D.new()
 add_child(car)
 var kind=["taxi","auto","lorry","saloon","auto","matador","lorry","auto","lorry"][i]
 var model={4:"pinkauto",6:"goods",8:"classic"}.get(i,kind)
 var art=Fleet.mount(car,model)
 var roll=[]
 for node in art.get_children():
  if node.name.begins_with("Wheel"):roll.append(node)
 var l={"matador":2.35,"auto":1.38,"lorry":3.46,"taxi":2.16,"saloon":1.97}[kind]
 car.position=path.sample_baked(start)
 var state={"path":path,"lane":route_i,"d":start,"body":car,"vel":0.,"target":rr(5.2,8.4),"length":l,"roll":roll,"stopped":false,"collider":make_barrier(car,{"matador":1.83,"auto":1.48,"lorry":2.19,"taxi":1.69,"saloon":1.51}[kind],2.77 if kind=="lorry" else (2.04 if kind=="matador" else 1.536),6.06 if kind=="lorry" else l*2.),"held":0.}
 if kind=="lorry":state.collider.get_child(0).position.z=.43
 state.merge({"label":{"classic":"Canvas lorry","lorry":"Kerala Roadways","pinkauto":"Pink auto","goods":"Rice lorry","matador":"Matador van"}.get(model,kind.capitalize()),"model":model,"art":art,"kind":kind,"driver":["Sasi","Basheer","Chacko","Mohan","Azeez","Ravi","Joseph","Salim","Mani"][i],
  "radius":{"matador":.342,"auto":.2331,"lorry":.447,"saloon":.311}.get(kind,.338),"hold":0.,"door":null,"door_side":1,"head":art.get_node("DriverHead"),
  "open":0.,"called":false,"seat":Vector3.ZERO,"angle":0.,"fare":1})
 state.seat={"matador":Vector3(.451,.339,.172),"auto":Vector3(.192,.16675,-.63861),"taxi":Vector3(.321,.219,-.552),"saloon":Vector3(.323,.219,.212),"lorry":Vector3(.449,.805,1.174)}[kind]
 state.door=art.get_node_or_null("RearL" if kind=="taxi" else "FrontL")
 var rear={"matador":Vector3(.775,.357,-2.255),"lorry":Vector3(.793,.276,-2.640),"auto":Vector3(.604,.156,-1.325),"taxi":Vector3(.643,.244,-2.09),"saloon":Vector3(.606,.339,-1.901)}[kind]
 var front={"matador":Vector3(.653,.164,2.262),"lorry":Vector3(.872,.588,3.232),"auto":Vector3(0,.157,1.365),"taxi":Vector3(.617,.416,2.072),"saloon":Vector3(.561,.399,1.883)}[kind]
 if model=="classic":front=Vector3(.772,.682,3.016)
 elif model=="lorry":front=Vector3(.859,.698,3.160)
 elif model=="goods":front=Vector3(.827,.651,3.178)
 if model=="pinkauto":
  front=Vector3(0,.2112,1.188)
  rear=Vector3(.49784,.1446,-1.282)
 state.rear=lamp_pair(art,rear,.045 if model=="pinkauto" else {"matador":.041,"taxi":.04,"saloon":.041,"auto":.037,"lorry":.047}[kind],Color("fc3522"))
 state.front=lamp_pair(art,front,.073 if model=="pinkauto" else {"matador":.087,"taxi":.081,"saloon":.073,"auto":.064,"lorry":.092}[kind],Color("ffdf99"))
 state.loop=route_i<4
 var f=path.sample_baked(start+.64)-path.sample_baked(maxf(start-.64,0.))
 car.rotation.y=atan2(f.x,f.z)
 car.rotation.x=-atan2(f.y,Vector2(f.x,f.z).length())
 preload("res://vehicle_names.gd").assign(state,traffic.size())
 traffic.append(state)
 state.collider.global_transform=car.global_transform
 return state


# Use the actual loss of speed. On a gentle approach the vehicle reaches
# each successive speed target in a single step, including in reverse.
func traffic_braking(car,previous,dt):
 var speed=absf(car.vel)
 var slowing=absf(previous)-speed
 if slowing>dt*.3:car.brake_until=cars_clock+.19
 elif slowing<0.:car.brake_until=0.
 return speed<.12 or cars_clock<car.get("brake_until",0.)

func traffic_tick(dt,player,rider,wet):
 var stable_roster=traffic_brain.next_roster>dt and traffic_brain.jobs.initialized
 traffic_brain.roster(self,player,dt)
 # The bus has just built the same world index and updated its own hull.
 # Rebuild on a cell crossing or when the bus is not under AI control.
 var reuse=stable_roster and traffic_brain.saved_scan>=0. and traffic_brain.saved_scan==cars_clock and traffic_brain.actor_at_scan==player and traffic_brain.rider_at_scan==rider
 traffic_brain.saved_scan=-1.
 cars_clock+=dt
 bus_body.global_transform=bus.global_transform
 if not reuse:traffic_brain.observe(self,player,rider)
 traffic_brain.rescue.tick(self,traffic_brain,dt)
 for car in traffic:
  if car.get("borrowed",false) or not car.body.visible:
   car.wheel_pose_valid=false
   continue
  var u=car.body
  var fine=car==ride or u.position.distance_squared_to(player)<69.*69.
  var path=car.path
  var target=car.target*(.71 if wet else 1.)
  var remaining=path.get_baked_length()-car.d
  if car==ride and not car.get("loop",false) and remaining<maxf(7.,car.vel*car.vel/8.3+5.):ride_exit=true
  var kerb=traffic_brain.kerb
  if car==ride and not ride_exit and not car.has("bay") and "hire_meter" in self:
   var meter=get("hire_meter")
   if meter.destination:
    var stop=meter.destination
    var gap=fposmod(stop.d-car.d,path.get_baked_length())
    if gap<=maxf(stop.span+3.,car.vel*car.vel/4.15+4.):
     stop.arrived=true
     if kerb._room(self,car,stop):kerb.book(self,car,{"bay":stop})
     ride_exit=true
     meter.stop_requested()
     call("message",car.driver+"   ·   "+stop.title+". I’ll pull over where it’s safe.",3.)
  var dropping=car==ride and ride_exit
  if dropping and not car.has("bay"):
   car.look_for_bay=car.get("look_for_bay",0.)-dt
   if car.look_for_bay<=0.:
    car.look_for_bay=.68
    kerb.reserve(self,car,true)
  if car!=hailed or kerb.parked(car):car.hold=maxf(0.,car.hold-dt)
  if car==hailed and car.hold<=0.:
   hailed=null
   car.called=false
  if not board.is_empty() and board.art==car.art:car.hold=maxf(car.hold,.21)
  var waiting=(car.hold>0. and (car!=hailed or kerb.parked(car))) or (dropping and kerb.parked(car))
  if car.door:car.open=clampf(absf(car.door.rotation.y)/1.085,0.,1.)
  if not waiting and car!=hailed:car.called=false
  if waiting or car.open>.001:target=0.
  if fine:
   var towards=car.body.to_local(player)
   var glance=0.
   if not car.get("resting",false) and car.vel<.32 and (towards.length()<5.2 or car==hailed or car==ride):
    glance=1.06 if car==ride else clampf(atan2(towards.x+.39,maxf(.17,towards.z)), -1.12,1.12)
   car.head.rotation.y=lerp_angle(car.head.rotation.y,glance,dt*4.7)
   var incline=.024*sin(cars_clock*2.+car.lane)
   if car.get("resting",false):incline=(.39 if car.finishing else .135)+.02*sin(cars_clock*1.33)
   car.head.rotation.x=lerp_angle(car.head.rotation.x,incline,minf(1.,dt*3.))
   if car.art.has_node("RiderHead"):
    car.art.get_node("RiderHead").rotation.y=.29*sin(cars_clock*.71)+glance*.53
  # A shared departure decision accounts for walkers, the bus and
  # vehicles under human control, including a stopped or reversing one.
  if not car.get("clearing",false):
   if car.has("pickup"):target=kerb.speed(self,car,target,waiting or car.open>.001 or car==hailed or dropping)
   else:target=traffic_brain.jobs.request(self,car,dt,target,waiting or car.open>.001 or car==hailed)
  var wanted=traffic_brain.limit(self,car,target,dt)
  car.stopped=wanted<.1
  if car.stopped:yielding+=1
  if car.vel==0. and wanted==0. and car.recorded==car.d and (not fine or car.get("wheel_pose_valid",false)) and car.collider.global_transform==u.global_transform:
   car.brake_lit=true
   continue
  var uphill=clampf((path.sample_baked(car.d+1.).y-u.position.y),-.25,.25)
  var effort={"taxi":2.41,"saloon":2.54,"lorry":1.67,"goods":1.48,"classic":1.72,"auto":1.99,"pinkauto":1.91,"matador":1.85}.get(car.model,1.82)
  if car.has("kg"):
   var chassis=preload("res://road_dynamics.gd").CHASSIS[car.model]
   effort*=(chassis[0]+chassis[1])/(chassis[0]+car.kg)
  var adhesion=.79 if wet else 1.
  var slowdown=(4.1 if car.kind=="lorry" else 4.95)*adhesion+uphill*6.
  var pull0=clampf(effort*adhesion-uphill*5.,.85,3.)
  var previous_speed=car.vel
  car.vel=move_toward(car.vel,wanted,dt*(maxf(1.92,slowdown) if car.vel>wanted else pull0))
  var travel=traffic_brain.advance(self,car,dt*car.vel)
  if car.collider.global_transform!=u.global_transform:car.collider.global_transform=u.global_transform
  car.angle=fposmod(car.angle+travel/car.radius,TAU)
  if fine and (travel!=0. or not car.get("wheel_pose_valid",false)):
   car.wheel_pose_valid=true
   var ahead=traffic_brain.sample(car,car.d+2.2)-u.position
   var turn0=clampf(wrapf(atan2(ahead.x,ahead.z)-u.rotation.y,-PI,PI)*1.72,-.33,.33) if ahead.length()>.6 else 0.
   for wheel in car.roll:
    var steer=turn0 if wheel.position.z>0. else 0.
    wheel.basis=Basis(UP,steer)*Basis(R,car.angle)
   if car.art.has_node("Fork"):car.art.get_node("Fork").rotation.y=turn0
   if car.art.has_node("Steering"):car.art.get_node("Steering").basis=Basis(Vector3(0,-.57,.82).normalized(),turn0*1.6)
  if not fine and travel!=0.:car.wheel_pose_valid=false
  car.brake_lit=traffic_braking(car,previous_speed,dt)

var motor=preload("res://powertrain.gd").new()
var lid
var bonnet=false
var fan_hub
var beams=[]
func build_engine():
 var c=Craft.new()
 lid=jeep_art.get_node("Bonnet")
 for j in [-1,1]:
  var lamp=SpotLight3D.new()
  jeep.add_child(lamp)
  lamp.position=Vector3(j*.459,.397,1.611)
  lamp.rotation.y=PI
  lamp.spot_range=18.
  lamp.spot_angle=31.
  lamp.light_color=Color("ffe3a4")
  lamp.light_energy=3.6
  lamp.visible=false
  beams.append(lamp)
 c.box(Vector3(0,.365,1.343),Vector3(.58,.315,.609),Color("405555"))
 c.box(Vector3(0,.545,1.342),Vector3(.31,.084,.541),Chrome)
 for i in 4:
  var z=1.154+i*.123
  c.rod(Vector3(-.163,.562,z),Vector3(-.325,.441,z),.033,Rubber)
  c.rod(Vector3(.154,.56,z),Vector3(.344,.312,z+.021),.042,Color("996447"))
 c.box(Vector3(-.484,.413,1.317),Vector3(.264,.224,.407),Rubber)
 c.box(Vector3(-.484,.54,1.317),Vector3(.27,.037,.412),Color("526882"))
 for j in [-1,1]:
  var p=Vector3(-.489,.57,1.317+j*.142)
  c.rod(p,p+UP*.026,.032,red if j==1 else Chrome)
  c.rod(p,p-R*.129-UP*.146,.013,red if j==1 else Rubber)
 c.box(Vector3(0,.36,1.877),Vector3(1.17,.486,.099),dark)
 for i in 23:c.box(Vector3(i*.05-.55,.363,1.809),Vector3(.016,.46,.018),Chrome)
 c.rod(Vector3(.05,.578,1.877),Vector3(.05,.618,1.877),.052,brass)
 c.rod(Vector3(.32,.484,1.821),Vector3(.18,.53,1.496),.047,Rubber)
 var engine_block=c.flush(jeep,Vector3(0,-.057,-.316))
 engine_block.scale=Vector3(.725,.944,.927)
 for i in 5:
  var a=TAU*i/5.
  c.box(Vector3(.112*cos(a),.112*sin(a),0),Vector3(.171,.068,.018),ivory,Basis(Z,a))
 c.rod(-Z*.033,Z*.033,.056,Chrome)
 fan_hub=c.flush(jeep,Vector3(0,.283,1.286))

func engine_visuals(dt):
 lid.rotation.x=move_toward(lid.rotation.x,-1.17 if bonnet else 0.,dt*2.27)
 if motor.fan:fan_hub.rotate_z(26.*dt)
 for beam in beams:beam.visible=motor.lamps and motor.charge>.025


func lamp_pair(parent,p,r,color):
 var lamps=Node3D.new()
 parent.add_child(lamps)
 var bulb=SphereMesh.new()
 bulb.radial_segments=12
 bulb.rings=5
 bulb.radius=r
 bulb.height=2.*r
 var finish0=StandardMaterial3D.new()
 finish0.albedo_color=color
 finish0.emission_enabled=true
 finish0.emission=color
 finish0.emission_energy_multiplier=1.52
 bulb.material=finish0
 for signum in [1,-1]:
  var light=MeshInstance3D.new()
  light.mesh=bulb
  light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  light.position=Vector3(signum*p.x,p.y,p.z)
  light.scale.z=.177
  lamps.add_child(light)
  if p.x==0.:break
 lamps.visible=false
 return lamps
