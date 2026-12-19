extends RefCounted
# Damage belongs to the vehicle slot (including separate taxis), never to a
# shared fleet mesh. Energy and engine losses are tuned for the game.
const Fx=preload("res://road_effects.gd")
const Marks=preload("res://damage_marks.gdshader")
const Road=preload("res://road_dynamics.gd")
const Soft=["Pedestrian","Animal","Chicken","Dog","Bicycle","District edge","Flooded field","River bank","Steep ground"]
# Local coordinates of painted panels, relative to each model's art origin.
# X is front reach, Y rear reach, Z is bumper height in local coordinates.
const Ends={
 "jeep":Vector3(1.72,1.82,.14),"taxi":Vector3(2.17,2.16,.15),"saloon":Vector3(1.98,1.97,.13),
 "matador":Vector3(2.32,2.28,.17),"auto":Vector3(1.16,1.28,.2),"pinkauto":Vector3(1.19,1.32,.2),
 "bus":Vector3(3.57,5.17,.87),"privatebus":Vector3(3.55,5.17,.87),
 "lorry":Vector3(3.48,2.67,.36),"goods":Vector3(3.48,2.67,.36),"classic":Vector3(3.48,2.67,.36),
 "scooter":Vector3(.56,.91,.55),"bullet":Vector3(.5,1.07,.6)}
var records={}
var panels={}
var effects=Fx.new()
var previous_speed=0.
var cooldown=0.
var last_hit=""
var last_slot=""

func setup(g):
 g.jeep.max_contacts_reported=6
 g.jeep.contact_monitor=true
 effects.setup(g)
 if "contacts" in g and not g.contacts.emitters.is_empty():
  for heavy in [false,true]:
   g.contacts.bank["crash" if heavy else "scrape"]=_impact_sound(heavy)

# A short sheet-metal ring over two damped low knocks and a granular scrape.
# Precompute the waveforms once and reuse the game's positional sound pool.
func _impact_sound(heavy):
 var wave=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=24000
 var n=13800 if heavy else 7500
 var data=PackedByteArray()
 data.resize(n*2)
 var noise=RandomNumberGenerator.new()
 noise.seed=30613 if heavy else 3761
 var low=0.
 var rumble=0.
 for i in n:
  var t=float(i)/wave.mix_rate
  var jitter=noise.randf_range(-1.,1.)
  low=lerpf(low,jitter,.29)
  rumble=lerpf(rumble,low,.073)
  var thunk=sin(TAU*(118.-minf(t*134.,27.))*t)*exp(-23.*t)
  var ring=(sin(1508.*t)+.46*sin(7570.*t)+.23*sin(13748.*t))*exp(-15.*t)
  var crush=exp(-9.*t)*(.34+.66*pow(cos(58.*t),4.))
  var sample=(thunk*.5+.21*ring+(rumble*2.1+low+.31*jitter)*crush)
  if heavy and t>.074:
   var s=t-.074
   sample+=(.58*sin(411.*s)+rumble*2.2+.42*low)*exp(-11.6*s)
  data.encode_s16(i*2,roundi(tanh(sample)*minf(1.,(n-i)*.008)*30200.))
 wave.data=data
 return wave

func snapshot():
 return records.duplicate(true)

func restore(data):
 for slot in panels.keys():_remove(slot)
 records.clear()
 cooldown=0.
 previous_speed=0.
 last_slot=""
 effects.clear()
 if not data is Dictionary:return
 for slot in data:
  if not slot is String or not Ends.has(slot.trim_suffix("_2")):continue
  var info=data[slot]
  if not info is Dictionary:continue
  var wear=_number(info.get("wear"),0.,1.)
  if wear<=0.:continue
  records[slot]={"wear":wear,"side":_number(info.get("side"),-1.,1.),"rear":info.get("rear")==true,"fire":_number(info.get("fire"),0.,6.) if wear>=.96 else 0.}

func _number(a,lo,hi):
 if (a is float or a is int) and is_finite(a):return clampf(a,lo,hi)
 return 0.

func loss(slot):
 if not records.has(slot):return 0.
 var wear=records[slot].wear
 return 1. if wear>=.96 else .79*pow(wear,1.24)

func repair(g,slot):
 if not records.has(slot):return false
 records.erase(slot)
 if last_hit==slot:cooldown=0.
 _remove(slot)
 effects.clear()
 g.message("Repairs complete   ·   Serviced and ready to start",2.4)
 return true

func _remove(slot):
 if not panels.has(slot):return
 var item=panels[slot]
 for part in item.nodes:
  if is_instance_valid(part) and part.material_overlay==item.mark:part.material_overlay=null
 panels.erase(slot)

func _point(key,d):
 var ends=Ends[key]
 var width=.17 if key in ["scooter","bullet"] else (.84 if key in ["bus","privatebus","lorry","classic","goods"] else .51)
 return Vector3(width*d.side,ends.z,-ends.y if d.rear else ends.x)

func _mark(slot,key,art):
 if not is_instance_valid(art) or not art.has_meta(&"paint_parts"):return
 if panels.has(slot) and panels[slot].art==art:return
 _remove(slot)
 var d=records[slot]
 var mat=ShaderMaterial.new()
 mat.shader=Marks
 mat.set_shader_parameter("centre",_point(key,d))
 mat.set_shader_parameter("damage",d.wear)
 mat.set_shader_parameter("extent",(.34+sqrt(d.wear)*.94)*(.72 if key in ["scooter","bullet"] else 1.))
 var nodes=[]
 var parts=art.get_meta(&"paint_parts")
 for label in ["Body/paint","Body/alloy","Body/matte","Body/lens"]:
  var obj=parts.get(label)
  if is_instance_valid(obj) and not obj.material_overlay:
   obj.material_overlay=mat
   nodes.append(obj)
 panels[slot]={"art":art,"nodes":nodes,"mark":mat}

