extends RefCounted

# The lens stays in the fitting, the soft corona fades with viewing angle.
# Real ground illumination is reserved for the nearest three NPCs plus the
# player's actual pair. The NPC light rides its own vehicle transform.
const Placement=preload("res://indicator_fit.gd")
const LEFT=1 # Vehicle +Z is forward, +X is the driver's left.
const RIGHT=2
const BOTH=LEFT|RIGHT
const PERIOD=.68
const REVERSE=4
const WHITE=Color("fff2d8")
const POOL=3
const THROW=39.
const CORONA="""shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint:source_color;
varying float facing;
void vertex(){
 vec3 axis=normalize(MODEL_MATRIX[2].xyz);
 vec3 eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
 float range0=length(eye);
 facing=smoothstep(.21,.927,dot(normalize(eye),axis))*(1.-smoothstep(42.,67.,range0));
 vec4 origin=VIEW_MATRIX*MODEL_MATRIX[3];
 MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),origin);
}
void fragment(){
 float r=length(UV-.5)*2.;
 float falloff=.36*exp(-6.4*r*r)+.23*exp(-22.*r*r);
 ALBEDO=tint.rgb;
 ALPHA=falloff*facing*smoothstep(.0,.35,1.-r);
}"""
var reverse_beam
var auto_on=false
var manual={}
var lens_material=[]
var halo=[]
var spill=[]
var bus_owner
var coach_front
var coach_rear
var jeep_front
var jeep_rear
var drive_lens={}
var brake_history=0.
var braking_until=0.
var command=0
var player_unit
var player_brake=false
var cancel_ready=false
var turn_origin=null

func _init():
 var shader=Shader.new()
 shader.code=CORONA
 for i in 5:
  var colour=[Color("ffeed2"),Color("8f140d"),Color("ff2717"),Color("ff920a"),WHITE][i]
  var glowing=StandardMaterial3D.new()
  glowing.albedo_color=colour
  glowing.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  glowing.emission_enabled=true
  glowing.emission=colour
  glowing.emission_energy_multiplier=[1.82,.47,2.08,1.82,1.65][i]
  lens_material.append(glowing)
  var haze=ShaderMaterial.new()
  haze.shader=shader
  haze.set_shader_parameter("tint",colour)
  halo.append(haze)

func fit(pair,rear):
 if pair.has_meta("glass"):return
 pair.set_meta("glass",true)
 for lens in pair.get_children():
  if not lens is MeshInstance3D:continue
  var glow=MeshInstance3D.new()
  var disc=QuadMesh.new()
  disc.size=Vector2.ONE*clampf(lens.mesh.radius*(9.3 if rear else 12.5),.33,1.24)
  glow.mesh=disc
  glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  glow.rotation.y=PI if rear else 0.
  glow.position.z=-.14 if rear else .15
  glow.visibility_range_end=68.
  glow.extra_cull_margin=.66
  lens.add_child(glow)

func _beam(pair):
 var lamp=pair.get_node_or_null("LowBeam")
 if lamp==null:
  lamp=SpotLight3D.new()
  lamp.name="LowBeam"
  pair.add_child(lamp)
  lamp.rotation=Vector3(-.115,PI,0)
  var bulb=pair.get_child(0)
  lamp.position=Vector3(0.,bulb.position.y,bulb.position.z+.13)
  lamp.light_color=Color("ffe3aa")
  lamp.spot_angle=29.
  lamp.spot_range=18.
  lamp.shadow_enabled=false
  lamp.visible=false
 return lamp

# Fit the glass, halo meshes and reflectors at vehicle creation, when
# the game is already loading the fleet. Only POOL beams may shine.
func prepare(g):
 bind(g)
 for car in g.traffic:
  _equip(g,car.art,car.model,car.rear,car.front)
  fit(car.front,false)
  fit(car.rear,true)
  _beam(car.front)
 for pair in [jeep_front,coach_front]:fit(pair,false)
 for pair in [jeep_rear,coach_rear]:fit(pair,true)
 for pair in drive_lens.values():
  fit(pair[0],false)
  fit(pair[1],true)
 _beam(coach_front)

func set_pair(pair,index):
 var on=index>=0
 if pair.visible!=on:pair.visible=on
 if not on or pair.get_meta("level",-1)==index:return
 fit(pair,index>0)
 pair.set_meta("level",index)
 for lens in pair.get_children():
  if not lens is MeshInstance3D:continue
  lens.material_override=lens_material[index]
  lens.get_child(0).material_override=halo[index]

