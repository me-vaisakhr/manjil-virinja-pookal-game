extends RefCounted
# Accumulated surface water, separate from the instantaneous rain rate.
# Wheel tracks and the ground shader share this depression profile in metres.
const FX=preload("res://road_effects.gd")
const U=Vector3.UP
const EVENTS=["step_a","step_b","step_c","step_d"]
var fill=0.
var previous={}
var frame=0
var sound_wait=0.
var rings=0
var steps=0
var foot_wait=0.
var reactions={}
var rng=RandomNumberGenerator.new()

func collect(rain,dt):
 fill=clampf(fill+dt*(rain*.103-(1.-rain)*.007),0.,1.)

# The same bilinear samples drive the shader and wheel contacts. Two
# rotated scales keep successive stretches of a road from repeating.
var hollows:Image
func hollows_image():
 if not hollows:
  var noise=FastNoiseLite.new()
  noise.seed=19840705
  noise.frequency=.053
  noise.fractal_octaves=4
  noise.fractal_gain=.54
  hollows=noise.get_seamless_image(512,512,false,false,.12)
 return hollows

func _sample(x,z):
 var q=Vector2(x,z)*512.-Vector2.ONE*.5
 var u=floori(q.x)
 var v=floori(q.y)
 var a=u&511
 var b=v&511
 var c=(u+1)&511
 var d=(v+1)&511
 var lo=lerpf(hollows.get_pixel(a,b).r,hollows.get_pixel(c,b).r,q.x-u)
 var hi=lerpf(hollows.get_pixel(a,d).r,hollows.get_pixel(c,d).r,q.x-u)
 return lerpf(lo,hi,q.y-v)

func pool(x,z):
 if fill<=.015:return 0.
 if not hollows:hollows_image()
 var hollow=.68*_sample(x/67.,z/67.)+.32*_sample((x*.8+z*.6)/143.+.37,(z*.8-x*.6)/143.+.19)
 return fill*smoothstep(.814-.24*fill,.925-.24*fill,hollow)

func paddy(g,p):
 if g.paddy.contains(p):return true
 return (absf(p.x-8.8)<3.4 or absf(p.x-16.5)<3.4) and (absf(p.z-6.45)<4.19 or absf(p.z-17.55)<4.19)

func ring(g,p,field):
 var mat=g.floodbeds[0].material_override if field else g.ground_shader
 mat.set_shader_parameter(EVENTS[rings%4],Vector3(p.x,p.z,g.water_clock))
 rings+=1

func spray(g,at,out,along,speed,amount):
 # Each streak starts at the contact patch. The fan keeps a little of
 # the tyre's momentum and widens sideways as the displaced volume grows.
 var lift=minf(5.75,.93+.48*speed)*sqrt(amount)
 var width=minf(5.3,1.16+.46*speed)*sqrt(amount)
 for i in roundi(5.+10.*amount):
  var vel=out*width*rng.randf_range(.46,1.1)+along*rng.randf_range(-.24,.13)*speed
  vel.y=lift*rng.randf_range(.43,1.04)
  g.damage.effects.spawn(FX.DROP,at+U*.035,vel,vel.y*.204,rng.randf_range(.027,.094))
 if speed>2. and amount>.16:
  var human=g.mode=="foot" and g.board.is_empty() and not g.swimming.wet and not g.cafe.locked()
  if human:hit(g.hero,at,out,along,width,lift)
  for w in g.walker:
   if w.m.root.visible:hit(w.m,at,out,along,width,lift)
 if sound_wait<=0.:
  g.contacts.emit(g,"splash",at,-15.+minf(10.,speed)*amount)
  sound_wait=.17

func hit(m,at,out,along,width,lift):
 var v=m.root.global_position-at
 var d=out.dot(v)
 if d<.04 or d>4.2 or absf(v.dot(along))>.44+.45*d:return
 var t=d/maxf(.1,width)
 var high=t*(lift-4.905*t)-v.y
 if high<.14:return
 var id=m.root.get_instance_id()
 if reactions.has(id):return
 reactions[id]={"who":m,"side":signf(m.root.global_basis.x.dot(out)),"clock":-t*.75,"high":high>.66}

