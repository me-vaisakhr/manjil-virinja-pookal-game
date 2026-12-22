extends RefCounted

# The listener hears the controlled engine as a centred near-field source,
# and the five nearest public vehicles as independent positional sources.
# All pitch, load, shift and stop events use simulation state, never input.
const Source=preload("res://soundscape.gd")
const Data=preload("res://road_dynamics.gd")
const Air=preload("res://breeze.gd")
var campus=preload("res://school_audio.gd").new()
var canopy=Vector3.INF
var foliage_scan=0.
const NEAR=5
const SWAP_FLOOR=.001
const CROWD_BUDGET=.405
var tails=[]
const BUS="Kadavu roads"
var bank=Source.new()
var online=false
var idle
var power
var beds={}
var nearby=[]
var shots=[]
var spatial=[]
var all=[]
var played=""
var level=0.
var last_gear=0
var speed=0.
var braking=false
var cranking=false
var running=false
var stopped=false
var pending=""
var elapsed=0.
var bird=1.76
var scan=0.
var doors=-1.
var shot_index=0
var pos_index=0
var seed0=RandomNumberGenerator.new()

func player(g,space=false):
 var node
 if space:
  node=AudioStreamPlayer3D.new()
  node.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
  node.panning_strength=.72
  node.max_db=0.
  node.max_distance=85.
  node.attenuation_filter_cutoff_hz=5600.
 else:node=AudioStreamPlayer.new()
 node.bus=BUS
 node.volume_db=-80.
 g.add_child(node)
 all.append(node)
 return node

func setup(g,force=false):
 if online or (not force and (g.test or DisplayServer.get_name()=="headless")):return
 if AudioServer.get_bus_index(BUS)<0:
  AudioServer.add_bus()
  var idx=AudioServer.bus_count-1
  AudioServer.set_bus_name(idx,BUS)
  AudioServer.set_bus_send(idx,"Master")
  # Use a look-ahead gain envelope rather than distorting loud transients.
  var ceiling=AudioEffectHardLimiter.new()
  ceiling.ceiling_db=-2.
  ceiling.release=.115
  AudioServer.add_bus_effect(idx,ceiling)
 seed0.seed=19840615
 if not bank.read_bank():push_warning("Unpacked audio bank absent, synthesizing sources on demand.")
 idle=player(g)
 power=player(g)
 for key in Source.LOOPED:
  var p=player(g,key in ["water","leaves","insects"])
  p.stream=bank.effect(key)
  beds[key]=p
 for i in NEAR:
  nearby.append({"p":player(g,true),"body":null,"key":"","v":0.,"rpm":0.,"gear":1,"load":0.,"gain":0.,"stop":false,"dist":100.})
 # Two spare emitters allow a fading vehicle to keep its playback phase.
 # No node allocation, restarting or seek on a sounding loop.
 for i in 2:tails.append(player(g,true))
 for i in 7:shots.append(player(g))
 for i in 4:spatial.append(player(g,true))
 campus.setup(g,self)
 if g.audio:g.audio.bus=BUS
 for p in g.contacts.emitters:p.bus=BUS
 online=true

func stop():
 # On handback keep the flywheel release, even after the cab has despawned.
 if not online:return
 if running:pending="stop"
 played=""
 running=false
 cranking=false
 braking=false
 speed=0.
 last_gear=0

func silenced(g):
 return g.muted or g.frozen or g.show_map or g.help or g.viewer!=null or g.wardrobe!=null or ("playback" in g and g.playback.opened)

func school_bell(g,point:Vector3):
 if online and not silenced(g):campus.ring(g,point)

func honk(g,key):
 if not online or silenced(g):return
 var kind="horn"
 if key in ["goods","lorry","classic","bus","privatebus"]:kind="airhorn"
 elif key in ["auto","pinkauto","scooter","bullet"]:kind="beep"
 one(kind,.71,.89 if key in ["jeep","bullet","classic"] else 1.)

func one(key,gain,tune=1.,point=null):
 if gain<.003:return
 var p
 if point==null:
  p=shots[shot_index]
  shot_index=(shot_index+1)%shots.size()
 else:
  p=spatial[pos_index]
  pos_index=(pos_index+1)%spatial.size()
  p.global_position=point
 p.stream=bank.effect(key)
 p.pitch_scale=tune
 p.volume_db=linear_to_db(gain)
 p.play()

func mix_loop(p,gain,tune,dt,speed0=9.):
 var alpha=1.-exp(-dt*speed0)
 var old=db_to_linear(p.volume_db)
 var volume=lerpf(old,gain,alpha)
 if gain<.0005 and volume<.001:
  if p.playing:p.stop()
  p.volume_db=-80.
  return
 p.volume_db=linear_to_db(maxf(volume,.0001))
 p.pitch_scale=lerpf(p.pitch_scale,tune,alpha) if p.playing else tune
 if not p.playing:p.play()

