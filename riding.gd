extends RefCounted

# A single-track vehicle model. Origins sit on the contact plane halfway
# between axles. Positive local Z is forward, positive local X rider's left.
const Fleet=preload("res://fleet.gd")
const Rider=preload("res://rider.gd")
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const Separation=preload("res://separation.gd")
const X=Vector3.RIGHT
const Z=Vector3.BACK
# Game tuning including rider mass, total wheel reduction and clutch thresholds.
# Speeds and engine outputs are approximations for village roads.
const SPECS={
 "scooter":{"label":"Bajaj Chetak","home":Vector3(-6.75,0,12.35),"yaw":1.57,
 "rear_share":.61,"com":.68,"dive_rate":.0061,"spring":15.4,"drag_area":.67,"mass":173.,"torque":9.1,"idle":1190.,"up":4870.,"down":1870.,"limit":6500.,
 "ratios":[14.4,9.8,6.8,5.1],"tank":5.,"axis":U,"reach":.95,"stand":.193},
 "bullet":{"label":"Bullet 350","home":Vector3(-6.93,0,10.74),"yaw":1.57,
 "rear_share":.56,"com":.65,"dive_rate":.0072,"spring":13.4,"drag_area":.74,"mass":246.,"torque":24.2,"idle":918.,"up":3850.,"down":1460.,"limit":5350.,
 "ratios":[16.7,10.8,7.6,5.5],"tank":10.,"axis":Vector3(0,1,-.492),"reach":1.08,"stand":.213}}
var machines=[]
var active=null
var player_probe=CapsuleShape3D.new()

func setup(g):
 player_probe.height=1.55
 player_probe.radius=.278
 for kind in ["scooter","bullet"]:
  var art=Fleet.mount(g,kind)
  var spec=SPECS[kind]
  var front=art.get_node("FrontWheel")
  var rear=art.get_node("RearWheel")
  var fork=art.get_node("Fork")
  var blocker=g.make_barrier(art,.38,1.,spec.reach*1.95)
  blocker.get_child(0).position.y=.51
  var body=BoxShape3D.new()
  body.size=Vector3(.61,1.43,spec.reach*2.)
  var lamp=SpotLight3D.new()
  lamp.rotation.y=PI
  lamp.position=Vector3(0,.96,.724)-fork.position
  lamp.spot_range=15.
  lamp.spot_angle=24.
  lamp.light_color=Color("ffe4aa")
  lamp.light_energy=2.5
  fork.add_child(lamp)
  var m={"kind":kind,"label":spec.label,"spec":spec,"art":art,"front":front,"rear":rear,"fork":fork,
   "hub":front.position,"tail":rear.position,"neck":fork.position,"base":front.position.z-rear.position.z,
   "automatic":true,"body":body,"blocker":blocker,"lamp":lamp,"stand":stand(art,spec.stand),"fuel":spec.tank}
  m.clocks=null
  m.controls=preload("res://moto_controls.gd").new()
  m.controls.attach(m)
  machines.append(m)
  park(g,m,spec.home,spec.yaw)

func stand(art,h):
 var c=Craft.new()
 var steel=Color("44413a")
 c.rod(-X*.129,X*.129,.013,steel)
 for s in [-1.,1.]:
  var tip=Vector3(s*.144,.009-h,.019)
  c.rod(X*s*.104,tip,.012,steel)
  c.box(tip,Vector3(.048,.016,.057),Color("292b2a"))
 c.rod(Vector3(.133,-.125,.01),Vector3(.215,-h+.031,-.042),.009,steel)
 return c.flush(art,Vector3(0,h,.009))

func park(g,m,p,yaw):
 m.controls.reset()
 if m.get("clocks"):
  m.clocks.clear()
  m.clocks=null
 m.merge({"state":"park","yaw":yaw,"speed":0.,"rpm":0.,"running":false,"throttle":0.,
  "gear":1,"spin":0.,"spin_front":0.,"lean":0.,"steer":0.,"t":0.,"shift":0.,
  "clutch":0.,"slip":0.,"front_comp":0.,"rear_comp":0.,"front_rate":0.,"rear_rate":0.,
  "accel":0.,"grade":0.,"reverse":0.,"elapsed":0.,"side":1.,"brake":false,"plant":1.},true)
 m.art.position=p
 m.stand.rotation.x=0.
 m.lamp.visible=false
 align_chassis(g,m)
 m.blocker.global_transform=m.art.global_transform
 m.blocker.collision_layer=4