func react(g,dt):
 for id in reactions.keys():
  var r=reactions[id]
  var m=r.who
  r.clock+=dt
  if r.clock>1.08 or (m==g.hero and (g.mode!="foot" or not g.board.is_empty() or g.cafe.locked() or g.swimming.wet or not g.fauna.handling.is_empty() or g.groves.busy() or not g.paddy.action.is_empty())):
   reactions.erase(id)
   continue
  if r.clock<0. or r.clock>.8:continue
  var flinch=smoothstep(0.,.09,r.clock)*(1.-smoothstep(.26,.8,r.clock))
  m.body.rotation.z=lerpf(m.body.rotation.z,-r.side*.26,flinch)
  m.head.rotation=m.head.rotation.lerp(Vector3(-.34,-r.side*.58,-.12*r.side),flinch)
  # The free hand shields the eyes. Leave the umbrella hand on its grip.
  m.arms[0].rotation=m.arms[0].rotation.lerp(Vector3(1.24 if r.high else .54,-.23,-.47),flinch)
  m.fore[0].rotation=m.fore[0].rotation.lerp(Vector3(1.53,.21,.78),flinch)

func wheels(g,art,hubs,dt):
 if not art.is_visible_in_tree() or art.global_position.distance_squared_to(g.pos)>35.*35.:return
 var axis=art.global_basis.x
 axis.y=0.
 axis=axis.normalized()
 for node in hubs:
  var p=node.global_position
  var key=node.get_instance_id()
  var state=previous.get(key)
  if state==null or state.frame!=frame-1:
   previous[key]={"p":p,"frame":frame,"next":0.}
   continue
  var travel=p-state.p
  state.p=p
  state.frame=frame
  state.next-=dt
  travel.y=0.
  var speed=travel.length()/dt
  if speed<.52 or speed>44. or state.next>0.:continue
  if node is VehicleWheel3D and not node.is_in_contact():continue
  var contact=p
  var amount=0.
  var field=false
  # Sample the swept tyre at most every 28 cm, even at low frame rates.
  var n=clampi(ceili(travel.length()/.28),1,6)
  for i in n:
   var q=p-travel*(float(i)/n)
   var bed=paddy(g,q)
   var water=clampf(g.farm_level*14.,0.,1.) if bed else pool(q.x,q.z)
   if water<=amount or (not bed and (g.road_distance(q.x,q.z)>3.57)):continue
   contact=q
   field=bed
   amount=water
  if amount<.08:continue
  contact.y=g.farm_level if field else g.tyre_height(contact.x,contact.z)
  if p.y-contact.y>.76 or p.y<contact.y-.1:continue
  var lateral=art.to_local(p).x
  var side=signf(lateral) if absf(lateral)>.1 else (1. if rings%2 else -1.)
  spray(g,contact,axis*side,travel.normalized(),speed,amount)
  ring(g,contact,field)
  state.next=.089

func tick(g,dt):
 frame+=1
 collect(g.weather_amount,dt)
 g.ground_shader.set_shader_parameter("standing_water",fill)
 sound_wait-=dt
 foot_wait-=dt
 if g.mode=="foot" and g.board.is_empty() and g.speed>.19 and foot_wait<=0.:
  var side=g.hero.root.global_basis.x.normalized()*(1. if steps%2 else -1.)
  var q=g.pos+side*.13
  var field=paddy(g,q)
  var amount=clampf(g.farm_level*11.,.18,1.) if field else pool(q.x,q.z)
  if amount>.06 and (field or (g.road_distance(q.x,q.z)<3.57)):
   q.y=g.farm_level if field else g.tyre_height(q.x,q.z)
   if absf(g.pos.y-q.y)<.16:
    ring(g,q,field)
    spray(g,q,side,-g.hero.root.global_basis.z,minf(1.85,g.speed),amount)
    foot_wait=clampf(.55/g.speed,.19,.52)
    steps+=1
 if fill<.06 and (absf(g.pos.x)>80. or absf(g.pos.z)>112.):return
 for car in g.traffic:
  if not car.get("borrowed",false):wheels(g,car.art,car.roll,dt)
 if not g.loan.coach:wheels(g,g.bus_art,g.bus_hubs,dt)
 if g.mode=="drive" and g.loan.active and not g.loan.dyn.airborne:
  wheels(g,g.loan.art,g.loan.contact.hubs.map(func(h):return h.node),dt)
 if g.mode=="jeep":wheels(g,g.jeep_art,g.tires,dt)
 if g.mode=="moto" and g.riding.active:
  var m=g.riding.active
  if not m.has("spring") or not m.spring.flying:wheels(g,m.art,[m.front,m.rear],dt)
 if g.mode=="bike" or g.oars_and_pedals.pushing:wheels(g,g.bicycle,g.wheels,dt)