static func crossfade(key,rpm):
 var p=Source.TYPES[key]
 return smoothstep(p[0]*1.07,p[1]*.87,rpm)

static func level_at(throttle,shift):
 return (.40+.24*sqrt(clampf(throttle,0.,1.)))*(.68 if shift>0. else 1.)

static func attenuation(distance):
 return (1.-smoothstep(39.,61.,distance))/sqrt(1.+.0115*distance*distance)

func engine(g,owner,dt):
 var k=""
 var revs=0.
 var drive=0.
 var crank=false
 var working=false
 var gear=0
 var shift=0.
 var brake=false
 var v=0.
 var cabin=g.travel_view
 if owner.active:
  k=owner.key
  var d=owner.dyn
  v=absf(d.speed)
  revs=d.rpm
  drive=d.throttle
  gear=d.gear
  crank=d.crank>0.
  working=d.running
  brake=d.braking
  shift=d.shift
 elif g.mode=="moto" and g.riding.active:
  var m=g.riding.active
  k=m.kind
  v=absf(m.speed)
  revs=m.rpm
  drive=m.throttle
  gear=m.gear
  working=m.running
  shift=m.shift
  brake=m.brake
 elif g.mode=="jeep" or g.motor.running or g.motor.crank_time>0.:
  k="jeep"
  var motor=g.motor
  v=absf(g.car_velocity)
  revs=motor.rpm
  drive=motor.throttle
  gear=motor.gear
  working=motor.running
  crank=motor.crank_time>0.
  shift=motor.shift
  brake=motor.brake_request
 elif g.mode=="bike":v=absf(g.speed)
 if pending!="":
  one(pending,.39)
  pending=""
 if k!=played:
  if running and k=="":one("stop",.37)
  running=false
  cranking=false
  braking=false
  speed=0.
  last_gear=gear
  played=k
  level=0.
  if k!="":
   idle.stream=bank.motor(k,false)
   power.stream=bank.motor(k,true)
   idle.volume_db=-80.
   power.volume_db=-80.
 var strength=0.
 var blend=0.
 var tune0=1.
 var tune1=1.
 if k!="":
  var p=Source.TYPES[k]
  var heavy=p[2]==6
  if crank and not cranking:one("starter",.53,.85 if heavy else 1.)
  if working and not running:
   one("kick" if k in ["bullet","scooter"] else "catch",.43,.88 if heavy else 1.1)
  if not working and running:one("stop",.49,.87 if heavy else 1.05)
  if gear!=last_gear:one("shift",.41,.78 if heavy else (1.23 if k in ["bullet","scooter"] else 1.))
  if brake and not braking and v>3.:one("brake",.19 if heavy else .108,.91 if heavy else 1.11)
  if heavy and speed>.22 and v<=.22 and brake:one("hiss",.34)
  if speed-v>maxf(1.95,dt*22.) and v<.4:one("thump",.55)
  if working:
   var modulation=1.+(.004+.009*(1.-drive))*sin(elapsed*10.8)+.004*sin(elapsed*19.2)
   strength=level_at(drive,shift)*(.85 if cabin else 1.)
   if k=="jeep" and g.mode!="jeep":strength*=attenuation(g.actor.position.distance_to(g.jeep.global_position))
   blend=crossfade(k,revs)
   tune0=clampf(revs/p[0]*modulation,.59,2.42)
   tune1=clampf(revs/p[1]*modulation,.40,2.18)
  last_gear=gear
  cranking=crank
  running=working
  braking=brake
 level=lerpf(level,strength,1.-exp(-dt*15.))
 mix_loop(idle,level*sqrt(1.-blend),tune0,dt,25.)
 mix_loop(power,level*sqrt(blend),tune1,dt,25.)
 speed=v
 var wheels=g.mode=="bike"
 var rolling=smoothstep(.08,14.,v)*(.18+.147*g.weather_amount)
 mix_loop(beds.tyres,rolling*(.58 if wheels else 1.),.56+.052*minf(v,28.),dt)
 mix_loop(beds.spokes,.143*smoothstep(.11,3.,v) if wheels else 0.,.48+.164*v,dt)

# Compute approximate drivetrain state for traffic agents, which carry
# road speed but no powered gearbox. Gear hysteresis prevents hunting.
static func rolling_rpm(k,v,gear):
 var data=Data.ENGINES[k]
 var axle=Data.AXLES[k]
 var ratios=data[7]
 var mult=absf(v)*60./(TAU*axle[2])*data[5]
 var rev=mult*ratios[gear]
 if rev>data[3]*.71 and gear<ratios.size()-1:gear+=1
 elif gear>1 and rev<data[2]*1.33:gear-=1
 return Vector2(maxf(data[2],minf(data[3],mult*ratios[gear])),gear)

