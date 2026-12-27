extends RefCounted

# One acceleration history per chassis, shared by all its occupants. We
# differentiate in world space first so a bend at steady speed produces
# lateral acceleration. The seat axes are only used for the final projection.
var states={}
var live_heads={}
var live_legs={}
const I=Basis.IDENTITY

func begin_frame():
 # Clear just the additive motion if someone has since left their seat.
 for mesh in live_heads:
  if is_instance_valid(mesh):mesh.transform=live_heads[mesh]
 live_heads.clear()
 # A planted global leg chain changes its local origin during roll. Restore
 # the original joint offsets before the next pose, including dismounts.
 for limb in live_legs:
  if is_instance_valid(limb):limb.position=live_legs[limb]
 live_legs.clear()

func update(g,dt):
 begin_frame()
 update_vehicle(g.bus_art,dt)
 update_vehicle(g.jeep_art,dt)
 update_vehicle(g.canoe,dt)
 if "incidents" in g and g.incidents and states.has(g.incidents.station.art):
  update_vehicle(g.incidents.station.art,dt)
 if "traffic_brain" in g and g.traffic_brain and "commuters" in g.traffic_brain:
  for c in g.traffic_brain.commuters:_traffic(g,c,dt)
 for c in g.traffic:_traffic(g,c,dt)

func _traffic(g,c,dt):
 # Occupant bones are absent in distant silhouettes. Forget their
 # old acceleration before the first close frame on the return trip.
 if c.body.visible and c.body.position.distance_squared_to(g.actor.position)<69.*69.:
  update_vehicle(c.art,dt)
 elif states.has(c.art):
  var s=states[c.art]
  if s.hurt:
   # Keep the recovery clock running when the camera moves away.
   update_vehicle(c.art,dt)
   return
  for o in s.occupants:
   o.chest.basis=I
   o.head.position=o.chest.position+o.stem
   for item in o.top:item[0].transform=item[1]
  states.erase(c.art)

func _attach(art):
 var occupants=[]
 for node in art.get_children():
  var label=String(node.name)
  if not label.ends_with("Chest"):continue
  label=label.trim_suffix("Chest")
  var head=art.get_node_or_null(label+"Head")
  if not head:continue
  var stem=head.position-node.position
  var top=[]
  for obj in head.get_children():top.append([obj,obj.transform])
  # Drivers brace against the rim. The remaining riders have different
  # suspension and support at the shoulder. Forearms stay in the cockpit.
  var gain=.49 if label=="Driver" else (.76+.053*(occupants.size()%3))
  occupants.append({"chest":node,"stem":stem,"head":head,"top":top,"gain":gain,
   "driver":label=="Driver","phase":float(label.hash()%37)/37.})
 # Service coaches decelerate at 3.6 m/s² under full braking, while
 # ordinary approaches to a local stop request 3.4 m/s² or less.
 var coach=art.get_meta(&"fleet_key","") in ["bus","privatebus"]
 return {"threshold":3.48 if coach else 4.1,"occupants":occupants,"warm":0,"point":Vector3.ZERO,"up":Vector3.UP,"nose":Vector3.BACK,
 "velocity":Vector3.ZERO,"a":Vector3.ZERO,"lean":Vector2.ZERO,"neck":Vector2.ZERO,
 "rate":Vector2.ZERO,"nod":Vector2.ZERO,"torso":I,"head":I,"hurt":{},"seated":{},"frame":0,"brake":0.,"hold":0.}

func _clear(s):
 s.warm=0
 s.brake=0.
 s.hold=0.
 s.velocity=Vector3.ZERO
 s.lean=Vector2.ZERO
 s.neck=Vector2.ZERO
 s.rate=Vector2.ZERO
 s.nod=Vector2.ZERO
 s.a=Vector3.ZERO

static func _tilt(v:Vector2):
 return Basis(Vector3.BACK,v.y)*Basis(Vector3.RIGHT,v.x)

# Gameplay thresholds use the normal velocity change on THIS chassis after
# mass sharing. A scrape, braking or a route wrap must not injure a crew.
static func recovery_time(speed:float)->float:
 return 0. if speed<6. else minf(10.,3.+.75*(speed-6.))

func condition(art):
 var s=states.get(art)
 if not s or not s.hurt:return {"injury":"","remaining":0.,"count":0}
 var h=s.hurt
 return {"injury":"Dazed" if h.speed>=10. else "Bruised","remaining":h.duration-h.age,"count":h.count}