func reset(g):
 show_cockpit(g,false)
 for m in machines:
  # Do not recover a bike into another machine left on the verge.
  for at in [m.spec.home,Vector3(-7.35,0,12.35),Vector3(-4.55,0,12.35),Vector3(-5.45,0,10.83)]:
   if not Separation.parking_clear(g,m.art,m.kind,at,m.spec.yaw):continue
   if not dry(g,at) or in_lane(g,m,at,m.spec.yaw):continue
   at.y=g.surface_height(at.x,at.z)
   var frame=Basis(U,m.spec.yaw)
   if not clear(g,m,m.body,at,U*.892,frame):continue
   var saddle=at+frame*Rider.start(m.kind,1.)
   if not clear(g,m,player_probe,saddle,U*.94,Basis.IDENTITY):continue
   park(g,m,at,m.spec.yaw)
   break
  if m.state!="park":park(g,m,m.art.position,m.yaw)
 active=null
 if g.mode=="moto":g.leave_vehicle(g.START)
 
func snapshot():
 var out=[]
 for m in machines:
  var p=m.art.position if m.state=="park" else m.spec.home
  out.append([p.x,p.z,m.yaw if m.state=="park" else m.spec.yaw,m.fuel])
 return out

func restore(g,rows):
 if not rows is Array or rows.size()!=machines.size() or active:return
 for i in rows.size():
  var row=rows[i]
  if not row is Array or row.size()!=4:continue
  if not row.all(func(x):return (x is float or x is int) and is_finite(x)):continue
  var m=machines[i]
  var p=Vector3(row[0],0,row[1])
  m.fuel=clampf(row[3],0.,m.spec.tank)
  # Earlier releases stored the scooter close to the oncoming bus lane.
  if m.kind=="scooter" and p.distance_to(Vector3(-3.44,0.,7.14))<.02:continue
  if m.kind=="bullet" and p.distance_to(Vector3(-4.38,0,10.74))<.02:continue
  if not g.in_region(p.x,p.z,1.25) or not dry(g,p):continue
  if in_lane(g,m,p,row[2]):continue
  if not Separation.parking_clear(g,m.art,m.kind,p,row[2]):continue
  p.y=g.surface_height(p.x,p.z)
  if passage(g,m,p,row[2],true):park(g,m,p,row[2])

func near(g):
 if g.mode!="foot" or g.in_house or g.hailed or not g.board.is_empty():return null
 var best=null
 var d=1.71
 for m in machines:
  var length=m.art.position.distance_to(g.actor.position)
  if length<d and length<g.bicycle.position.distance_to(g.actor.position):
   d=length
   best=m
 return best

func prompt(g):
 if g.mode=="moto" and active:
  var m=active
  g.active="Motorcycle"
  if m.state!="ride":g.prompt=("Getting on" if m.state=="mount" else "Parking")+"   ·   "+m.label
  elif absf(m.speed)>.32:g.prompt="SPACE   Brake     V   View"
  elif not m.running:g.prompt="Park     I   Start     U   Refill"
  elif in_lane(g,m,m.art.position,m.yaw):g.prompt="Pull off the road to park"
  else:g.prompt="Park     I   Ignition     V   View"
  return true
 var nearby=near(g)
 if nearby:
  g.active="Motorcycle"
  g.prompt="Ride the "+nearby.label
  return true
 return false