func consider(candidates,listener,owner,body,key,vel):
 if not body or not body.visible or owner.body==body or key not in Data.ENGINES:return
 var dist=listener.distance_to(body.global_position)
 if dist>63.:return
 var rank=dist
 for slot in nearby:
  if slot.body==body:
   rank-=4.5
   break
 candidates.append({"body":body,"key":key,"v":absf(vel),"dist":dist,"rank":rank})

func crowd(g,owner,delta):
 var listener=g.actor.global_position
 var candidates=[]
 consider(candidates,listener,owner,g.bus,g.service_model,g.bus_speed)
 for c in g.traffic:
  if c.get("borrowed",false) or c.get("resting",false):continue
  consider(candidates,listener,owner,c.body,c.model,c.vel)
 candidates.sort_custom(func(a,b):return a.rank<b.rank)
 var pending0=[]
 var unused=nearby.duplicate()
 for i in mini(candidates.size(),NEAR):
  var c=candidates[i]
  var match0=null
  for slot in unused:
   if slot.body==c.body and slot.key==c.key:
    match0=slot
    break
  if not match0:
   pending0.append(c)
   continue
  unused.erase(match0)
  var heavy=Source.TYPES[c.key][2]==6
  var old_gear=match0.gear
  var profile=rolling_rpm(c.key,c.v,old_gear)
  match0.gear=int(profile.y)
  var gain=attenuation(c.dist)
  var radial=clampf((match0.dist-c.dist)/maxf(delta,.001),-20.,20.)
  match0.dist=c.dist
  var demand=clampf((c.v-match0.v)/maxf(delta,.001)*.26+c.v*.038,0.,1.)
  if old_gear!=match0.gear:
   demand=0.
   if c.dist<10.:one("shift",gain*.12,.83 if heavy else 1.,c.body.global_position)
  if match0.v>=.29 and c.v<.29 and heavy and not match0.stop:
   one("hiss",gain*.27,.98,c.body.global_position)
   match0.stop=true
  if c.v>2.:match0.stop=false
  match0.v=c.v
  match0.load=demand
  match0.rpm=maxf(profile.x,Data.ENGINES[c.key][2]*(1.+demand*.64))*(1.+radial/343.)
  match0.gain=gain*(.198+.15*demand)*(.47 if g.in_house else 1.)
 for slot in unused:
  slot.body=null
  slot.gain=0.
  if pending0.is_empty():continue
  if slot.p.playing and db_to_linear(slot.p.volume_db)>SWAP_FLOOR:
   var replacement=null
   for p in tails:
    if not p.playing:
     replacement=p
     break
   # At most two loud handovers per scan. Defer the next assignment
   # until the previous source has ramped down, even in a packed queue.
   if not replacement:continue
   tails.erase(replacement)
   tails.append(slot.p)
   slot.p=replacement
  var c=pending0.pop_front()
  slot.key=c.key
  slot.body=c.body
  slot.dist=c.dist
  slot.stop=false
  slot.load=0.
  slot.gain=.168*attenuation(c.dist)*(.47 if g.in_house else 1.)
  slot.v=c.v
  slot.rpm=Data.ENGINES[c.key][2]
  slot.gear=1
  slot.p.stream=bank.motor(c.key,false)
  slot.p.volume_db=-80.
  for step in 4:
   var initial=rolling_rpm(c.key,c.v,slot.gear)
   slot.gear=int(initial.y)
   slot.rpm=initial.x
 trim_crowd(nearby)

# Uncorrelated engines add as power. Keep the traffic bed below the near
# motor and leave space for the horn, footsteps and rain in a long queue.
static func trim_crowd(slots):
 var power_sum=0.
 for slot in slots:power_sum+=slot.gain*slot.gain
 if power_sum<=CROWD_BUDGET*CROWD_BUDGET:return
 var scale0=CROWD_BUDGET/sqrt(power_sum)
 for slot in slots:slot.gain*=scale0

# Keep the river at the waterline, including beyond the channel ends.
static func water_source(g,p:Vector3)->Vector3:
 var z=clampf(p.z,-g.CHANNEL_LIMIT,g.CHANNEL_LIMIT)
 return Vector3(clampf(p.x,g.bank_at(z,true),g.bank_at(z,false)),-.225,z)

# Use the roof volumes that already exclude the rain particles. This also
# catches a veranda or a schoolroom where the indoor camera isn't active.
static func under_cover(cover,p:Vector3)->bool:
 var head=Vector4(p.x,p.y+1.22,p.z,1.)
 for j in cover.count:
  var i=3*j
  if absf(cover.planes[i].dot(head))<=1. and absf(cover.planes[i+1].dot(head))<=1. and absf(cover.planes[i+2].dot(head))<=1.:return true
 return false

