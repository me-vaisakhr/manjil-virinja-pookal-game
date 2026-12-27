extends RefCounted

# Vehicle space is +Z ahead, +X to the driver's left. Use the actual driver
# seat pivot rather than the physics origin (particularly on the two buses).
const Craft=preload("res://craft.gd")
const HandForm=preload("res://hand_form.gd")
const Air=preload("res://breeze.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const RAKE=Vector3(0,.82,.57)
const BAR_BASE=Vector3(0,.46275,.594632)
const SCALE={"auto":.765,"pinkauto":.765,"taxi":.748,"saloon":.729,"matador":.879,
 "lorry":.91,"goods":.91,"classic":.91,"bus":.949,"privatebus":.901}
var clocks=preload("res://instruments.gd").new()
var g
var key
var art
var m
var wheel
var seat:Vector3
var eye:Vector3
var size0:float
var bars:bool
var auto_controls
var coach:bool
var small:bool
var radius:float
var wheel_rest:Transform3D
var inserts=[]
var cables=[]
var grip_mesh=[]
var grip_points=[Vector3.ZERO,Vector3.ZERO]
var phase=0.
var gaze=0.
var last_speed=0.
var nod=0.
var lean=0.
var press=0.
var original_driver=[]
var wheel_angle=0.
var shuffle=0.
var shared=false
var npc=false
var accel=0.
var stride=0.
var clutch=0.
var last_toe=[Vector3.ZERO,Vector3.ZERO]
var foot_gap=0.
var shift_count=0
var selection=1
var pause=0.
var turn_road=0.
var last_axis=Vector3.ZERO

static func uniform(who):
 var id=who.hash()
 var p=preload("res://identity.gd").preset(0)
 p.shirt=Color(SHIRTS[(id>>8)%SHIRTS.size()])
 p.skin=Color(SKINS[id%SKINS.size()])
 p.hair_color=Color(HAIR[(id>>8)%HAIR.size()])
 p.hair=id%4
 p.age=28+(id%25)
 p.face=(id>>5)%6
 p.beard=1+(id>>8)%3
 p.top=1
 p.height=177
 p.seed=id
 return p

# The jeep has a live entry pose. Reuse that skeleton rather than
# replacing it when the player finishes moving through the door.
func jeep(game):
 g=game
 art=g.jeep_art
 key="jeep"
 bars=false
 coach=false
 small=false
 shared=true
 size0=.844
 seat=g.JEEP_SEAT
 m=g.hero
 radius=.18
 wheel=art.get_node("Steering")
 wheel_rest=Transform3D(Basis.IDENTITY,wheel.position)
 clocks.attach(key,art,g.motor.gear)
 for i in 2:
  m.hands[i].hide()
  grip_mesh.append(_hand(i))

func traffic(dt,speed,road,slow,dark):
 # Route followers have measured velocity but no simulated gearbox.
 # Select with hysteresis, torque interruption and anti-hunt time.
 var v=absf(speed)
 pause=maxf(0.,pause-dt)
 var next=selection
 var heavy=coach or key in ["lorry","goods","classic"]
 var step=2.35 if heavy else 3.16
 if pause<=0.:
  if selection<4 and v>step*selection+.47:next+=1
  elif selection>1 and v<step*(selection-1)-.46:next-=1
 if v<.18:next=1
 if next!=selection:
  selection=next
  pause=.94
  shift_count+=1
 var force=(speed-last_speed)/maxf(.001,dt)
 var stop=slow or force<-.58
 accel=move_toward(accel,0. if stop or v<.04 else clampf(.22+force*.24,.09,1.),dt*4.)
 turn_road=move_toward(turn_road,road,dt*1.28)
 var cut=maxf(0.,pause-.56)
 var bite=0. if v<.48 or cut>.001 else 1.
 tick(dt,{"speed":speed,"steer":turn_road,"roll":0.,"braking":stop,"throttle":accel,"clutch":bite,"gear":selection,"shift":cut,"lamps":dark},false)
 var baked=art.get_node_or_null("DriverHead")
 if baked:m.head.rotation.y+=baked.rotation.y*.83

func update_jeep(dt,inside):
 tick(dt,{"speed":g.car_velocity,"steer":g.car_steer,"roll":0.,"braking":g.motor.brake_request,"throttle":g.motor.throttle,"clutch":g.motor.clutch,"gear":g.motor.gear,"shift":g.motor.shift,"lamps":g.motor.lamps},inside)


# Keep each named driver recognizable across trips. The light-weight road
# occupants are baked in three pivots. Dye a local copy of their vertex
# colours once, keeping the fleet cache and all pose pivots untouched.
const SHIRTS=["9e6741","c5af8d","49736f","e2d6bd","876264","677c98","a98856","8f493f","adc3bb"]
const SKINS=["77432b","9b5432","b57147","8d5135","bb8056","7f4730","a76243"]
const HAIR=["211a18","312722","55514a","1c1919","2b201c","37312e","8c8171"]

static func style_driver(car):
 var art0=car.art
 if art0.has_meta(&"driver_tint"):return
 var id:int=car.driver.hash()
 var skin=Color(SKINS[id%SKINS.size()])
 var hair=Color(HAIR[(id>>8)%HAIR.size()])
 var shirt=Color(SHIRTS[(id>>8)%SHIRTS.size()])
 var jaw=lerpf(.92,1.075,float(id%13)/12.)
 var height=art0.get_node("Driver/fabric").mesh.get_aabb().end.y
 var peak=.001
 for dye in art0.get_node("DriverChest/fabric").mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
  peak=maxf(peak,dye.v)
 var chest_tint=shirt/peak
 for path in ["Driver/fabric","DriverChest/fabric","Driver/skin","DriverChest/skin","DriverHead/skin","DriverHead/matte"]:
  var node=art0.get_node(path)
  var mesh=node.mesh
  var data=mesh.surface_get_arrays(0)
  var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
  var face=path.begins_with("DriverHead")
  var fabric=path.ends_with("fabric")
  var roots=path.ends_with("matte")
  for i in points.size():
   var c=colors[i]
   if face:
    var vertex=points[i]
    vertex.x*=lerpf(jaw,1.,smoothstep(.0,.22,vertex.y))
    points[i]=vertex
   if fabric:
    # The sleeve shares its batch with the lower cloth.
    if path=="Driver/fabric" and points[i].y<height*.44:continue
    c=chest_tint*c.v
   elif roots:
    # Leave the warm, dark irises untouched.
    if c.b<c.r*.61:continue
    c=hair*(c.r/(.282 if car.kind=="lorry" else .145))
   else:
    c*=skin/(Color("a8633b") if car.kind=="lorry" else Color("a25c38"))
   c.a=1.
   colors[i]=c.clamp()
  data[Mesh.ARRAY_COLOR]=colors
  if face:data[Mesh.ARRAY_VERTEX]=points
  node.mesh=_subset(data,data[Mesh.ARRAY_INDEX],mesh.surface_get_material(0))
 art0.set_meta(&"driver_tint",id)

static func occupant(target,show):
 for name0 in ["Driver","DriverChest","DriverHead"]:
  var part=target.get_node_or_null(name0)
  if part:part.visible=show

func setup(game,model,target,who=""):
 if is_instance_valid(art):clear()
 g=game
 art=target
 key=model
 bars=model in ["auto","pinkauto"]
 coach=model in ["bus","privatebus"]
 small=model in ["taxi","saloon"]
 seat=art.get_node("Driver").position
 # Preserve some of the rider's height within the fixed seat, roof and
 # pedal reach. The public buses have very little headroom at the wheel.
 # Use the forward part of the bench for a shorter driver before
 # enforcing the minimum reach required by steering wheel and pedals.
 npc=who!=""
 var identity=uniform(who) if npc else g.hero.profile
 var floor_fit=.85 if identity.child else .946
 var fit=clampf(identity.height/178.,floor_fit,1.008 if coach else 1.02)
 var short=clampf((.946-fit)/.096,0.,1.)
 seat.z+=short*SCALE[key]*(.084 if small else (.038 if bars else .066))
 size0=SCALE[key]*fit
 for label in ["Driver","DriverHead","DriverChest"]:
  var obj=art.get_node(label)
  original_driver.append([obj,obj.visible])
 occupant(art,false)
 clocks.attach(key,art)
 wheel=art.get_node_or_null("Steering")
 if bars:
  auto_controls=preload("res://auto_controls.gd").new()
  _make_bar()
 radius=.163 if small else .216
 wheel_rest=wheel.transform
 if key=="saloon":wheel.position.z-=.029
 # Recreate the current appearance on each handover. This rig lives under
 # the vehicle, outside the walking cast, and is discarded on exit.
 var state=g.rng.state
 m=g.person(Vector3.ZERO,Color("276b71"),g.ivory,1,false,0.,identity)
 g.rng.state=state
 g.cast.pop_back()
 m.root.reparent(art,false)
 m.root.name="AtWheel"
 m.root.transform=Transform3D(Basis(U,PI).scaled(Vector3.ONE*size0),seat+Z*(.024 if coach else (.016 if not small and not bars else 0.)))
 m.lap_mix=1.
 for i in 2:
  m.hands[i].visible=false
  grip_mesh.append(_hand(i))
 tick(0.,{"steer":0.,"speed":0.,"roll":0.,"pitch":0.,"braking":false,"throttle":0.},false)

func clear():
 for obj in original_driver:
  if is_instance_valid(obj[0]):obj[0].visible=obj[1]
 original_driver.clear()
 if is_instance_valid(wheel):
  if bars:wheel.free()
  else:wheel.transform=wheel_rest
 _restore_bars()
 auto_controls=null
 clocks.clear()
 if shared:
  if m and is_instance_valid(m.root):
   m.head.show()
   m.bodice.show()
   for h in m.hands:h.show()
  for h in grip_mesh:
   if is_instance_valid(h):h.free()
 elif m and is_instance_valid(m.root):m.root.free()
 shared=false
 npc=false
 wheel_angle=0.
 shuffle=0.
 stride=0.
 clutch=0.
 m=null
 grip_mesh.clear()
 wheel=null
 art=null
 g=null
 phase=0.
 gaze=0.
 last_speed=0.
 nod=0.
 lean=0.
 press=0.

# Both vintage auto bodies originally include bars in the shared body batch.
# Detach just the tube, collars, brake levers and rubber grips on this
# instance. The fork and mudguard already have their own steering pivots.
static func _bar_vertex(p:Vector3,rubber:bool)->bool:
 var x=absf(p.x)
 if rubber:
  return ((x>=.123 and x<=.124) or (x>=.271 and x<=.273)) and p.y>=.479 and p.y<=.520 and p.z>=.572 and p.z<=.617
 return (x>=.115 and x<=.249 and p.y>=.473 and p.y<=.526 and p.z>=.566 and p.z<=.669) or (x<=.279 and p.y>=.486 and p.y<=.513 and p.z>=.580 and p.z<=.609)

static func _subset(arr,indices,material):
 var mesh=ArrayMesh.new()
 arr[Mesh.ARRAY_INDEX]=indices
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 mesh.surface_set_material(0,material)
 return mesh

# A swept bar gives the hand and lever clearance past the fixed fare meter.
static func _sweep(x:float)->float:
 return maxf(0.,absf(x)-.041)*.352

func _restore_bars():
 for pair in inserts:
  if is_instance_valid(pair[0]) and pair[0].mesh==pair[2]:pair[0].mesh=pair[1]
 inserts.clear()
 cables.clear()

func _make_bar():
 wheel=Node3D.new()
 wheel.name="Handlebar"
 art.add_child(wheel)
 wheel.position=BAR_BASE
 for label in ["alloy","matte"]:
  var source=art.get_node("Body/"+label)
  var mesh:Mesh=source.mesh
  var arr=mesh.surface_get_arrays(0)
  var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
  var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
  var selected=PackedByteArray()
  selected.resize(verts.size())
  for j in verts.size():selected[j]=int(_bar_vertex(verts[j],label=="matte"))
  var cable=PackedByteArray()
  if label=="matte":
   cable.resize(verts.size())
   for j in verts.size():
    var pt=verts[j]
    if absf(pt.x)>=.079 and absf(pt.x)<=.147 and pt.y>=.458 and pt.y<=.506 and pt.z>=.602 and pt.z<=.694:
     cable[j]=2 if absf(pt.x)>.125 else 1
  var fixed=PackedInt32Array()
  var moving=PackedInt32Array()
  for j in range(0,ids.size(),3):
   if label=="matte" and cable[ids[j]] and cable[ids[j+1]] and cable[ids[j+2]]:
    if cable[ids[j]]+cable[ids[j+1]]+cable[ids[j+2]]>3:continue
   var take=selected[ids[j]] and selected[ids[j+1]] and selected[ids[j+2]]
   var group=moving if take else fixed
   for k in 3:group.append(ids[j+k])
  if moving.size()!=(72 if label=="matte" else 204)*3:continue
  if not source.has_meta(&"factory_mesh"):source.set_meta(&"factory_mesh",mesh)
  var material=mesh.surface_get_material(0)
  source.mesh=_subset(arr,fixed,material)
  inserts.append([source,mesh,source.mesh])
 # Replace the detached fixed grips with independent rotating sleeves.
 auto_controls.attach(wheel)
 var b=Craft.new()
 b.anatomical=true
 for s in [-1.,1.]:
  var bend=X*.041*s
  b.rod(Vector3.ZERO,bend,.014,Color("a1a6a5"))
  b.rod(bend,Vector3(.277*s,0.,-_sweep(.277)),.014,Color("a1a6a5"))
 b.flush(wheel)
 for i in 2:
  b.rod(Vector3.ZERO,Z,.0055,Color("202126"))
  cables.append(b.flush(wheel))

func _link_cables():
 for i in 2:
  var side=1.-2.*i
  var base=Vector3(.118*side,0.,-_sweep(.118))
  var tip=wheel.transform.affine_inverse()*Vector3(.0843*side,.4266,.6893)
  var cable=tip-base
  cables[i].transform=Transform3D(Basis(Quaternion(Z,cable.normalized())).scaled_local(Vector3(1.,1.,cable.length())),base)

# Hands are independent from the forearm to allow pronation. Fingers
# follow the rim or the twist grip, never the elbow's local roll.
func _hand(i):
 var b=Craft.new()
 b.anatomical=true
 var s=1.-2.*i
 var skin=m.profile.skin
 var r=.020 if bars else .011
 var knuckles=[]
 # The outer fingers sit a few millimetres lower on a curved wheel.
 # On an auto the same frame turns with the cylindrical rubber sleeve.
 for h in 4:
  var x=(h-1.5)*.019*s
  var sag=0. if bars else sqrt(radius*radius-x*x)-radius
  var socket=Vector3(x,r+.013+sag,.003-.002*absf(h-1.))
  knuckles.append(socket)
  if bars and i==0:continue
  var width=[.0102,.0106,.0098,.0086][h]
  var curl=[3.32,3.48,3.28,2.84][h]-(.58 if bars else 0.)
  var points=[socket]
  for j in 5:
   var angle=curl*(j+1.)/5.
   var outward=U*cos(angle)+Z*sin(angle)
   points.append(Vector3(x,sag,0.)+outward*(r+width*(1.17-j*.072)))
  HandForm.digit(b,points,skin,width,U*cos(curl)+Z*sin(curl))
 var wrist=Vector3(0.,r+.020,-.054)
 HandForm.palm(b,wrist,knuckles,skin,U,.018)
 # Oppose the index with the thumb pad behind the rim. Leave room
 # underneath for the returning finger tips and the shifter collar.
 var drop=0. if bars else radius-sqrt(radius*radius-.043*.043)
 var thumb=[Vector3(-.016*s,r+.014,-.043),Vector3(-.032*s,r+.006,-r-.023),
  Vector3(-.041*s,-.003-drop,-r-.014),Vector3(-.042*s,-r-.006-drop,-r-.006),
  Vector3(-.046*s,-r-.014-drop,-.004)]
 HandForm.digit(b,thumb,skin,.014,-U,true)
 var palm=b.flush(m.fore[i])
 if bars and i==0:auto_controls.hand(palm,skin)
 return palm

func _reach(i):
 var s=1.-2.*i
 var point
 var frame
 if bars:
  var sleeve=auto_controls.sleeves[i]
  point=sleeve.get_parent().position
  frame=sleeve.get_parent().basis*sleeve.basis
 else:
  # Alternating push-pull. At most one palm slides along the rim at
  # once, while the other moves with the spokes through the full arc.
  # Both settle back to ten and two as the wheels straighten.
  var theta=.175+shuffle-s*wheel_angle
  var radial=(X*s*cos(theta)+RAKE.normalized()*sin(theta))
  var normal=X.cross(RAKE).normalized()
  point=radial*radius
  frame=Basis(radial.cross(normal),radial,normal)
 var hand=wheel.global_transform*Transform3D(frame,point)
 if i==0 and not bars and clocks.grip>0.:hand=clocks.hand_target(hand)
 grip_points[i]=art.to_local(hand.origin)
 var wrist=hand*Vector3(0.,.040 if bars else .031,-.054)
 var arm=m.arms[i]
 # Allow a short driver to bring the shoulder forward while reaching the
 # high side of the wheel. Start each solve at the tailored shoulder so
 # the correction releases again when the rim returns to centre.
 arm.position=Vector3(-s*m.profile.width,1.286,0.)
 var to=wrist-arm.global_position
 arm.global_position+=to.normalized()*clampf(to.length()-.506*size0,0.,.113*size0)
 var base:Vector3=arm.global_position
 var pole=art.global_basis*Vector3((.812 if bars else .313)*s,-1.,-.01)
 var upper=.284*size0
 var lower=.23*size0
 var elbow=g.limb_joint(base,wrist,pole,upper,lower)
 g.aim_down(arm,elbow-base,size0)
 # Accommodate a few mm of shoulder and cuff travel at full lock.
 var rest=wrist-elbow
 m.fore[i].global_basis=Basis(Quaternion(Vector3.DOWN,rest.normalized())).scaled_local(Vector3(size0,rest.length()/.23,size0))
 grip_mesh[i].global_transform=hand

func _feet(dt,dyn):
 var decel=(1. if dyn.braking else 0.)
 var gas=dyn.throttle if "throttle" in dyn else 0.
 clutch=dyn.clutch if "clutch" in dyn else 1.
 stride=move_toward(stride,decel,dt*5.75)
 var brake=smoothstep(.02,.88,stride) if bars else smoothstep(.56,.96,stride)
 clocks.articulate(dt,clutch,brake,gas*(1.-smoothstep(0.,.29,stride)))
 if bars:
  # The suspended arm swings down and forward. Raise its fixture just
  # enough for the rear of the sandal to clear the floor at full travel.
  clocks.pedals[1].position.y=clocks.foot_floor+.336+maxf(0.,.182*size0-.106)
  clocks.pedals[1].rotation.x=-.205*clocks.effort.y
  auto_controls.update(clocks)
 var floor_y=clocks.foot_floor
 for i in 2:
  var foot=m.feet[i]
  var pedal=1 if i==1 else 0
  var target
  if bars and i==0:
   g.plant(m,i,art.to_global(seat*Vector3(1,0,1)+Vector3(.11,floor_y+.061*size0,.255)),art.global_basis.z)
   continue
  if i==1 and not bars:
   target=clocks.pads[2].global_transform.interpolate_with(clocks.pads[1].global_transform,smoothstep(.04,.82,stride))
   target.origin+=art.global_basis*Vector3(0,.034,-.031)*sin(PI*stride)
  else:target=clocks.pads[pedal].global_transform
  # Local -Z is the shoe toe. The metatarsal contact is tangent to
  # the rubber face. The heel has enough room to pivot on release.
  var sole=Vector3(0.,-.057,-.122)
  var forward=target.basis.y.normalized()
  var xdir=-target.basis.x.normalized()
  var basis=Basis(xdir,-target.basis.z.normalized(),-forward).scaled(Vector3.ONE*size0)
  var ankle=target.origin-basis*sole
  g.plant(m,i,ankle,forward)
  foot.global_basis=basis
  var toe=foot.to_global(sole)
  last_toe[i]=art.to_local(toe)
  foot_gap=maxf(foot_gap,toe.distance_to(target.origin))

func tick(dt,dyn,inside):
 # Paint changes replace only the batches whose colours actually changed.
 # Rebind a moving part when one of those batches has been refreshed.
 if clocks.changed():
  clocks.clear()
  clocks.attach(key,art,dyn.gear if "gear" in dyn else 1)
 for pair in inserts:
  if pair[0].mesh!=pair[2]:
   wheel.free()
   _restore_bars()
   _make_bar()
   break
 var turn:float=dyn.steer
 phase+=dt
 var motion=g.inertia.sample(art) if "inertia" in g else {"lean":Vector2.ZERO,"neck":Vector2.ZERO}
 var response=1.-exp(-dt*8.)
 var speed:float=dyn.speed
 if "gear" in dyn:
  clocks.tick(dt,speed,dyn.gear,dyn.shift,dyn.lamps)
 else:clocks.tick(dt,speed,1,0.,false)
 var rate=clampf((speed-last_speed)/maxf(.001,dt),-9.,6.)
 last_speed=speed
 var look=turn*(.38+.34*smoothstep(0.,5.,absf(speed)))
 if speed<-.45:look=-.53+turn*.32
 gaze=lerpf(gaze,look,response)
 nod=lerpf(nod,clampf(.44*motion.lean.x-.007*rate,-.044,.093),response)
 lean=lerpf(lean,clampf(.57*motion.lean.y+.23*dyn.roll,-.084,.084),response)
 press=move_toward(press,1. if dyn.braking else 0.,dt*7.)
 var pitch=(-.038 if bars else -.015)+nod+.006*sin(phase*2.9)
 if not shared:m.body.rotation=Vector3(-pitch,.23*gaze,-lean)
 m.head.rotation=Vector3(pitch-.40*motion.neck.x,.77*gaze,.55*lean)
 # The rig under AtWheel is not part of the walking cast. Sample air
 # here, using the chassis direction and its actual signed road speed.
 # Autos have open sides, while truck and car cabs shelter the driver.
 var clock=g.game_time if "game_time" in g else phase
 var rain=g.weather_amount if "weather_amount" in g else 0.
 if not shared:
  Air.update(m,clock,rain,.34 if bars else .045,dt,art.global_basis.z.normalized()*speed)
  g.small_motion(m,dt,true)
 if motion.get("hurt",{}):g.inertia.driver_pose(art,m,shared)
 elif not shared:
  # The recovered owner and the player borrowing this car have
  # independent histories. Keep the hands and pedals under IK below.
  var sore=art.get_meta(&"crew_strain",0.) if npc else 0.
  if not npc and g.get("incidents") and g.mode=="drive":
   sore=g.incidents.recovery.player(g).strength
  m.body.rotation.x-=.085*sore
  m.head.rotation.x-=.094*sore
 m.body.position=U*.101-m.body.basis*(U*.79)
 m.bodice.visible=not inside
 m.head.visible=not inside
 # Keep the seated camera anchor with the rig. Both cockpit and chase
 # fallback read this same point, offset to keep both hands in view.
 eye=art.to_local(m.head.get_node("Portrait").to_global(Vector3(0,.151,-.107)))
 eye-=Vector3(0.,.058,.132) if key=="jeep" else Vector3(0.,.052,.113)
 if bars:
  wheel.basis=Basis(Vector3(0.,.96,-.22).normalized(),clampf(turn*.424,-.205,.205))
  _link_cables()
 else:
  # Positive road steer turns left. Driver faces +Z so +X is left and
  # the upper spoke travels toward +X for a left turn.
  var ratio=7.54 if coach else (6.84 if not small else 6.04)
  wheel_angle=-turn*ratio
  wheel.basis=Basis(X.cross(RAKE).normalized(),wheel_angle)
  var arc=.89 if radius>.2 else .95
  var period=4.*arc
  var angle=fposmod(wheel_angle+arc,period)
  shuffle=arc-absf(angle-2.*arc)
 _feet(dt,dyn)
 for i in 2:_reach(i)
 g.finish_clothes(m)