func control(g,key):
 if g.mode!="moto" or not active:return false
 var m=active
 if key not in [KEY_L,KEY_V,KEY_U,KEY_I,KEY_T,KEY_J,KEY_K]:return false
 if m.state!="ride":return true
 if key==KEY_T:
  m.automatic=not m.automatic
  g.message("Automatic shifts" if m.automatic else "Manual gears    J   Down     K   Up    ·    Assisted clutch",2.6)
 if key in [KEY_J,KEY_K] and not m.automatic:
  var gear=m.gear+(1 if key==KEY_K else -1)
  var wheel_rpm=maxf(0.,m.speed)*60./(TAU*m.tail.y)
  if gear<1 or gear>4 or m.shift>.001 or wheel_rpm*m.spec.ratios[gear-1]>m.spec.limit:
   g.message("Gear unavailable at this speed.",1.25)
  else:
   m.gear=gear
   m.shift=.218
 if key==KEY_L:m.lamp.visible=not m.lamp.visible
 if key==KEY_V:
  g.travel_view=not g.travel_view
  g.yaw=m.yaw+PI
  g.pitch=.35 if g.travel_view else .274
  g.gaze_return=0.
 if key==KEY_U:
  if absf(m.speed)>.1 or m.running:g.message("Stop first and switch off with I.")
  else:
   m.fuel=m.spec.tank
   if "damage" not in g or not g.damage.repair(g,m.kind):g.message("Petrol topped up. Press I to start.")
   if g.has_method("save_game"):g.save_game()
 if key==KEY_I:
  if "damage" in g and g.damage.loss(m.kind)>=1.:g.message("Engine damaged. Press U for service.")
  elif m.fuel<=0.:g.message("Out of petrol. Stop and press U to refill.")
  else:
   m.running=not m.running
   g.message(m.label+("   ·   Engine started" if m.running else "   ·   Engine off"),1.4)
 return true

func interact(g):
 if g.mode=="moto" and active:
  var m=active
  if m.state!="ride":return true
  if absf(m.speed)>.32:
   g.message("Brake before stepping off.")
   return true
  if in_lane(g,m,m.art.position,m.yaw):
   g.message("Leave the traffic lane clear. Park on the verge.")
   return true
  var side=m.side
  if not safe_side(g,m,side):side=-side
  if not safe_side(g,m,side):
   g.message("Find some level space to step off.")
   return true
  m.side=side
  show_cockpit(g,false)
  m.state="exit"
  m.running=false
  m.rpm=0.
  m.elapsed=0.
  m.speed=0.
  m.throttle=0.
  g.travel_view=false
  return true
 var m=near(g)
 if not m:return false
 var loc=m.art.to_local(g.actor.position)
 var side=1. if loc.x>=0. else -1.
 if not safe_side(g,m,side):
  g.message("Walk round to the other side of the "+m.label+".")
  return true
 # When walking up to a headlamp or tail lamp, go round the bars.
 var path=[g.actor.position]
 if absf(loc.x)<.58:
  path.append(m.art.to_global(Vector3(side*.655,0,loc.z)))
 path.append(m.art.to_global(Rider.start(m.kind,side)))
 for i in range(1,path.size()):
  var seg=path[i]-path[i-1]
  var count=ceili(seg.length()/.16)
  for j in count:
   var p=path[i-1]+seg*float(j+1)/float(count)
   if not clear(g,m,player_probe,p,U*.94,Basis.IDENTITY):
    g.message("Approach the seat from the side.")
    return true
 m.approach=path
 m.anchor=path.pop_front()
 m.face=g.hero.root.rotation.y
 m.elapsed=0.
 m.side=side
 m.state="mount"
 m.blocker.collision_layer=0
 m.t=0.
 g.mode="moto"
 g.actor.velocity=Vector3.ZERO
 g.speed=0.
 g.travel_view=false
 g.use_view=false
 g.gaze_return=0.
 active=m
 return true

func clear(g,m,shape,p,offset,basis,mask=1|2|4|16):
 var ask=PhysicsShapeQueryParameters3D.new()
 ask.collision_mask=mask
 ask.exclude=[m.blocker.get_rid()]
 ask.shape=shape
 ask.transform=Transform3D(basis,p+offset)
 return g.get_world_3d().direct_space_state.intersect_shape(ask,1).is_empty()

func safe_side(g,m,side):
 var q=m.art.to_global(Rider.start(m.kind,side))
 return dry(g,q) and absf(q.y-g.surface_height(q.x,q.z))<.14 and clear(g,m,player_probe,q,U*.94,Basis.IDENTITY)