func environment(g,dt):
 var p:Vector3=g.actor.global_position
 var shore=water_source(g,p)
 var water=1.-smoothstep(1.,8.,p.distance_to(shore))
 var wet=clampf(g.weather_amount,0.,1.)
 var night=maxf(1.-smoothstep(322.,396.,g.mins),smoothstep(1080.,1168.,g.mins))
 var enclosed=g.in_house or (g.travel_view and g.mode in ["drive","ride","bus","jeep"])
 var sheltered=enclosed or (wet>.01 and under_cover(g.rain_cover,p))
 var outdoor=.27 if sheltered else 1.
 if water>0.:beds.water.global_position=shore
 mix_loop(beds.water,water*outdoor*.078*(1.-wet*.48),.88+.022*sin(.53*elapsed),dt,5. if water>0. else 24.)
 mix_loop(beds.rain,wet*(.061 if sheltered else .155),.86+.064*wet,dt,3.)

 # A continuous leaf-noise bed sounds like flowing water everywhere.
 # Reuse the leaf scatterer's local tree list and the actual wind gusts.
 foliage_scan-=dt
 if foliage_scan<=0.:
  foliage_scan=.36
  var best=16.*16.
  canopy=Vector3.INF
  for at in g.groves.nearby:
   var d=p.distance_squared_to(at)
   if d<best:
    best=d
    canopy=at
  if canopy.is_finite():
   beds.leaves.global_position=canopy
   beds.insects.global_position=Vector3(canopy.x,p.y,canopy.z)
 var foliage=1.-smoothstep(4.,16.,p.distance_to(canopy)) if canopy.is_finite() else 0.
 var gust=smoothstep(.36,.59,Air.sample(g.water_clock,p,wet).length())
 var chorus=smoothstep(-.48,.57,sin(elapsed*.65)+.4*sin(elapsed*1.25))
 mix_loop(beds.leaves,foliage*gust*outdoor*(1.-.72*wet)*.047,.91+.09*gust,dt,4.)
 mix_loop(beds.insects,foliage*chorus*night*(1.-wet)*outdoor*.039,.92+.024*sin(elapsed*.68),dt,4.)
 bird-=dt
 if bird<=0.:
  if foliage>0. and wet<.55 and night<.75:
   one("koel" if seed0.randf()>.48 else "myna",.098*foliage*outdoor*(1.-night),seed0.randf_range(.87,1.07),canopy)
  bird=seed0.randf_range(6.,16.)
 # Inside the classroom its roof softens the rain, but the children and
 # the teacher are under that same roof as the listener.
 campus.tick(g,dt,.27 if enclosed else 1.)

func tick(g,owner,dt):
 if not online:return
 if silenced(g):
  if not stopped:
   campus.stop()
   for p in all:p.stream_paused=true
   if g.audio:g.audio.stop()
   for p in g.contacts.emitters:p.stop()
   stopped=true
  return
 if stopped:
  # Resume sustained engines and ambience only. Discard an old horn
  # or a door sound instead of playing the tail after a long pause.
  for p in all:
   if p in shots or p in spatial:p.stop()
   p.stream_paused=false
  stopped=false
 elapsed+=dt
 engine(g,owner,dt)
 environment(g,dt)
 scan+=dt
 if scan>=.087:
  crowd(g,owner,scan)
  scan=0.
 for p in tails:
  if p.playing:mix_loop(p,0.,p.pitch_scale,dt,49.)
 for slot in nearby:
  if is_instance_valid(slot.body):
   var p=slot.p
   p.global_position=slot.body.global_position+Vector3.UP*.71
   var muffled=1. if g.in_house else smoothstep(8.,31.,slot.dist)
   var fade=1.-exp(-dt*8.)
   var cutoff=lerpf(4850.,1450. if g.in_house else 2210.,muffled)
   var db=lerpf(-9.,-18.,muffled)
   if absf(p.attenuation_filter_cutoff_hz-cutoff)>5.:p.attenuation_filter_cutoff_hz=lerpf(p.attenuation_filter_cutoff_hz,cutoff,fade)
   if absf(p.attenuation_filter_db-db)>.05:p.attenuation_filter_db=lerpf(p.attenuation_filter_db,db,fade)
   var base=Source.TYPES[slot.key][0]
   mix_loop(p,slot.gain,clampf(slot.rpm/base,.59,3.35),dt,10.)
  elif slot.p.playing:mix_loop(slot.p,0.,slot.p.pitch_scale,dt,49.)
 if doors>=0. and g.bus.global_position.distance_to(g.actor.global_position)<21.:
  if (g.bus_door>=.975 and doors<.975) or (g.bus_door<=.015 and doors>.015):
   one("clack",.29*attenuation(g.actor.global_position.distance_to(g.bus.global_position)),.86,g.bus.global_position)
 doors=g.bus_door