# Frame-to-frame acceleration is filtered for bends and road noise. A short
# impact needs its own impulse, shared with the seated and live driver rigs.
func jolt(art,normal:Vector3,speed:float):
 if not states.has(art):states[art]=_attach(art)
 var s=states[art]
 var axis=Vector2(-normal.z,normal.x)
 var kick=axis*smoothstep(3.,16.,speed)
 s.rate=(s.rate+kick*5.6).limit_length(6.)
 s.nod=(s.nod+kick*2.1).limit_length(3.)
 if recovery_time(speed)==0.:return
 var riders={}
 for id in s.seated:
  if s.frame-s.seated[id]<=1 and is_instance_id_valid(id):riders[id]=true
 var count=riders.size()
 for o in s.occupants:
  if o.chest.visible and o.head.visible:count+=1
 # The detailed rig replaces the baked driver. It is present even on the
 # first tick after switching vehicles, before an inertia sample exists.
 var wheel=art.get_node_or_null("AtWheel")
 if wheel and wheel.visible:count+=1
 if count==0:return
 var severity=maxf(speed,s.hurt.get("speed",0.))
 s.hurt={"age":0.,"axis":axis,"speed":severity,"power":lerpf(.43,1.,smoothstep(6.,13.,speed)),
  "duration":recovery_time(severity),"riders":riders,"count":count}

# A short restrained lunge, neck lag and rebound, followed by a protective
# hunch. Breathing and the first attempts to sit upright vary by seat.
# Sample elapsed time directly, including on slow or skipped crowd frames.
static func _reaction(h,driver:bool,phase:float,cycle=false):
 var t=h.age
 var delay=phase*.035 if not driver else 0.
 var u=maxf(t-delay,0.)
 var axis=h.axis
 if cycle:axis=-axis
 var thrust=smoothstep(0.,.119,u)-smoothstep(.119,.305,u)
 var recoil=smoothstep(.145,.31,u)-smoothstep(.31,.56,u)
 var whip=smoothstep(.041,.177,u)-smoothstep(.177,.374,u)
 var slump=smoothstep(.34,.85+phase*.19,u)*(1.-smoothstep(h.duration*(.38+.15*phase),h.duration,t))
 var breath=sin(t*4.7+phase*TAU)
 var power=h.power*(.84 if driver else 1.)
 var side=1. if phase<.5 else -1.
 var bend=axis*(.25*thrust-.105*recoil)
 var neck=axis*(.39*whip-.14*recoil)
 bend+=Vector2(.246+.021*breath,.077*side+.037*axis.y)*slump
 neck+=Vector2(.42+.054*breath,.115*side)*slump
 var blink=maxf(smoothstep(0.,.049,t)-smoothstep(.19,.42,t),slump*(.78+.2*breath))
 return {"torso":bend*power,"neck":neck*power,"blink":blink,"strain":slump*power}

func update_vehicle(art,dt:float):
 if not art:return
 if not states.has(art):states[art]=_attach(art)
 var s=states[art]
 s.frame+=1
 if s.frame%120==0 and s.seated:
  for id in s.seated.keys():
   if s.frame-s.seated[id]>1:s.seated.erase(id)
 if s.hurt:
  s.hurt.age+=maxf(dt,0.)
  if s.hurt.age>=s.hurt.duration:s.hurt={}
 var axes=art.global_basis.orthonormalized()
 # Sampling at abdomen height also sees suspension pitch and roll.
 var point=art.global_position+axes.y*.52
 var d=point-s.point
 if dt<=.00001 or dt>.21 or d.length()>maxf(.68,dt*24.) or s.nose.dot(axes.z)<.71 or s.up.dot(axes.y)<.81:
  _clear(s)
 if s.warm==0:s.warm=1
 elif s.warm==1:
  s.velocity=d/dt
  s.warm=2
 else:
  var v=d/dt
  # Ignore a wrap to a new traffic route, retaining ordinary sudden stops.
  if (v-s.velocity).length()>19.5:
   _clear(s)
   s.warm=1
  else:
   var delta_v=(v-s.velocity)*(1.-exp(-dt/.059))
   s.velocity+=delta_v
   var acc=axes.transposed()*(delta_v/dt)
   s.a=s.a.lerp(acc.limit_length(16.),1.-exp(-dt/.036))
   # Hard forward braking takes both hands off the passenger’s lap.
   # Filtering and a short hold prevent a repeated flail at low speed.
   if s.a.z< -s.threshold and axes.z.dot(s.velocity)>(.6 if s.hold>0. else 1.55):s.hold=.24
   else:s.hold=maxf(0.,s.hold-dt)
   s.brake=move_toward(s.brake,1. if s.hold>0. else 0.,dt*(3.9 if s.hold>0. else 2.35))
   # Positive pitch moves the upper body toward the nose. The backrest
   # limits rearward motion. A bump loads the spine then releases it.
   var target=Vector2(clampf(-s.a.z*.031+.008*s.a.y,-.053,.149),clampf(s.a.x*.031,-.122,.122))
   # Stable substeps through 30, 60 or 120 Hz and short frame hitches.
   var steps=ceili(dt*144.)
   var h=dt/steps
   for j in steps:
    s.rate+=((target-s.lean)*196.-s.rate*20.4)*h
    s.lean+=s.rate*h
    s.nod+=((s.lean*.495-s.neck)*108.-s.nod*13.1)*h
    s.neck+=s.nod*h
 s.point=point
 s.up=axes.y
 s.nose=axes.z
 s.torso=_tilt(s.lean)
 s.head=_tilt(s.neck)
 var sore=art.get_meta(&"crew_strain",0.)
 for o in s.occupants:
  var bend=s.lean*o.gain
  var neck=s.neck*o.gain
  if s.hurt:
   var flinch=_reaction(s.hurt,o.driver,o.phase)
   bend=(bend+flinch.torso).clamp(Vector2(-.108,-.235),Vector2(.34,.235))
   neck=(neck+flinch.neck).limit_length(.53)
  elif sore>0.:
   bend+=Vector2(.085,.032)*sore
   neck+=Vector2(.094,-.021)*sore
  var tilt=_tilt(bend)
  o.chest.basis=tilt
  o.head.position=o.chest.position+tilt*o.stem
  # Existing look and conversation keys still control the head node.
  # Apply swing to the art below it to avoid accumulating lean every tick.
  var nod=o.head.basis.inverse()*tilt*_tilt(neck)*o.head.basis
  for item in o.top:item[0].transform=Transform3D(nod,Vector3.ZERO)*item[1]