func in_lane(g,m,p,yaw):
 var forward=Basis(U,yaw).z
 for s in [-1.,0.,1.]:
  var q=p+s*forward*m.spec.reach
  if g.road_distance(q.x,q.z)<3.03:return true
 return false

func dry(g,p,riding=false):
 if not g.in_region(p.x,p.z,.12):return false
 # Keep parking and spawning on land. A rider can roll down a bank.
 if not g.crossing_at(p.x,p.z):
  if riding:
   if g.river_depth(p.x,p.z)>1.03:return false
  elif p.x>g.bank_at(p.z,true)-.25 and p.x<g.bank_at(p.z,false)+.25:return false
 if p.x>5.23 and p.x<20.13 and (absf(p.z-6.45)<4.27 or absf(p.z-17.55)<4.27):return false
 return true


func tick(g,dt,move,braking):
 var m=active
 if not m:return
 if m.state=="mount" and not m.approach.is_empty():
  var to=m.approach[0]-m.anchor
  m.anchor=m.anchor.move_toward(m.approach[0],dt*1.54)
  var facing=atan2(-to.x,-to.z)
  var remain=m.anchor.distance_to(m.art.to_global(Rider.start(m.kind,m.side)))
  facing=lerp_angle(m.yaw+PI-.35*m.side,facing,smoothstep(0.,.39,remain))
  m.face=lerp_angle(m.face,facing,minf(1.,dt*13.))
  if m.anchor.distance_squared_to(m.approach[0])<.00001:m.approach.pop_front()
  g.actor.position=m.anchor
  return
 if m.state!="ride":
  var mounting=m.state=="mount"
  m.elapsed+=dt
  var t=minf(1.,m.elapsed/(1.57 if m.kind=="bullet" else 1.32))
  m.t=t if mounting else 1.-t
  m.steer=move_toward(m.steer,0.,dt*2.7)
  m.lean=move_toward(m.lean,0.,dt*1.98)
  m.accel=0.
  m.plant=1.
  m.stand.rotation.x=1.36*smoothstep(.6,.91,m.t)
  align_chassis(g,m,dt)
  if t>=1.:
   if mounting:
    m.state="ride"
    m.running=m.fuel>0.
    m.rpm=m.spec.idle if m.running else 0.
    g.message("W   Throttle     S   Brake / push back     A D   Steer     V   View",4.1)
   else:
    var spot=m.art.to_global(Rider.start(m.kind,m.side))
    spot.y=g.surface_height(spot.x,spot.z)+.021
    park(g,m,m.art.position,m.yaw)
    g.leave_vehicle(spot)
    g.hero.root.rotation=Vector3(0,m.yaw+PI-.35*m.side,0)
    active=null
    g.finished(m.label+" parked.")
    return
 else:
  # Use a short integration step, including at low frame rates. Maximum
  # distance per check (~17 cm) stays much smaller than either wheel.
  var steps=maxi(1,ceili(minf(dt,.2)*120.))
  for i in steps:
   integrate(g,m,minf(dt,.2)/steps,move,braking)
  m.plant=move_toward(m.plant,1.-smoothstep(.19,1.67,m.speed),dt*4.5)
  align_chassis(g,m,dt)
 if g.gaze_return<=0.:
  if g.travel_view:g.yaw=m.yaw+PI
  elif m.state=="ride":g.yaw=lerp_angle(g.yaw,m.yaw+PI,1.-exp(-dt*4.3))
 g.actor.position=m.art.position.lerp(m.art.to_global(Rider.start(m.kind,m.side)),1.-m.t)
 g.speed=m.speed

