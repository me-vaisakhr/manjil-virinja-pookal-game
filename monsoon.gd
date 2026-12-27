extends RefCounted
# Accumulated surface water, separate from the instantaneous rain rate.
# Wheel tracks and the ground shader share this depression profile in metres.
const FX=preload("res://road_effects.gd")
const U=Vector3.UP
const Rain=preload("res://rain_reaction.gd")
const Pose=preload("res://social_pose.gd")
const EVENTS=["step_a","step_b","step_c","step_d"]
var fill=0.
var film=0.
var roof_flow=0.
var eaves=preload("res://eaves.gd").new()
var spray_fx=preload("res://road_spray.gd").new()
var reflections:ShaderMaterial
var surface_on=false
var last_sky:Color
var published_ground:ShaderMaterial
var published_fill=NAN
var published_film=NAN
const SKY=["sky_tint","zenith","cloud_light","cloud_shade","mist_cover","drift","vapour"]

var previous={}
var frame=0
var sound_wait=0.
var rings=0
var steps=0
var foot_wait=0.
var reactions={}
var rng=RandomNumberGenerator.new()

func restore(data):
 fill=clampf(float(data.get("rainwater",0.)),0.,1.)
 film=clampf(float(data.get("road_film",fill)),0.,1.)
 roof_flow=clampf(float(data.get("roof_water",0.)),0.,1.)

func reset_surface():
 fill=0.
 film=0.
 roof_flow=0.

# Wet aggregate saturates first. A deeper reservoir feeds the hollows
# and the shoulders as the thinner surface film evaporates. The pans
# on the roof drain independently for a few seconds after the shower.
func collect(rain,dt,sun=1.):
 if dt<=0.:return
 var flux=clampf(rain,0.,1.)
 var drying=(.47+.53*clampf(sun,0.,1.))*(1.-flux)
 film=clampf(film+dt*(.64*flux-.024*drying),0.,1.)
 fill=clampf(fill+dt*(.106*flux-.007*drying),0.,1.)
 var drain=1.46 if flux>roof_flow else .63
 roof_flow=lerpf(roof_flow,flux,1.-exp(-dt*drain))
 if roof_flow<.0001:roof_flow=0.

func prime(g):
 spray_fx.prime(g)
 eaves.prime(g)
 _publish(g,true)

func finish_prime(g):
 eaves.finish_prime()
 spray_fx.tick(g,0.)
 _publish(g)

func _publish(g,warm=false):
 var ground=g.ground_shader
 if ground!=published_ground:
  published_ground=ground
  published_fill=NAN
  published_film=NAN
 if fill!=published_fill:
  ground.set_shader_parameter("standing_water",fill)
  published_fill=fill
 if film!=published_film:
  ground.set_shader_parameter("road_film",film)
  published_film=film
 var detail=int(g.water_mat.get_shader_parameter("water_detail"))
 var show=warm or (fill>.028 and detail>0)
 if show and not reflections:
  reflections=ShaderMaterial.new()
  reflections.shader=preload("res://puddle_film.gdshader")
  reflections.render_priority=-4
  for key in ["routes","hollows","gravel"]:
   reflections.set_shader_parameter(key,ground.get_shader_parameter(key))
 if show!=surface_on:
  surface_on=show
  ground.next_pass=reflections if show else null
 if not show:return
 var sky=g.water_mat.get_shader_parameter("sky_tint")
 if sky!=null and sky!=last_sky:
  last_sky=sky
  for key in SKY:reflections.set_shader_parameter(key,g.water_mat.get_shader_parameter(key))
 reflections.set_shader_parameter("water_detail",detail)
 reflections.set_shader_parameter("standing_water",fill)
 reflections.set_shader_parameter("storm",g.weather_amount)
 reflections.set_shader_parameter("clock_s",g.water_clock)
 reflections.set_shader_parameter("day_light",g.atmosphere.daylight)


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
 var low=.768-.30*fill
 var high=.93-.30*fill
 var first=.68*_sample(x/67.,z/67.)
 # The second normalized texture sample contributes at most .32.
 # Skip it only where the exact smoothstep result is provably zero
 # or saturated; wet margins are still sampled at full resolution.
 if first+.32<=low:return 0.
 if first>=high:return fill
 var hollow=first+.32*_sample((x*.8+z*.6)/143.+.37,(z*.8-x*.6)/143.+.19)
 return fill*smoothstep(low,high,hollow)

