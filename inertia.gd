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
 # Occupant bones are absent in distant silhouettes. Forget their
 # old acceleration before the first close frame on the return trip.
 for c in g.traffic:
  if c.body.visible and c.body.position.distance_squared_to(g.actor.position)<69.*69.:
   update_vehicle(c.art,dt)
  elif states.has(c.art):
   _clear(states[c.art])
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
  occupants.append({"chest":node,"stem":stem,"head":head,"top":top,"gain":gain})
 return {"occupants":occupants,"warm":0,"point":Vector3.ZERO,"up":Vector3.UP,"nose":Vector3.BACK,
 "velocity":Vector3.ZERO,"a":Vector3.ZERO,"lean":Vector2.ZERO,"neck":Vector2.ZERO,
 "rate":Vector2.ZERO,"nod":Vector2.ZERO,"torso":I,"head":I}

func _clear(s):
 s.warm=0
 s.velocity=Vector3.ZERO
 s.lean=Vector2.ZERO
 s.neck=Vector2.ZERO
 s.rate=Vector2.ZERO
 s.nod=Vector2.ZERO
 s.a=Vector3.ZERO

static func _tilt(v:Vector2):
 return Basis(Vector3.BACK,v.y)*Basis(Vector3.RIGHT,v.x)

func update_vehicle(art,dt:float):
 if not art:return
 if not states.has(art):states[art]=_attach(art)
 var s=states[art]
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
 for o in s.occupants:
  var tilt=_tilt(s.lean*o.gain)
  o.chest.basis=tilt
  o.head.position=o.chest.position+tilt*o.stem
  # Existing look and conversation keys still control the head node.
  # Apply swing to the art below it to avoid accumulating lean every tick.
  var nod=o.head.basis.inverse()*tilt*_tilt(s.neck*o.gain)*o.head.basis
  for item in o.top:item[0].transform=Transform3D(nod,Vector3.ZERO)*item[1]

func sample(art):
 if states.has(art):return states[art]
 return {"torso":I,"head":I,"a":Vector3.ZERO,"lean":Vector2.ZERO,"neck":Vector2.ZERO}

# Live people have an articulated rig. Rotate about the seat anchor, keeping
# the leg chains planted. Re-apply any hand constraint after this step.
func apply_live(art,m,gain=1.):
 if not states.has(art) or gain<=0.:return
 var s=states[art]
 if s.lean.length_squared()+s.neck.length_squared()<.000000001:return
 var axes=art.global_basis.orthonormalized()
 var seat=m.root.global_basis.orthonormalized().transposed()*axes
 var center=m.body.transform*m.hips.position
 for leg in m.legs:
  if not live_legs.has(leg):live_legs[leg]=leg.position
 var left=m.legs[0].global_transform
 var right=m.legs[1].global_transform
 m.body.basis=seat*_tilt(s.lean*gain)*seat.transposed()*m.body.basis
 m.body.position=center-m.body.basis*m.hips.position
 m.legs[0].global_transform=left
 m.legs[1].global_transform=right
 var neck=m.head.global_basis.orthonormalized().transposed()*axes
 var extra=Transform3D(neck*_tilt(s.neck*gain)*neck.transposed(),Vector3.ZERO)
 for obj in m.head.get_children():
  if not live_heads.has(obj):live_heads[obj]=obj.transform
  obj.transform=extra*live_heads[obj]