func motor(m,dt,axis,brake):
 var spec=m.spec
 m.brake=brake or axis<-.1
 m.throttle=move_toward(m.throttle,1. if m.running and not brake and axis>.1 else 0.,dt*4.25)
 m.shift=maxf(0.,m.shift-dt)
 var wheel_rpm=maxf(0.,m.speed)*60./(TAU*m.tail.y)
 var ratio=spec.ratios[m.gear-1]
 if m.automatic and m.shift<=0.:
  var changed=m.gear
  if m.gear<4 and wheel_rpm*ratio>spec.up:changed+=1
  elif m.gear>1 and wheel_rpm*ratio<spec.down:changed-=1
  if changed!=m.gear:
   m.gear=changed
   m.shift=.218
   ratio=spec.ratios[m.gear-1]
 # Disengage when shifting, or stopped with a closed throttle. Match
 # revs to the driven wheel again as the clutch takes up.
 var coupled=m.running and m.shift<.125 and not (m.brake and m.speed<1.5) and (m.throttle>.01 or wheel_rpm*ratio>spec.idle)
 m.clutch=move_toward(m.clutch,1. if coupled else 0.,dt*(8.2 if coupled else 16.))
 var driven=wheel_rpm*ratio*(1.+m.slip)
 var idle=spec.idle*(1.+.63*m.throttle)
 var revs=lerpf(idle,maxf(idle,driven),m.clutch) if m.running else 0.
 m.rpm=lerpf(m.rpm,revs,1.-exp(-dt*14.))
 if not m.running:return 0.
 m.fuel=maxf(0.,m.fuel-dt*(.00009+.00076*m.throttle*m.rpm/spec.limit))
 if m.fuel<=0.:
  m.running=false
  return 0.
 var band=m.rpm/spec.limit
 var torque=spec.torque*maxf(.38,1.-1.21*(band-.595)*(band-.595))
 var wheel_force=.89*torque*ratio/m.tail.y
 return wheel_force*m.throttle*(1.-smoothstep(.94,1.,band))*m.clutch*(1.-smoothstep(0.,.133,m.shift))

