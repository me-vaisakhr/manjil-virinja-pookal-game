extends RefCounted
# Damage belongs to the vehicle slot (including separate taxis), never to a
# shared fleet mesh. Energy and engine losses are tuned for the game.
const Fx=preload("res://road_effects.gd")
const Tyres=preload("res://wheel_damage.gd")
const Crush=preload("res://crumple.gd")
const Road=preload("res://road_dynamics.gd")
const Soft=["Pedestrian","Animal","Chicken","Dog","Bicycle","District edge","Flooded field","River bank","Steep ground"]
# Local coordinates of painted panels, relative to each model's art origin.
# X is front reach, Y rear reach, Z is bumper height in local coordinates.
const Ends={
 "bike":Vector3(.81,.96,.66),"jeep":Vector3(1.72,1.82,.14),"taxi":Vector3(2.17,2.16,.15),"saloon":Vector3(1.98,1.97,.13),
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
var debris=[]
var locks={}

func setup(g):
 g.jeep.max_contacts_reported=6
 g.jeep.contact_monitor=true
 effects.setup(g)
 if "contacts" in g and not g.contacts.emitters.is_empty():
  for heavy in [false,true]:
   g.contacts.bank["crash" if heavy else "scrape"]=_impact_sound(heavy)

  g.contacts.bank["shatter"]=_pane_sound()

# Laminated glass stays in the frame. A sharp snap, then a short series
# of quieter, uneven ticks. Reuse the existing positional sound pool.
func _pane_sound():
 var wave=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=24000
 var data=PackedByteArray()
 data.resize(2*12000)
 var rng=RandomNumberGenerator.new()
 rng.seed=517
 var phase=0.
 var pitch=0.
 var next=0
 var energy=0.
 for i in 12000:
  if i==next:
   pitch=rng.randf_range(.51,1.8)
   energy=rng.randf_range(.28,.89)*exp(-i/5400.)
   next=i+rng.randi_range(37,180+int(i*.15))
  phase+=pitch
  var snap=rng.randf_range(-1.,1.)
  var s=(.59*sin(phase)+.27*sin(phase*1.53)+.65*snap)*energy
  data.encode_s16(i*2,roundi(tanh(s)*minf(1.,(12000-i)*.01)*32000.))
  energy*=.983
 wave.data=data
 return wave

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
 var saved={}
 for slot in records:
  if not records[slot].get("transient",false):saved[slot]=records[slot].duplicate(true)
 return saved

func restore(data):
 for slot in panels.keys():_remove(slot)
 records.clear()
 cooldown=0.
 previous_speed=0.
 locks.clear()
 _clear_debris()
 effects.clear()
 if not data is Dictionary:return
 for slot in data:
  if not slot is String or not Ends.has(slot.trim_suffix("_2")):continue
  var info=data[slot]
  if not info is Dictionary:continue
  var wear=_number(info.get("wear"),0.,1.)
  if wear<=0.:continue
  var parts={}
  if info.get("parts") is Dictionary:
   for name in Crush.FLAGS:
    if info.parts.get(name)==true:parts[name]=true
  var flats=Tyres.load_flats(info,slot) if parts.has("wheel") else []
  records[slot]={"flat":flats[0] if flats else "","flats":flats,"wear":wear,"transient":false,"parts":parts,"pull":_number(info.get("pull"),-1.,1.),
   "sites":Crush.load_sites(info.get("sites")),"side":_number(info.get("side"),-1.,1.),"rear":info.get("rear")==true,"fire":_number(info.get("fire"),0.,6.) if wear>=.96 else 0.}

func _number(a,lo,hi):
 if (a is float or a is int) and is_finite(a):return clampf(a,lo,hi)
 return 0.

func _upgrade(d):
 if not d.has("sites"):
  d.merge({"parts":{},"sites":[],"pull":0.,"transient":false})
 if not d.has("flats"):d.flats=[d.flat] if d.get("flat","")!="" else []
 return d

func components(slot):
 return records[slot].get("parts",{}).duplicate() if records.has(slot) else {}

func loss(slot):
 if not records.has(slot):return 0.
 var wear=records[slot].wear
 return 1. if wear>=.96 else .79*pow(wear,1.24)

func repair(g,slot):
 if not records.has(slot):return false
 records.erase(slot)
 locks.erase(slot)
 if slot=="jeep" and "motor" in g:
  g.motor.antifreeze=1.
  g.motor.temp=minf(g.motor.temp,85.)
 elif "loan" in g and g.loan.slot==slot and g.loan.dyn:
  g.loan.dyn.coolant=1.
  g.loan.dyn.temp=minf(g.loan.dyn.temp,85.)
 if last_hit==slot:cooldown=0.
 _remove(slot)
 effects.clear()
 g.message("Repairs complete   ·   Serviced and ready to start",2.4)
 return true

func _remove(slot):
 if not panels.has(slot):return
 Tyres.release(panels[slot])
 Crush.release(panels[slot])
 panels.erase(slot)

func _point(key,d):
 var ends=Ends[key]
 var width=.17 if key in ["scooter","bullet"] else (.84 if key in ["bus","privatebus","lorry","classic","goods"] else .51)
 return Vector3(width*d.side,ends.z,-ends.y if d.rear else ends.x)

func _mark(slot,key,art,animate=false,before={},prior=[]):
 if not is_instance_valid(art) or not art.has_meta(&"paint_parts"):return
 if panels.has(slot) and panels[slot].art==art:return
 _remove(slot)
 # An NPC vehicle can be lent to the player while its damage is still
 # visible. There must be only one owner for a given set of panel overrides.
 for other in panels.keys():
  if panels[other].art==art:
   if records[other].get("transient",false):clear_transient(other)
   else:_remove(other)
 var d=_upgrade(records[slot])
 # Reconstruct a single scuff for saves made before contact-point damage.
 if d.sites.is_empty():
  Crush.record(d,key,Ends[key],_point(key,d),{},0.,0.,d.wear)
 panels[slot]=Crush.bind(art,d,animate,before)
 Tyres.bind(panels[slot],d.flats,animate,prior)
 if d.transient:
  # NPC stock has a fitted headlight pair but no player light controller.
  for pair in art.get_children():
   if pair.has_meta("glass") and pair.has_node("LowBeam") and pair.get_child(0).position.z>0.:
    Crush.darken(panels[slot],d.parts,pair,[])

# Shards have no blocking bodies. They bounce on the local road, then leave
# the pool so collisions never add obstacles for following traffic.
func _clear_debris():
 for bit in debris:
  if is_instance_valid(bit.node):bit.node.queue_free()
 debris.clear()

func _shed(g,art,d,before,point):
 var lens=(d.parts.has("lamp_l") and not before.has("lamp_l")) or (d.parts.has("lamp_r") and not before.has("lamp_r"))
 var trim=d.parts.has("bumper") and not before.has("bumper")
 if not lens and not trim:return
 var r=d.sites[0]
 var inward=Vector3(r[3],0.,r[4])
 var tangent=Vector3(-r[4],0.,r[3])
 var width=r[9] if r.size()==10 else 0.
 for i in (7 if lens else 2):
  if debris.size()>=16:break
  var part=MeshInstance3D.new()
  var strip=trim and i==0
  var mesh=PrismMesh.new()
  mesh.size=Vector3(.18,.027,.032) if strip else Vector3(.023+.006*i,.019+.004*(i%3),.008)
  mesh.left_to_right=.15+.1*i
  var finish=StandardMaterial3D.new()
  finish.albedo_color=Color("4d5559") if strip else Color("b6c5c9")
  finish.metallic=.75 if strip else .18
  finish.roughness=.31 if strip else .12
  mesh.material=finish
  part.mesh=mesh
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  g.add_child(part)
  # Scatter to either side of a post, not straight through its centre.
  var side=1. if i%2==0 else -1.
  var offset=tangent*(width+.026)*side+Vector3.UP*(-.11 if strip else .12)
  part.global_transform=Transform3D(art.global_basis,point+art.global_basis*offset)
  var impulse=tangent*side*(.53+.28*i)+Vector3.UP*(.37+.23*(i%4))-inward*(.26+.21*(i%3))
  debris.append({"node":part,"v":art.global_basis*impulse,"life":3.+.29*i,"spin":3.+2.5*i})

func _scatter(g,dt):
 for i in range(debris.size()-1,-1,-1):
  var b=debris[i]
  b.life-=dt
  if b.life<=0.:
   b.node.queue_free()
   debris.remove_at(i)
   continue
  if b.life<.33:b.node.scale=Vector3.ONE*(b.life/.33)
  if b.spin==0.:continue
  b.v.y-=dt*9.81
  var p=b.node.global_position+b.v*dt
  var floor_y=g.surface_height(p.x,p.z)+.028
  b.node.rotate_object_local(Vector3(.69,.24,.58).normalized(),dt*b.spin)
  if p.y<floor_y:
   p.y=floor_y
   b.v*=Vector3(.51,-.31,.51)
   if b.v.y<.53:
    b.node.rotation.x=0.
    b.node.rotation.z=0.
    b.spin=0.
  b.node.global_position=p

func hit(g,slot,key,art,speed,steer,reason,impact={}):
 var v=absf(impact.get("speed",speed))
 var slide=absf(impact.get("slide",0.))
 var scrape=v<2.35 and slide>=3.2
 if reason in Soft or (v<2.35 and not scrape) or locks.has(slot):return false
 if not Ends.has(key) or slot=="":return false
 cooldown=.65
 locks[slot]=cooldown
 last_hit=slot
 var d=_upgrade(records.get(slot,{"wear":0.,"fire":0.,"transient":impact.get("transient",false)}))
 var fragile=key in Crush.SINGLE
 var heavy=key in ["lorry","classic","goods","bus","privatebus"]
 var severity=clampf((v*v-4.)/295.*(1.21 if fragile else (.86 if heavy else 1.)),.025,1.)
 if scrape:severity=.011
 var wear=minf(1.,d.wear+severity)
 var flaming=key!="bike" and wear>=.96 and v>15. and g.weather_amount<.83
 d.wear=wear
 d.side=clampf(steer*2.3,-1.,1.)
 d.rear=speed<0.
 if flaming:d.fire=4.8
 var before=d.parts.duplicate()
 Crush.record(d,key,Ends[key],impact.get("point",_point(key,d)),impact,v,slide,severity)
 var local=Crush.location(d.sites[0])
 # Previous tyres have already settled by the end of the impact lock.
 # Rebinding the body panels must never inflate them for a second hit.
 var prior=d.flats.duplicate()
 var normal=Vector3(d.sites[0][3],0.,d.sites[0][4])
 for label in Tyres.strike(art,key,local,normal,impact.get("span",0.),v):
  if label not in d.flats:d.flats.append(label)
 if d.flats:
  d.flat=d.flats[0]
  d.parts.wheel=true
  # Opposite flats balance the lateral drag. A centre fork has no bias.
  var bias=0.
  for label in d.flats:
   if label.ends_with("L"):bias+=1.
   elif label.ends_with("R"):bias-=1.
  d.pull=clampf(bias,-1.,1.)
 d.side=clampf(local.x/Crush.WIDTH[key],-1.,1.)
 d.rear=local.z>0. if key=="bike" else local.z<0.
 records[slot]=d
 _remove(slot)
 _mark(slot,key,art,true,before,prior)
 if is_instance_valid(art):
  if impact.get("paired",false) and panels.has(slot) and key not in Crush.TWO:
   # Contact stops both swept hulls. Use each body's own crush allowance
   # to carry the two sprung masses into the closing gap before recoil.
   var item=panels[slot]
   var site=d.sites[0]
   if site[6]>.01 and absf(site[4])>.85:
    item.rest=art.position
    item.travel=art.basis*(-Vector3(site[3],0.,site[4]))*minf(.26,site[6]*.83)
  var point=art.to_global(local)
  if "inertia" in g and v>3.:
   g.inertia.jolt(art,Vector3(d.sites[0][3],0.,d.sites[0][4]),v)
  _shed(g,art,d,before,point)
  if v>5.4 or slide>4.:
   var r=d.sites[0]
   effects.impact(point,art.global_basis*Vector3(-r[3],0.,-r[4]),severity)
  if "contacts" in g and g.contacts.bank.has("crash"):
   if not before.has("windscreen") and d.parts.has("windscreen") and g.contacts.bank.has("shatter"):
    g.contacts.emit(g,"shatter",point,-4. if d.parts.has("glass_shattered") else -10.)
   g.contacts.emit(g,"crash" if v>7. else "scrape",point,lerpf(-7.,-.2,severity))
 if not d.transient:
  var result="Engine disabled" if wear>=.96 else ("Power reduced" if wear>.18 else "Body scuffed")
  if key=="bike":result="Bicycle damaged"
  elif flaming:result="Engine fire"
  elif wear<.96 and d.parts.has("radiator"):result="Radiator leaking"
  elif wear<.96 and d.parts.has("wheel"):result="Wheel out of alignment"
  if d.flats:result+="   ·   "+Tyres.description(d)
  elif d.parts.has("windscreen"):result+="   ·   Cracked glass"
  g.message(result+"   ·   %d%% damage"%roundi(wear*100.),2.2)
 return true

func _mechanics(g,slot,key,d,dt):
 var cooling=d.parts.has("radiator")
 var drift=d.pull*(d.wear*.033+.021*minf(2.,d.flats.size()))
 var lamps=g.atmosphere.lamps if "atmosphere" in g else null
 var item=panels.get(slot)
 if slot=="jeep":
  if item:Crush.darken(item,d.parts,lamps.jeep_front if lamps else null,g.beams)
  if g.mode=="jeep":
   g.jeep.steering=g.car_steer+drift*smoothstep(0.,3.,absf(g.car_velocity))
   if cooling and g.motor.running:g.motor.antifreeze=maxf(0.,g.motor.antifreeze-dt*.049)
 elif g.loan.slot==slot:
  var l=g.loan
  if item:Crush.darken(item,d.parts,l.front,l.beams)
  if not l.active:return
  if cooling and l.dyn.running:l.dyn.coolant=maxf(0.,l.dyn.coolant-dt*.049)
  if drift!=0. and not l.dyn.airborne:
   l.dyn.yaw_rate+=drift*clampf(l.dyn.speed,-7.,7.)*dt
 elif key in ["bullet","scooter"]:
  var m=g.riding.active
  if m and m.kind==key and item:
   var pair=lamps.drive_lens[key][0] if lamps and lamps.drive_lens.has(key) else null
   Crush.darken(item,d.parts,pair,[m.lamp])

func _burn(g,slot,key,art,running,dt):
 if not records.has(slot) or not is_instance_valid(art):return
 _mark(slot,key,art)
 var d=records[slot]
 _mechanics(g,slot,key,d,dt)
 var flame=d.fire>0.
 if not flame and (not running or (d.wear<.41 and not d.parts.has("radiator"))):return
 var at=Vector3(.06,Ends[key].z+.52,Ends[key].x*.82)
 if key in ["auto","pinkauto"]:at=Vector3(.09,.48,-1.16)
 elif key in ["bullet","scooter"]:at=Vector3(.16,.54,-.18)
 elif key in ["bus","privatebus"]:at.y=1.63;at.z=3.48
 effects.engine(art.to_global(at),d.wear,flame,dt)

func tick(g,dt,publish=true):
 cooldown=maxf(0.,cooldown-dt)
 effects.light.hide()
 var loan=g.loan
 for slot in locks.keys():
  locks[slot]-=dt
  if locks[slot]<=0.:locks.erase(slot)
 if not debris.is_empty():_scatter(g,dt)
 if g.mode=="jeep":
  var v=g.car_velocity
  # Only impulsive chassis contacts count, never braking or a scripted stop.
  if g.get("incidents")==null and absf(previous_speed)-absf(v)>2.35 and g.jeep.get_contact_count()>0:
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
  if records.has("bike") and g.bicycle:
   _mark("bike","bike",g.bicycle.get_node_or_null("Bike"))
   if g.mode=="bike":g.speed*=maxf(0.,1.-.43*records.bike.wear*dt)
  for slot in panels.keys():
   var item=panels[slot]
   if not is_instance_valid(item.art):
    _remove(slot)
    if records[slot].get("transient",false):records.erase(slot)
   else:
    if item.age<2.5 or not item.hinges.is_empty():Crush.animate(item,dt)
    Tyres.animate(item,dt)
  for slot in records:
   var d=records[slot]
   if d.fire>0.:d.fire=maxf(0.,d.fire-dt*(1.+2.*g.weather_amount))
 effects.tick(g,dt,publish)

func draw(h):
 var g=h.g
 var slot=""
 if g.mode=="drive":slot=g.loan.slot
 elif g.mode=="jeep":slot="jeep"
 elif g.mode=="bike":slot="bike"
 elif g.mode=="moto" and g.riding.active:slot=g.riding.active.kind
 if not records.has(slot):return
 var wear=_upgrade(records[slot]).wear
 var text="Damage %d%%"%roundi(wear*100.)
 if records[slot].fire>0.:text+="   ·   Engine fire"
 elif records[slot].flats:text+="   ·   "+Tyres.description(records[slot])
 elif slot=="bike":text+="   ·   Bicycle"
 elif wear>=.96:text+="   ·   Engine disabled"
 elif records[slot].parts.has("radiator"):text+="   ·   Coolant leak"
 elif records[slot].parts.has("wheel"):text+="   ·   Wheel bent"
 elif records[slot].parts.has("lamp_l") or records[slot].parts.has("lamp_r"):text+="   ·   Headlamp broken"
 elif wear>.18:text+="   ·   Power −%d%%"%roundi(loss(slot)*100.)
 var y=h.size.y-230.
 h.box(Rect2(29,y,308,56),h.ink,14)
 h.line_text(46,y+23,text,16,Color("ff966b") if wear>.55 else h.gold)
 h.line_text(46,y+44,"Stop   ·   U  Repair" if slot=="bike" else "Stop   ·   I  Engine off   ·   U  Repair",14,h.mint)

func clear_transient(slot):
 if records.has(slot) and records[slot].get("transient",false):
  _remove(slot)
  records.erase(slot)
  locks.erase(slot)