func paddy(g,p):
 if g.paddy.contains(p):return true
 return (absf(p.x-8.8)<3.4 or absf(p.x-16.5)<3.4) and (absf(p.z-6.45)<4.19 or absf(p.z-17.55)<4.19)

func ring(g,p,field):
 var mat=g.floodbeds[0].material_override if field else g.ground_shader
 mat.set_shader_parameter(EVENTS[rings%4],Vector3(p.x,p.z,g.water_clock))
 if not field and surface_on:reflections.set_shader_parameter(EVENTS[rings%4],Vector3(p.x,p.z,g.water_clock))
 rings+=1

func spray(g,at,out,along,speed,amount,foot=false):
 # Each streak starts at the contact patch. The fan keeps a little of
 # the tyre's momentum and widens sideways as the displaced volume grows.
 var lift=minf(5.75,.93+.48*speed)*sqrt(amount)
 var width=minf(5.3,1.16+.46*speed)*sqrt(amount)
 spray_fx.burst(g,at,out,along,speed,amount,foot)
 # A few larger drops reuse the general effects pool.
 for i in (1 if foot else 2):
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
 reactions[id]={"who":m,"out":out,"clock":-t*.75,"high":high>.66,"rest":[]}

# Only undo transforms still owned by this particular splash. Walkers
# may skip their normal pose for a tick or take up a prop in the meantime.
func _clear(r):
 for item in r.rest:
  if is_instance_valid(item[0]) and item[0].transform==item[2]:item[0].transform=item[1]
 r.rest.clear()

func _free(g,m):
 if not Rain.available(m) or m.get("replying",false):return false
 if g.hero==m:return Rain._free(g) and Rain.hands_free(g)
 for w in g.walker:
  if w.m.root==m.root:return not w.get("working",false)
 return true

func _duck(g,m,r):
 var t=r.clock
 var axis=m.root.global_basis.orthonormalized().transposed()*r.out
 var side=1. if axis.x>=0. else -1.
 var w=smoothstep(0.,.16,t)*(1.-smoothstep(.32,.86,t))
 var guard=smoothstep(.025,.20,t)*(1.-smoothstep(.42,.94,t))
 var lean=.32 if r.high else .145
 # Duck away from the near wheel. The pelvis remains over the feet and
 # the arms move independently of the steering/umbrella/tea controllers.
 var free=_free(g,m)
 if free:
  Pose._lean(m,r,Vector3((-.145+axis.z*lean)*w,-axis.x*.26*w,-axis.x*lean*w))
 Pose._tip(r,m.head,Vector3(-(.206 if r.high else .42)*w,-axis.x*.48*w,-axis.x*.117*w))
 if not free:return
 var near=0 if side>0. else 1
 if r.high:
  # A high fan reaches the face. Raise the near forearm against the
  # water, with the opposite hand extended for balance.
  Rain.guard(g,m,r.rest,near,Vector3(-.306*side,1.48,-.325),Vector3(.21*side,1.,-.22),Vector3(side,0.,.52),guard)
 else:
  # At ankle height check the wet hem and keep both hands clear.
  Rain.guard(g,m,r.rest,near,Vector3(-.48*side,1.12,-.265),Vector3(-side,-.57,-.24),U,guard)
 Rain.guard(g,m,r.rest,1-near,Vector3(.619*side,1.15 if r.high else 1.036,-.123),Vector3(side,-.38,-.15),U,guard)

func react(g,dt):
 for id in reactions.keys():
  var r=reactions[id]
  var m=r.who
  _clear(r)
  if not is_instance_valid(m.root) or m.root.has_meta(&"road_injury"):
   reactions.erase(id)
   continue
  r.clock+=dt
  if r.clock>1.08 or (m==g.hero and (g.mode!="foot" or not g.board.is_empty() or g.cafe.locked() or g.swimming.wet or not g.fauna.handling.is_empty() or g.groves.busy() or not g.paddy.action.is_empty())):
   reactions.erase(id)
   continue
  if r.clock<0. or r.clock>.94:continue
  # Acknowledge the first contact of this fan of road spray, after
  # the drops have travelled from the tyre. A low splash is milder.
  if r.clock-dt<0.:
   preload("res://nuance.gd").feel(m,"disgust",1.36,.94 if r.high else .56)
  _duck(g,m,r)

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
 collect(g.weather_amount,dt,g.atmosphere.daylight*(1.-.57*g.atmosphere.cloud))
 _publish(g)
 eaves.tick(g,dt)
 spray_fx.tick(g,dt)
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
    spray(g,q,side,-g.hero.root.global_basis.z,minf(1.85,g.speed),amount,true)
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