func integrate(g,m,dt,move,brake):
 if m.art.has_meta(&"walker_brake"):
  brake=true
  move.y=0.
  if absf(m.speed)<.05:m.art.remove_meta(&"walker_brake")
 var spec=m.spec
 var v=m.speed
 var loss=g.damage.loss(m.kind) if "damage" in g else 0.
 if loss>=1.:m.running=false
 var drive=motor(m,dt,move.y,brake)*(1.-loss)
 if m.has("spring") and m.spring.flying:
  drive=0.
 var road=g.road_distance(m.art.position.x,m.art.position.z)<2.97
 var mu=(.76 if road else .565)*(1.-.34*clampf(g.weather_amount,0.,1.))
 var front_drop=m.front.get_meta(&"tyre_drop",0.)
 var rear_drop=m.rear.get_meta(&"tyre_drop",0.)
 var front_loss=smoothstep(0.,.16,front_drop/m.hub.y)
 var rear_loss=smoothstep(0.,.16,rear_drop/m.tail.y)
 var grip=9.81*mu*cos(m.grade)*(1.-.14*loss)*(1.-.38*front_loss-.27*rear_loss)
 var sign_turn=signf(-move.x)
 var steering=minf(.49,atan(grip*m.base*.84/maxf(1.,v*v)))
 m.steer=move_toward(m.steer,sign_turn*steering,dt*1.29)
 var curvature=clampf(tan(m.steer)/m.base,-.91*grip/maxf(1.,v*v),.91*grip/maxf(1.,v*v))
 var air=m.has("spring") and m.spring.flying
 if air:curvature=0.
 var centripetal=curvature*v*v
 # Tyre forces share a friction circle. Drive is rear-only and braking
 # is split across both contact patches. Weight transfers downhill and
 # towards the front when slowing. Gravity itself is not grip-limited.
 var limit=sqrt(maxf(.01,grip*grip-centripetal*centripetal))
 var downhill=9.81*sin(m.grade)
 var rear=clampf(spec.rear_share+(m.accel+downhill)*spec.com/(m.base*9.81),.18,.87)
 var requested=0. if m.brake else drive/spec.mass
 var powered=minf(requested,limit*rear)
 var slip=clampf((requested-powered)/maxf(.3,requested),0.,1.)
 m.slip=lerpf(m.slip,.21*slip,1.-exp(-dt*10.))
 var braking=7.7 if brake else (4.2 if m.brake else 0.)
 var front_share=.71 if brake else .61
 var front_brake=minf(braking*front_share,limit*(1.-rear))
 var engine_brake=0.
 if m.running and m.throttle<.035 and v>0.:
  var compression=.74 if m.kind=="bullet" else .37
  engine_brake=compression*m.clutch*(spec.ratios[m.gear-1]/spec.ratios[0])*(.6+1.3*m.rpm/spec.limit)
 var rear_brake=minf(braking*(1.-front_share)+engine_brake,limit*rear)
 var rolling=(.016 if road else .052)*9.81*cos(m.grade)
 var resistance=rolling+.61*spec.drag_area*v*v/spec.mass+.48*(front_loss+rear_loss)
 var next=move_toward(v+(powered-downhill)*dt,0.,dt*(resistance+front_brake+rear_brake))
 if air:next=v-dt*.61*spec.drag_area*v*absf(v)/spec.mass
 if move.y<-.1 and not brake and v<.06:m.reverse+=dt
 else:m.reverse=0.
 # Walking a stopped machine backwards with both feet on the ground.
 if m.reverse>.35:
  m.brake=false
  var walking_force=clampf(1.31+downhill*.37,.4,2.2)
  next=move_toward(minf(0.,v),-.78,dt*walking_force)
 elif v<0.:next=move_toward(v,0.,dt*(3.1 if brake else 1.77))
 else:
  if v<.07 and (move.y<=0 or not m.running or brake):next=0.
  # Top speed follows wheel torque, gearing and aerodynamic load.
  next=maxf(0.,next)
 var delta=(v+next)*.5*dt
 var turn=delta*curvature
 var forward=Basis(U,m.yaw+turn*.5).z
 # Constrain the unsteered rear patch, then recover the frame midpoint.
 var course=wrapf(m.yaw+turn,-PI,PI)
 var p=m.art.position+forward*delta*cos(m.grade)+(Basis(U,course).z-Basis(U,m.yaw).z)*m.base*.5
 if absf(delta)>.000001 and not passage(g,m,p,course):
  next=v*m.art.get_meta(&"walker_retained",0.)
  if m.art.has_meta(&"walker_retained"):m.art.remove_meta(&"walker_retained")
  delta=0.
  if g.left<=.1:g.message("Path blocked. Hold S to walk back.",1.5)
 else:
  m.art.position=p
  m.yaw=course
 var target=-atan(centripetal/9.81)*smoothstep(.42,2.6,absf(next))
 m.lean=lerpf(m.lean,clampf(target,-.476,.476),1.-exp(-dt*6.75))
 m.accel=lerpf(m.accel,clampf((next-v)/dt,-7.,4.),1.-exp(-dt*11.))
 m.spin=fposmod(m.spin+delta*(1.+m.slip)/(m.tail.y-rear_drop),TAU)
 m.spin_front=fposmod(m.spin_front+delta/((m.hub.y-front_drop)*cos(m.steer)),TAU)
 m.speed=next

func axis_to_motion(m):return Basis(U,m.yaw).z*m.speed

func passage(g,m,p,course,restoring=false):
 if not restoring:
  var centre=Separation.flat(p)
  var axis=Separation.axis(course)
  var half=Separation.SMALL[m.kind]
  var old=Separation.flat(m.art.position)
  var last=Separation.axis(m.yaw)
  var contact={}
  if not Separation.passage(g,m.art,m.kind,p,course,m.art.position,m.yaw,.035,contact):
   if g.get("incidents"):
    contact.velocity=axis_to_motion(m)
    g.incidents.committed(g,m.kind,m.kind,m.art,contact.reason,contact)
   elif "damage" in g:g.damage.hit(g,m.kind,m.kind,m.art,m.speed,m.steer,Separation.obstacle(g,m.art,centre,axis,half,old,last))
   return false
  if "fauna" in g and g.fauna.blocks(centre,axis,half,old,last):return false
 var axes=Basis(U,course)
 var lead=p+axes.z*m.spec.reach
 var tail=p-axes.z*m.spec.reach
 if not dry(g,lead,not restoring) or not dry(g,tail,not restoring):return false
 var a=g.surface_height(lead.x,lead.z)
 var b=g.surface_height(tail.x,tail.z)
 if absf(a-b)>.87*m.spec.reach:return false
 var climb=atan2(a-b,m.spec.reach*2.)
 var slope=axes*Basis(X,-climb)
 p.y=(a+b)*.5
 if not clear(g,m,m.body,p,slope.y*.892,slope):
  if not restoring and "damage" in g and absf(m.speed)>2.35 and not clear(g,m,m.body,p,slope.y*.892,slope,1|2|4):
   if g.get("incidents"):g.incidents.small_wall(g,m.kind,m.art,axis_to_motion(m),p,slope,m.body,m.blocker)
   else:g.damage.hit(g,m.kind,m.kind,m.art,m.speed,m.steer,"Obstacle")
  return false
 # Villagers are animated models without physics bodies.
 for i in range(1,g.cast.size()):
  var r=g.cast[i].root
  if not r.visible or r.position.distance_squared_to(p)>4.:continue
  var local=axes.transposed()*(r.position-p)
  if absf(local.x)<.543 and absf(local.z)<m.spec.reach+.244 and absf(local.y)<1.14:
   # A walker moving into our side should not trap a rider trying to retreat.
   if p.distance_squared_to(r.position)<m.art.position.distance_squared_to(r.position):
    if g.get("incidents"):g.incidents.committed(g,m.kind,m.kind,m.art,"Pedestrian",{"other":r,"velocity":axis_to_motion(m)})
    return false
 return true