func hit(g,slot,key,art,speed,steer,reason):
 var v=absf(speed)
 if reason in Soft or v<2.35 or (last_hit==slot and cooldown>0.):return false
 if not Ends.has(key) or slot=="":return false
 cooldown=.65
 last_hit=slot
 var old=records.get(slot,{}).get("wear",0.)
 var fragile=key in ["bullet","scooter","auto","pinkauto"]
 var heavy=key in ["lorry","classic","goods","bus","privatebus"]
 var severity=clampf((v*v-4.)/295.*(1.21 if fragile else (.86 if heavy else 1.)),.025,1.)
 var wear=minf(1.,old+severity)
 var flaming=wear>=.96 and v>15. and g.weather_amount<.83
 var d={"wear":wear,"rear":speed<0.,"side":clampf(steer*2.3,-1.,1.),"fire":4.8 if flaming else 0.}
 records[slot]=d
 _remove(slot)
 _mark(slot,key,art)
 if is_instance_valid(art):
  var point=art.to_global(_point(key,d))
  if v>5.4:effects.impact(point,art.global_basis.z*signf(speed),severity)
  if "contacts" in g and g.contacts.bank.has("crash"):
   g.contacts.emit(g,"crash" if v>7. else "scrape",point,lerpf(-7.,-.2,severity))
 var result="Engine disabled" if wear>=.96 else ("Power reduced" if wear>.18 else "Body scuffed")
 if flaming:result="Engine fire"
 g.message(result+"   ·   %d%% damage"%roundi(wear*100.),2.2)
 return true

func _burn(g,slot,key,art,running,dt):
 if not records.has(slot) or not is_instance_valid(art):return
 _mark(slot,key,art)
 var d=records[slot]
 var flame=d.fire>0.
 if not flame and (not running or d.wear<.41):return
 var at=Vector3(.06,Ends[key].z+.52,Ends[key].x*.82)
 if key in ["auto","pinkauto"]:at=Vector3(.09,.48,-1.16)
 elif key in ["bullet","scooter"]:at=Vector3(.16,.54,-.18)
 elif key in ["bus","privatebus"]:at.y=1.63;at.z=3.48
 effects.engine(art.to_global(at),d.wear,flame,dt)

func tick(g,dt):
 cooldown=maxf(0.,cooldown-dt)
 effects.light.hide()
 var loan=g.loan
 # Returning borrowed stock to traffic unbinds the overlay. The condition is
 # retained in the save and reapplied if the player borrows it again.
 if last_slot!=loan.slot:
  _remove(last_slot)
  last_slot=loan.slot
 if g.mode=="jeep":
  var v=g.car_velocity
  # Only impulsive chassis contacts count, never braking or a scripted stop.
  if absf(previous_speed)-absf(v)>2.35 and g.jeep.get_contact_count()>0:
   hit(g,"jeep","jeep",g.jeep_art,previous_speed-v,g.car_steer,"Chassis")
  previous_speed=v
  var factor=loss("jeep")
  g.jeep.engine_force*=1.-factor
  if factor>0.:
   for wheel in g.tires:wheel.wheel_friction_slip*=1.-factor*.14
  if factor>=1.:
   g.motor.stop("Needs repair")
   g.engine_on=false
  var contact=0
  for wheel in g.tires:
   if wheel.use_as_traction and wheel.is_in_contact():contact|=1 if wheel.position.x<0 else 2
  var slip=g.jeep.linear_velocity.dot(g.jeep.global_basis.x)-1.016*g.jeep.angular_velocity.y
  effects.tyre(g,g.jeep_art.global_transform,v,-1.016,1.258,dt,slip,contact)
 else:
  previous_speed=0.
  if g.mode=="drive" and loan.active:
   var axle=Road.AXLES[loan.key]
   if not loan.dyn.airborne:
    effects.tyre(g,loan.art.global_transform,loan.dyn.speed,axle[1],axle[3],dt,loan.dyn.lateral+axle[1]*loan.dyn.yaw_rate)
  elif g.mode=="moto" and g.riding.active:
   var m=g.riding.active
   if not m.has("spring") or not m.spring.flying:effects.tyre(g,m.art.global_transform,m.speed,m.tail.z,0.,dt)
 if not records.is_empty():
  _burn(g,"jeep","jeep",g.jeep_art,g.motor.running,dt)
  if loan.art:_burn(g,loan.slot,loan.key,loan.art,loan.active and loan.dyn.running,dt)
  for m in g.riding.machines:_burn(g,m.kind,m.kind,m.art,m.running,dt)
  for slot in records:
   var d=records[slot]
   if d.fire>0.:d.fire=maxf(0.,d.fire-dt*(1.+2.*g.weather_amount))
 effects.tick(g,dt)

func draw(h):
 var g=h.g
 var slot=""
 if g.mode=="drive":slot=g.loan.slot
 elif g.mode=="jeep":slot="jeep"
 elif g.mode=="moto" and g.riding.active:slot=g.riding.active.kind
 if not records.has(slot):return
 var wear=records[slot].wear
 var text="Damage %d%%"%roundi(wear*100.)
 if records[slot].fire>0.:text+="   ·   Engine fire"
 elif wear>=.96:text+="   ·   Engine disabled"
 elif wear>.18:text+="   ·   Power −%d%%"%roundi(loss(slot)*100.)
 var y=h.size.y-230.
 h.box(Rect2(29,y,308,56),h.ink,14)
 h.line_text(46,y+23,text,16,Color("ff966b") if wear>.55 else h.gold)
 h.line_text(46,y+44,"Stop   ·   I  Engine off   ·   U  Repair",14,h.mint)