func bind(g):
 if not is_instance_valid(jeep_front):
  # One small, unshadowed pool of light follows the player's rear bumper.
  reverse_beam=SpotLight3D.new()
  reverse_beam.name="ReverseSpill"
  reverse_beam.light_color=WHITE
  reverse_beam.spot_angle=54.
  reverse_beam.spot_range=5.2
  reverse_beam.light_energy=1.3
  reverse_beam.shadow_enabled=false
  reverse_beam.visible=false
  g.add_child(reverse_beam)
  jeep_front=g.lamp_pair(g.jeep_art,Vector3(.459,.397,1.608),.079,Color("ffe1a2"))
  jeep_rear=g.lamp_pair(g.jeep_art,Vector3(.617,.186,-1.635),.041,Color("ff2211"))
  _equip(g,g.jeep_art,"jeep",jeep_rear,jeep_front)
  for m in g.riding.machines:
   var scooter=m.kind=="scooter"
   var head=Vector3(0,1.032,.570) if scooter else Vector3(0,.943,.596)
   var tail=Vector3(0,.45,-.907) if scooter else Vector3(0,.57,-1.076)
   var face=g.lamp_pair(m.fork,head-m.neck,.062 if scooter else .076,Color("ffedc4"))
   var back=g.lamp_pair(m.art,tail,.037 if scooter else .029,Color("f5392c"))
   back.get_child(0).scale.x=1.7
   _equip(g,m.art,m.kind,back,face,m.fork,m.neck)
   drive_lens[m.kind]=[face,back]
   m.lamp.position=head-m.neck+Vector3(0.,0.,.116)
   m.lamp.rotation.x=-.118
 if not is_instance_valid(bus_owner) or bus_owner!=g.bus_art:
  bus_owner=g.bus_art
  var state=g.service_model=="bus"
  coach_front=g.lamp_pair(bus_owner,Vector3(.943,.891,3.489) if state else Vector3(.918,.759,3.498),.086,Color("ffedc1"))
  coach_rear=g.lamp_pair(bus_owner,Vector3(.90,.914,-5.168),.037,Color("fc3522"))
  _equip(g,bus_owner,g.service_model,coach_rear,coach_front)
  braking_until=0.
  brake_history=absf(g.bus_speed)

func vehicle(g):
 if g.mode=="moto" and g.riding.active and g.riding.active.state=="ride":return g.riding.active.kind
 if g.mode=="drive" and g.loan.active:return g.loan.slot
 if g.mode=="jeep" or (g.mode=="foot" and g.bonnet and g.pos.distance_to(g.jeep.position)<3.1):return "jeep"
 return ""

func toggle(g,restore_auto=false):
 var slot=vehicle(g)
 if slot=="":return false
 if restore_auto:manual.erase(slot)
 else:
  var current=g.motor.lamps
  if g.mode=="moto":current=g.riding.active.lamp.visible
  elif g.mode=="drive":current=g.loan.dyn.lamps
  manual[slot]=not current
 update(g,auto_on)
 var status="Automatic" if restore_auto else ("On" if manual[slot] else "Off")
 g.message("Lights   ·   "+status+("     Shift + L   Automatic" if not restore_auto else ""),2.4)
 return true