func align_chassis(g,m,dt=0.):
 var yaw=Basis(U,m.yaw)
 var turn=Basis(m.spec.axis.normalized(),m.steer)
 var hub=m.neck+turn*(m.hub-m.neck)
 var origin=m.art.position
 var front=origin+yaw*hub
 var rear=origin+yaw*m.tail
 var fy=g.surface_height(front.x,front.z)
 var ry=g.surface_height(rear.x,rear.z)
 # Fork dive and rear squat move the sprung frame, not the tyre patches.
 # A pair of damped springs lags the transfer of weight. Riders feel
 # the front compress on braking, then settle after the lever releases.
 var dive=clampf(-m.accel*m.spec.dive_rate,-.02,.04)
 var squat=clampf(m.accel*.0047,-.017,.022)
 if dt>0.:
  var count=maxi(1,ceili(minf(dt,.2)*120.))
  var h=minf(dt,.2)/count
  var omega=m.spec.spring
  for i in count:
   m.front_rate+=h*((dive-m.front_comp)*omega*omega-1.43*omega*m.front_rate)
   m.rear_rate+=h*((squat-m.rear_comp)*omega*omega-1.61*omega*m.rear_rate)
   m.front_comp+=h*m.front_rate
   m.rear_comp+=h*m.rear_rate
  dive=m.front_comp
  squat=m.rear_comp
 m.grade=atan2(fy-ry,hub.z-m.tail.z)
 var front_drop=m.front.get_meta(&"tyre_drop",0.)
 var rear_drop=m.rear.get_meta(&"tyre_drop",0.)
 var rake=atan2(fy-ry-dive+squat-front_drop+rear_drop,hub.z-m.tail.z)
 var basis=yaw*Basis(X,-rake)*Basis(Z,m.lean)
 var y0=ry-squat-rear_drop-m.tail.z*sin(rake)
 if not m.has("spring"):m.spring=preload("res://sprung_mass.gd").new()
 var base_height=ry-m.tail.z*sin(m.grade)
 var lift=m.spring.step(dt,base_height,.074,2.06)-base_height
 origin.y=y0+.004+lift
 m.art.transform=Transform3D(basis,origin)
 m.fork.basis=turn
 m.front.basis=turn*Basis(X,m.spin_front)
 m.rear.basis=Basis(X,m.spin)
 # Resolve vertical hub displacement against the actual contact plane. Axle
 # projection accounts for the tyre disk tipping into a bend.
 var plane=yaw*Basis(X,-m.grade)
 var normal=plane.y
 var ground=Vector3(origin.x,ry-m.tail.z*sin(m.grade),origin.z)
 for front_axle in [true,false]:
  var wheel=m.front if front_axle else m.rear
  var home=hub if front_axle else m.tail
  var radial=m.hub.y-front_drop if front_axle else m.tail.y-rear_drop
  var camber=normal.dot(wheel.global_basis.x)
  var projected=radial*sqrt(maxf(.1,1.-camber*camber))+.003
  var h=(origin+basis*home-ground).dot(normal)
  wheel.position=home+U*clampf((projected-h)/maxf(.6,basis.y.dot(normal)),-.074,.083)