func sample(art):
 if states.has(art):return states[art]
 return {"torso":I,"head":I,"a":Vector3.ZERO,"lean":Vector2.ZERO,"neck":Vector2.ZERO}

# The detailed driver's local forward direction is -Z. Pose the spine
# before arm and leg IK so both grips, pedals and the hip anchor hold.
func driver_pose(art,m,shared=false):
 var s=states.get(art)
 if not s or not s.hurt:return
 var flinch=_reaction(s.hurt,true,.24)
 if not shared:
  m.body.rotation.x-=maxf(-.09,flinch.torso.x)
  m.body.rotation.z-=flinch.torso.y
  m.head.rotation.x-=flinch.neck.x
  m.head.rotation.z-=flinch.neck.y
 if m.has("face_anim"):
  var strain=flinch.strain
  preload("res://portrait.gd").animate(m,flinch.blink,Vector2(0.,-strain),0.,.21*strain,-.7*strain)

# Two-wheel commuters are articulated on the chassis itself. The bicycle
# faces local -Z while the motorcycle and scooter face +Z.
func rider_pose(art,m,cycle=false):
 var s=states.get(art)
 if not s:return
 var id=m.root.get_instance_id()
 s.seated[id]=s.frame
 if not s.hurt or not s.hurt.riders.has(id):return
 var flinch=_reaction(s.hurt,true,.37,cycle)
 m.body.rotation.x-=.73*flinch.torso.x
 m.body.rotation.z-=.67*flinch.torso.y
 m.head.rotation.x-=flinch.neck.x
 m.head.rotation.z-=flinch.neck.y

# Live people have an articulated rig. Rotate about the seat anchor, keeping
# the leg chains planted. Re-apply any hand constraint after this step.
func apply_live(art,m,gain=1.):
 if not art or gain<=0.:return
 if not states.has(art):states[art]=_attach(art)
 var s=states[art]
 var id=m.root.get_instance_id()
 s.seated[id]=s.frame
 var bend=s.lean*gain
 var swing=s.neck*gain
 if s.hurt and s.hurt.riders.has(id):
  var flinch=_reaction(s.hurt,gain<.6,float(id%17)/17.)
  bend=(bend+flinch.torso).clamp(Vector2(-.108,-.235),Vector2(.34,.235))
  swing=(swing+flinch.neck).limit_length(.53)
 if gain>=.65 and art.get_meta(&"fleet_key","") in ["bus","privatebus","jeep","taxi","auto","pinkauto","saloon","matador","lorry","goods","classic"]:
  bend=preload("res://cabin_brace.gd").request(m,art,s,bend)
 if bend.length_squared()+swing.length_squared()<.000000001:return
 var axes=art.global_basis.orthonormalized()
 var seat=m.root.global_basis.orthonormalized().transposed()*axes
 var center=m.body.transform*m.hips.position
 for leg in m.legs:
  if not live_legs.has(leg):live_legs[leg]=leg.position
 var left=m.legs[0].global_transform
 var right=m.legs[1].global_transform
 m.body.basis=seat*_tilt(bend)*seat.transposed()*m.body.basis
 m.body.position=center-m.body.basis*m.hips.position
 m.legs[0].global_transform=left
 m.legs[1].global_transform=right
 var neck=m.head.global_basis.orthonormalized().transposed()*axes
 var extra=Transform3D(neck*_tilt(swing)*neck.transposed(),Vector3.ZERO)
 for obj in m.head.get_children():
  if not live_heads.has(obj):live_heads[obj]=obj.transform
  obj.transform=extra*live_heads[obj]