func player(g):
 if not is_instance_valid(jeep_front) or bus_owner!=g.bus_art:bind(g)
 var driver_art=null
 var steer=0.
 var powered_signal=false
 var backing=false
 player_brake=false
 var service=g.bonnet and g.pos.distance_to(g.jeep.position)<3.1
 var driver=g.mode=="jeep"
 g.motor.lamps=manual.get("jeep",auto_on and driver) and (driver or service)
 var powered=g.motor.lamps and g.motor.charge>.025
 for b in g.beams:b.visible=powered
 set_pair(jeep_front,0 if powered else -1)
 var pedal=driver and g.motor.brake_request and g.motor.charge>.025
 set_pair(jeep_rear,2 if pedal else (1 if powered else -1))
 if driver:
  driver_art=g.jeep_art
  powered_signal=g.motor.charge>.025
  backing=g.motor.running and g.motor.gear==-1
  player_brake=pedal
  steer=g.car_steer
 var hire=g.loan
 if hire.active:
  hire.dyn.lamps=manual.get(hire.slot,auto_on)
  hire.sync_lights()
  driver_art=hire.art
  steer=hire.dyn.steer
  powered_signal=hire.dyn.charge>.015
  backing=hire.dyn.running and hire.dyn.gear==-1
  player_brake=hire.dyn.braking and powered_signal
  # Borrowed buses have a dedicated pair, unlike borrowed road traffic.
  if hire.coach:
   set_pair(coach_front,-1)
   set_pair(coach_rear,-1)
   _adjust(hire.key,hire.rear,hire.front)
  elif not hire.art.has_meta(&"turn_pair"):_equip(g,hire.art,hire.key,hire.rear,hire.front)
  set_pair(hire.front,0 if hire.front.visible else -1)
  set_pair(hire.rear,2 if hire.dyn.braking and hire.dyn.charge>.015 else (1 if hire.front.visible else -1))
 for m in g.riding.machines:
  var in_saddle=g.riding.active==m and m.state=="ride"
  if in_saddle:
   driver_art=m.art
   steer=m.steer
   powered_signal=true
   player_brake=m.brake
  var lit=in_saddle and manual.get(m.kind,auto_on and m.running)
  m.lamp.visible=lit
  set_pair(drive_lens[m.kind][0],0 if lit else -1)
  set_pair(drive_lens[m.kind][1],2 if in_saddle and m.brake else (1 if lit else -1))

 _manual(driver_art,steer,powered_signal,g.game_time)
 # R is a gearbox switch. It stays closed at a standstill, even with
 # the brake pedal held. Drifting backwards in neutral does not close it.
 var reversing=backing and powered_signal
 if player_unit and player_unit.backup:
  set_pair(player_unit.backup,REVERSE if reversing else -1)
 reverse_beam.visible=reversing and g.darkening>.08
 if reverse_beam.visible:
  var centre=player_unit.backup.get_child(0).position
  centre.x=0.
  centre.z-=.17
  reverse_beam.global_transform=driver_art.global_transform*Transform3D(Basis(Vector3.RIGHT,-.34),centre)

func update(g,lit):
 auto_on=lit
 # Keep the luminous lenses in a daytime shower. Reserve road spill
 # for low light, so the rain transition never relights the scenery.
 var spill_needed=lit and g.darkening>.08
 bind(g)
 player(g)
 var candidates=[]
 for car in g.traffic:
  if car.get("borrowed",false):continue
  if not car.body.visible:continue
  var unit=_equip(g,car.art,car.model,car.rear,car.front)
  var resting=car.get("resting",false)
  set_pair(unit.backup,REVERSE if not resting and car.vel<-.01 else -1)
  if resting:
   _show(unit,0,g.game_time)
   set_pair(car.front,-1)
   set_pair(car.rear,-1)
   continue
  set_pair(car.front,0 if lit else -1)
  set_pair(car.rear,2 if car.get("brake_lit",false) else (1 if lit else -1))
  if car.body.global_position.distance_squared_to(g.actor.global_position)<64.*64.:
   _show(unit,_traffic(g,car,unit),g.game_time)
  elif unit.mask!=0:_show(unit,0,g.game_time)
  if spill_needed:consider(car.front,g.actor.global_position,candidates)
 var service=not g.loan.coach
 var now=g.game_time
 var speed=absf(g.bus_speed)
 if service and speed<brake_history-.032:braking_until=now+.21
 elif not service or speed>brake_history:braking_until=0.
 var braking=speed<.08 or now<braking_until or g.bus_wait>0.
 var coach_unit=bus_owner.get_meta(&"turn_pair")
 if service or not g.loan.active:
  set_pair(coach_unit.backup,REVERSE if service and g.bus_wait<=0. and g.bus_speed<-.01 else -1)
 if service:_show(coach_unit,_bus(g,coach_unit),now)
 elif not g.loan.active:_show(coach_unit,0,now)
 brake_history=speed
 set_pair(coach_front,0 if service and lit else -1)
 set_pair(coach_rear,2 if service and braking else (1 if service and lit else -1))
 if spill_needed and service:consider(coach_front,g.actor.global_position,candidates)
 candidates.sort_custom(func(a,b):return a[0]<b[0])
 var selected=[]
 for i in mini(POOL,candidates.size()):
  var entry=candidates[i]
  var lamp=_beam(entry[1])
  lamp.visible=true
  lamp.light_energy=entry[2]
  selected.append(lamp)
 for lamp in spill:
  if is_instance_valid(lamp) and not selected.has(lamp):lamp.visible=false
 spill=selected