func place(g,dt):
 var m=active
 if not m:return
 if m.clocks and m.clocks.changed():
  m.clocks.clear()
  m.clocks=null
 if not m.clocks:
  m.clocks=preload("res://instruments.gd").new()
  m.clocks.attach(m.kind,m.art,m.gear)
 m.clocks.tick(dt,m.speed,m.gear,m.shift,m.lamp.visible)
 if m.state=="mount" and not m.approach.is_empty():
  g.hero.root.transform=Transform3D(Basis(U,m.face).scaled(Vector3.ONE*(g.hero.profile.height/178.)),m.anchor)
  g.pose(g.hero,dt,1.54)
  return
 var foot=m.art.to_global(Rider.start(m.kind,m.side))
 var surface=g.surface_height(foot.x,foot.z)-foot.y
 m.controls.tick(m,dt)
 Rider.place(g,g.hero,m.art,m.kind,m.t,m.speed,m.steer,m.accel,dt,m.side,m.plant,surface,m.controls)

func show_cockpit(g,eye):
 # Keep the rider’s fingers and forearms on screen from the saddle. Only
 # hide the close collar/neck mesh and head that would intersect the lens.
 g.hero.head.visible=not eye
 g.hero.bodice.visible=not eye

func camera(g,dt):
 var m=active
 if not m:return
 var focus=m.art.position+U*1.04
 var f=Vector3(-sin(g.yaw)*cos(g.pitch),-sin(g.pitch),-cos(g.yaw)*cos(g.pitch))
 show_cockpit(g,g.travel_view and m.state=="ride")
 if g.travel_view and m.state=="ride":
  g.hero.root.visible=true
  # Keep the instrument cluster in frame for the tallest riders, too.
  var eye_y=minf(1.572,1.554+.67*(g.hero.root.global_basis.y.length()-1.))
  var slide=clampf((.92-g.hero.root.global_basis.y.length())/.065,0.,1.)
  g.cam.position=m.art.to_global(Vector3(0,eye_y,-.226+.026*slide))
  g.cam.look_at(g.cam.position+f,U.lerp(m.art.global_basis.y,.39))
  return
 var frame=smoothstep(0.,.34,m.t)*(1.-smoothstep(.76,1.,m.t))
 focus=focus.lerp(g.hero.hips.global_position+U*.225,frame*.55)
 var offset=Vector3(m.side,.33,.39).normalized()
 var desired=(-f).slerp(m.art.global_basis*offset,frame).normalized()
 var length=lerpf(g.dist+.46+minf(1.45,m.speed*.095),3.06,frame)
 length=g.sight.reach(g,focus,desired,length,1|2|4|32,[m.blocker.get_rid()])
 g.view_dist=maxf(.04,minf(length,lerpf(g.view_dist,length,1.-exp(-dt*6.8))))
 g.cam.position=focus+desired*g.view_dist
 g.cam.look_at(focus)
 if g.view_dist<.91:g.hero.root.visible=false



# The unmodified walking routes follow the edge of the road. Steer outward
# around a parked vehicle, or stop for a moment if the route itself is blocked.
func avoid(position,aim):
 var step=aim-position
 step.y=0.
 if step.length_squared()<.0001:return aim
 var ahead=step.normalized()
 var across=ahead.cross(U)
 for m in machines:
  var offset=m.art.position-position
  if absf(offset.y)>.88 or offset.length_squared()>11.:continue
  var along=offset.dot(ahead)
  var width=offset.dot(across)
  var axis=m.art.global_basis.z
  var extent=m.spec.reach*absf(axis.dot(across))+.645
  if along<-.2 or along>2.82 or absf(width)>=extent:continue
  if m.state=="ride" and absf(m.speed)>.52:return position
  var side=1. if width<0. else -1.
  return aim+across*side*minf(1.53,(extent-absf(width)+.18)*1.21)
 return aim