func consider(pair,eye,candidates):
 var relative=eye-pair.global_position
 var distance=relative.length()
 if distance>THROW:return
 var ahead=smoothstep(-9.,6.,relative.dot(pair.global_basis.z))
 var reaches=1.-smoothstep(THROW-18.,THROW,distance)
 var beam=pair.get_node_or_null("LowBeam")
 var bias=4. if beam!=null and beam.visible else 0.
 candidates.append([distance-3.2*ahead-bias,pair,3.6*reaches])

# Amber overlays live on the original fittings. They are hidden between
# pulses to reveal the baked lens. No per-vehicle light or shadow passes.
func _adjust(key,rear,front):
 if rear.has_meta(&"fitted"):return
 var fitment=Placement.FIT[key]
 if fitment.size()>3:
  for i in rear.get_child_count():
   var p=fitment[3]
   p.x*=1. if i==0 else -1.
   rear.get_child(i).position=p
 if key in ["auto","pinkauto"]:
  var mesh=rear.get_child(0).mesh
  mesh.radius=.029 if key=="auto" else .026
  mesh.height=2.*mesh.radius
 if key=="auto":front.get_child(0).position=Vector3(0,.105,1.300)
 rear.set_meta(&"fitted",true)

func _equip(g,art,key,rear,front,fork=null,neck=Vector3.ZERO):
 if art.has_meta(&"turn_pair"):return art.get_meta(&"turn_pair")
 _adjust(key,rear,front)
 var p=Placement.FIT[key]
 var amber=Color("ff920a")
 var nose=g.lamp_pair(fork if fork else art,p[0]-neck,p[2],amber)
 var tail=g.lamp_pair(art,p[1],p[2],amber)
 nose.name="FrontIndicators"
 tail.name="RearIndicators"
 if key in ["bus","privatebus"]:tail.get_child(1).position.x=-.900
 fit(nose,false)
 fit(tail,true)
 for pair in [nose,tail]:
  for lens in pair.get_children():
   lens.material_override=lens_material[3]
   lens.get_child(0).material_override=halo[3]
   lens.visibility_range_end=64.
   lens.visible=false
 var backup=null
 if Placement.REVERSE.has(key):
  var spec=Placement.REVERSE[key]
  backup=g.lamp_pair(art,spec[0],spec[1],WHITE)
  backup.name="ReverseLamps"
  if spec.size()>3:backup.get_child(1).position.x=spec[3]
  for lens in backup.get_children():
   lens.scale.x=spec[2]
   lens.visibility_range_end=64.
  fit(backup,true)
 var unit={"nose":nose,"tail":tail,"backup":backup,"mask":0,"on":0,"since":0.,"held":0,"until":0.,"dwell":false}
 art.set_meta(&"turn_pair",unit)
 return unit

func _show(unit,mask,now):
 if unit.mask!=mask:
  unit.since=now
  unit.mask=mask
 var on=mask if fposmod(now-unit.since,PERIOD)<.5*PERIOD else 0
 if on==unit.on:return
 unit.on=on
 for pair in [unit.nose,unit.tail]:
  if not is_instance_valid(pair):continue
  pair.visible=on!=0
  pair.get_child(0).visible=(on&LEFT)!=0
  pair.get_child(1).visible=(on&RIGHT)!=0

func indicate(g,key):
 if key not in [KEY_COMMA,KEY_PERIOD,KEY_SLASH] or g.mode not in ["jeep","drive","moto"] or not g.board.is_empty():return false
 player(g)
 if not player_unit:return false
 var mask={KEY_COMMA:LEFT,KEY_PERIOD:RIGHT,KEY_SLASH:BOTH}[key]
 command=0 if command==mask else mask
 cancel_ready=false
 turn_origin=null
 player(g)
 if command and not player_unit.mask:g.message("Signals need battery power.")
 return true

func _manual(art,steer,powered,now):
 var unit=art.get_meta(&"turn_pair") if art else null
 if (unit and (not player_unit or unit.tail!=player_unit.tail)) or (not unit and player_unit):
  if player_unit:
   _show(player_unit,0,now)
   if is_instance_valid(player_unit.backup):set_pair(player_unit.backup,-1)
  player_unit=unit
  command=0
  cancel_ready=false
  turn_origin=null
 if not player_unit:return
 if command==LEFT or command==RIGHT:
  # Steering lock falls with speed. Arm on the actual turn so that
  # small steering angles work and turning the wheel at rest does not.
  var forward=art.global_basis.z
  var heading=atan2(forward.x,forward.z)
  if turn_origin==null:turn_origin=heading
  var side=1. if command==LEFT else -1.
  if side*wrapf(heading-turn_origin,-PI,PI)>deg_to_rad(12.):cancel_ready=true
  if cancel_ready and side*steer<=.004:command=0
 _show(player_unit,command if powered else 0,now)

# Project the lane ahead of the front axle. Hysteresis keeps a single
# direction during small wheel corrections and slow tight corners.
func _curve(g,car,unit,speed):
 var now=g.game_time
 if speed>.22:
  var ahead=clampf(speed*1.38,4.,15.)
  var from=car.d
  # The route helper wraps only circuits. At a delivery endpoint the
  # tangent of the first road is unrelated to this vehicle's next move.
  var brain=g.traffic_brain
  if not car.get("plan",{}).is_empty():
   var sideways=brain.shift(car,from+ahead*.65)-brain.shift(car,from)
   if absf(sideways)>.19:
    unit.held=LEFT if sideways>0. else RIGHT
    unit.until=now+.55
    return unit.held
  var a=brain.point(car,from)
  var b=brain.point(car,from+1.2)
  var c=brain.point(car,from+ahead)
  var d=brain.point(car,from+ahead+1.2)
  var v=Vector2(b.z-a.z,b.x-a.x)
  var w=Vector2(d.z-c.z,d.x-c.x)
  var angle=v.angle_to(w)
  if w.length_squared()>.01 and v.length_squared()>.01 and absf(angle)>.35:
   unit.held=LEFT if angle>0. else RIGHT
   unit.until=now+.85
 return unit.held if now<unit.until else 0

func _traffic(g,c,unit):
 if c.has("bay"):
  var task=c.get("pickup",c.get("duty",{}).get("state",""))
  if task=="leaving":return RIGHT
  if task in ["parking","pulling"]:
   var length=c.path.get_baked_length()
   var gap=wrapf(c.bay.d-c.d,-length*.5,length*.5)
   if gap<c.bay.span+maxf(3.,c.vel*1.35):return LEFT
  if task in ["handling","parked"]:return 0
 return _curve(g,c,unit,c.vel)

func _bus(g,unit):
 var brain=g.traffic_brain
 if g.bus_wait>0. or g.bus_door>.001:
  unit.dwell=true
  return RIGHT if g.bus_wait<=.67 else 0
 if unit.dwell:
  unit.held=RIGHT
  unit.until=g.game_time+1.85
  unit.dwell=false
 if brain.coach.is_empty() or brain.stops.is_empty():return 0
 var c=brain.coach
 var gap=fposmod(brain.stops[brain.service12.next_stop(g)]-c.d,c.path.get_baked_length())
 if gap<maxf(5.,g.bus_speed*2.35):return LEFT
 return _curve(g,c,unit,g.bus_speed)

func draw(h):
 if h.g.mode not in ["drive","moto","jeep"] or not player_unit or not (player_unit.mask or player_brake):return
 # Keep the route marker and distance unobstructed at the top centre.
 var damaged=h.g.damage.records.has(vehicle(h.g))
 var mid=Vector2(183.,h.size.y-(253. if damaged else 191.))
 h.box(Rect2(mid-Vector2(80,17),Vector2(160,34)),h.ink,13)
 for side in [LEFT,RIGHT]:
  var dx=Vector2(-1. if side==LEFT else 1.,0.)
  var edge=mid+dx*57.
  var lit=(player_unit.on&side)!=0
  var shade=h.gold if lit else Color("536758")
  h.draw_line(edge-dx*10.,edge+dx*4.,shade,4.,true)
  h.draw_colored_polygon(PackedVector2Array([edge+dx*12.,edge+dx*2.+Vector2.UP*8.,edge+dx*2.+Vector2.DOWN*8.]),shade)
 h.line_text(mid.x,mid.y+5.,"BRAKE" if player_brake else ("HAZARD" if command==BOTH else ("LEFT" if command==LEFT else "RIGHT")),14,Color("ff7560") if player_brake else h.white,h.body,true)
