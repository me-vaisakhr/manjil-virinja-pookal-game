extends RefCounted
# Build each style just once and clone the unposed skeleton. The template
# never joins the simulation, and all copies have private garment pose data.
const Rig=preload("res://village_rig.gd")
const Identity=preload("res://identity.gd")
const Craft=preload("res://craft.gd")
const School=preload("res://school_cast.gd")
const Nuance=preload("res://nuance.gd")
const Rooms=preload("res://house_rooms.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const BROOM_LENGTH=.875
const BROOM_GRIP=Vector3(.014,-.052,-.003)
var templates={}
var tools={}

func _template(g,a):
 var p
 if a.child:
  p=School._profile(a.variant)
 else:
  p=Identity.preset(a.preset)
  var older=a.elder or a.get("senior",false)
  p.age=69 if older else 35+a.preset%11
  p.footwear=2
  p.towel=false
  p.expression=1
  if not older and a.preset in [4,16]:
   p.hair=0
   p.hair_color=Color(Identity.HAIR[1])
  p=Identity.derive(p)
 var state=g.rng.state
 var batch=g.b
 g.b=Craft.new()
 g.rng.seed=p.seed
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,0,p.female,0.,p)
 g.cast.pop_back()
 g.b=batch
 g.rng.state=state
 if a.child:g.school.people._sanji(m,a.variant)
 m.root.name="Family clothing"
 m.root.hide()
 return m

func build(g,a):
 var key=a.variant+100 if a.child else (a.preset+30 if a.elder or a.get("senior",false) else a.preset)
 if not templates.has(key):templates[key]=_template(g,a)
 var m=Rig.clone(g,templates[key])
 if a.pupil>=0:
  var school=School._profile(a.pupil)
  m.profile.height=school.height
  m.profile.age=school.age
  m.profile.seed=school.seed
 else:
  m.profile.seed+=a.seed
  if a.child:
   m.profile.age=12+a.seed%4
   m.profile.height=146+a.seed%12
  else:
   m.profile.height+=a.seed%11-5
 m.root.scale=Vector3.ONE*m.profile.height/178.
 m.root.name="Family · "+a.who
 m.root.show()
 m.pedestrian=true
 m.grounded=[null,null]
 m.phase=m.profile.seed%321*.013
 a.m=m
 a.last=-1.

func _mesh(g,kind):
 var b=Craft.new()
 match kind:
  "Cooking":
   b.rod(Vector3.ZERO,-U*.296,.013,Rooms.TEAK)
   b.egg(-U*.305,Vector3(.048,.028,.048),Rooms.DARK)
  "Sweeping":
   # The origin sits in the palm, between two coir ties. The cut ends
   # of the ribs lie along one line so the whole fan can brush the floor.
   for j in 17:
    var root=U*(.101+.006*(j%4))+Z*(j%3-1)*.011
    var tip=X*(j-8)*.017-U*BROOM_LENGTH
    b.rod(root,tip,.009,Rooms.COIR.darkened((j%4)*.095),.004,5)
   for y in [.074,-.076]:
    b.rod(U*(y-.012),U*(y+.012),.021 if y>0. else .037,Rooms.TEAK,-1.,8)
  "Winnowing","Sorting vegetables":
   b.rod(Vector3.ZERO,U*.079,.231,Rooms.COIR,.27,12)
   b.rod(U*.078,U*.087,.228,Rooms.MILK if kind=="Winnowing" else Rooms.TEAK,.228,12)
   if kind=="Sorting vegetables":
    for j in 7:
     b.egg(Vector3(sin(j)*.139,.124,cos(j)*.139),Vector3(.046,.051,.063),[Color("648442"),Color("bf4424"),Color("632a4a")][j%3],8,4)
  "Playing":
   b.egg(Vector3.ZERO,Vector3.ONE*.06,Color("bc472d"),9,6)
   b.ring(Vector3.ZERO,X,U,.058,.005,Rooms.MILK,10)
 var mesh=b.flush(g)
 tools[kind]=mesh.mesh
 mesh.free()

func show_tool(g,a,kind):
 if not a.tool and kind=="":return
 if not a.tool:
  a.tool=MeshInstance3D.new()
  a.m.root.add_child(a.tool)
 a.tool.visible=kind!=""
 if kind=="" or a.tool_kind==kind:return
 if not tools.has(kind):_mesh(g,kind)
 a.tool.mesh=tools[kind]
 a.tool_kind=kind

func _sweep(g,a,t,dt):
 var m=a.m
 # Settle the broom while talking. Sweep out along the ground, then lift
 # slightly to draw the ribs back, without following the visitor's feet.
 var pause=move_toward(m.get("sweep_pause",0.),float(a.get("greet",0.)>.46),dt*2.25)
 m.sweep_pause=pause
 var age=preload("res://family_recovery.gd").interval(a,t)
 var rest=smoothstep(.19,.85,age)-smoothstep(2.53,3.22,age)
 var effort=(1.-smoothstep(0.,1.,pause))*(1.-rest)
 var phase=fposmod(t*(.54+.018*(a.seed%5))+.13*(a.seed%13),1.)
 var stroke=2.*(smoothstep(0.,.62,phase)-smoothstep(.62,1.,phase))-1.
 var sway=lerpf(-.19,stroke,effort)
 var lift=.053*pow(sin(PI*maxf(0.,phase-.62)/.38),2.)*effort
 var bend=-.21-(.205+.047*(1.-sway*sway))*effort
 var delta=Basis.from_euler(Vector3(bend,-.176*sway,.053-.054*sway))
 var pivot=m.hips.position
 var shift=Transform3D(delta,pivot-delta*pivot)
 m.body.transform=m.body.transform*shift
 var counter=shift.inverse()
 for leg in m.legs:leg.transform=counter*leg.transform
 m.head.rotation=Vector3(-.139*effort,-.247*sway*effort,0.)
 # Define the contact line in metres, independent of the adult's height.
 # The wrist is solved for the length of the broom, then the actual hand
 # determines its orientation. Horizontal X keeps both outer ribs level.
 var r=m.root.global_basis.orthonormalized()
 var toe=Vector3(-.205+.342*sway,-.008+lift,-.558+.067*sway*sway)
 var hold=Vector3(-.176+.143*sway,0.,-.306)
 var horizontal=Vector2(hold.x-toe.x,hold.z-toe.z)
 hold.y=toe.y+sqrt(BROOM_LENGTH*BROOM_LENGTH-horizontal.length_squared())
 var end=m.root.global_position+r*toe
 g.reach_hand(m,0,m.root.global_position+r*hold)
 var palm=m.hands[0].to_global(BROOM_GRIP)
 var shaft=(palm-end)/BROOM_LENGTH
 var across=U.cross(shaft).normalized()
 a.tool.global_transform=Transform3D(Basis(across,shaft,across.cross(shaft).normalized()),palm)
 if rest>0.:preload("res://family_recovery.gd").wipe(g,m,age)

func animate(g,h,a,t,dt):
 var m=a.m
 var beat=t*2.25+a.seed
 var tool=a.task if a.task in ["Cooking","Sweeping","Winnowing","Sorting vegetables","Playing"] and not a.walking else ""
 show_tool(g,a,tool)
 match tool:
  "Cooking":
   m.head.rotation.x=-.29
   var pot=h.frame*Vector3(3.46*h.k,1.511,-1.1)
   g.reach_hand(m,0,pot+Vector3(.079*sin(beat),.036*sin(2.*beat),.094*cos(beat)))
   a.tool.global_basis=Basis.IDENTITY
   a.tool.global_position=m.hands[0].to_global(-U*.056)
  "Sweeping":_sweep(g,a,t,dt)
  "Winnowing","Sorting vegetables":
   var up=.055*sin(3.*beat) if tool=="Winnowing" else 0.
   var mid=Vector3(0.,.901+up,-.356)
   a.tool.transform=Transform3D(Basis(X,up*2.6),mid)
   for j in 2:
    var v=mid+X*(j*2-1)*.212+U*.056
    if tool=="Sorting vegetables" and j==0:v=mid+Vector3(.15*sin(beat),.162+.079*cos(beat),.044)
    g.reach_hand(m,j,m.root.to_global(v))
   m.head.rotation.x=-.42
  "Playing":
   # Bounce the ball against the veranda, catching it in alternating hands.
   var step=t*1.29+a.seed
   var f=fposmod(step,1.)
   var s=1.-2.*float(floori(step)%2)
   a.tool.position=Vector3(s*.226*(1.-2.*f),.065+.959*pow(absf(2.*f-1.),2.),-.374)
   for j in 2:
    var side=j*2-1
    g.reach_hand(m,j,m.root.to_global(Vector3(side*.226,.975+.118*cos(TAU*f)*(.5+.5*s*side),-.38)))
   m.head.rotation.x=-.37+.18*cos(TAU*f)
  _:
   if not a.walking:
    var at=m.root.to_global(Vector3(-.156,1.+.032*sin(beat),-.212))
    g.reach_hand(m,0,at)
 var talking=a.get("greet",0.)>0.
 Nuance.tick(g,m,dt,talking,talking,not a.walking and tool=="")

const Neighbour=preload("res://neighbour_life.gd")
const Hands=preload("res://hand_form.gd")
const EMPHASIS={"friendly":1.,"reserved":.63,"lively":1.17,"practical":.82}

# A one-shot response, stored on the live rig only. Streaming a neighbour
# with an existing memory back into view must not trigger a second wave.
func react(g,a,clock,dt):
 var m=a.m
 if not m:return
 var task=a.get("task","")
 if task=="Sleeping":
  m.erase("family_reaction")
  return
 var mood=a.get("mood","neutral")
 var greet=a.get("greet",0.)
 var exchange=a.get("exchange") if greet<=0. else null
 if exchange:
  mood=exchange.mood
  greet=exchange.seconds
 var looking=a.get("visitor_look",0.)>clock and not exchange and greet<=0.
 if looking:greet=a.visitor_look-clock
 if not m.has("family_reaction"):
  if mood=="neutral" and greet<=0.:return
  m.family_reaction={"mood":mood,"last":0.,"start":clock-5.,"turn":Vector3.ZERO,
   "ready":false,"palm":Vector3.ZERO,"weight":0.,"contact":false}
 var s=m.family_reaction
 var continuing=greet>0. and s.last>0. and not exchange and not s.get("exchange",false)
 if mood!=s.mood or (greet>s.last+.01 and not continuing):
  s.start=clock if mood!="neutral" or greet>0. else clock-2.6
  s.contact=greet>0.
  # Store the cooldown on the person, not the pooled body. A second
  # line or a refreshed conversation timer is not another arrival.
  if exchange:
   s.arrival=""
  elif not looking and greet>0. and not a.get("walking",false) and g.get("hero"):
   var fresh=clock>=a.get("signal_after",-1.)
   s.arrival=_welcome(g,a,mood) if fresh else "listen"
   a.signal_after=clock+9.
  else:s.arrival=""
 s.last=greet
 s.mood=mood
 var age=maxf(0.,clock-s.start)
 var style=a.get("trait","friendly")
 var gain=EMPHASIS.get(style,1.)
 var t=age*(.96+.021*(m.profile.seed%5))*(1.12 if style=="lively" else 1.)
 var response=0. if looking or s.get("arrival","")=="listen" else smoothstep(0.,.27,t)-smoothstep(1.48,2.48,t)
 var blend=1.-exp(-10.*dt)
 var attention=smoothstep(0.,.48,greet)
 var walking=a.get("walking",false)
 var bite=m.get("food_lift",0.) if task=="Eating" else 0.
 if task=="Lunch break":
  var mouth=m.head.get_node("Portrait").to_global(Vector3(.033,.069,-.163))
  bite=1.-smoothstep(.08,.24,m.hands[1].global_position.distance_to(mouth))
 var busy=task not in ["Getting ready","Waiting for the bus","Back from school","Resting","","Idle"]
 # Nuance owns the only facial blend and speech clock. Supply a fresh
 # intent for the next tick, even for a silent listener or a mouthful.
 s.ready=true
 s.strength=1.
 if mood=="thoughtful":s.strength=.54
 elif mood=="warm":s.strength=.94 if style!="reserved" else .68
 elif mood=="grateful":s.strength=.94
 elif mood=="neutral":s.strength=.46 if greet>0. and style in ["friendly","lively"] else 0.
 s.bite=bite
 s.exchange=true if exchange else false
 s.speaking=exchange.speaking if exchange else false
 s.silent=s.exchange and not s.speaking
 s.focus=.89*attention
 s.look=Vector2.ZERO
 s.glance=Vector2.ZERO
 if mood=="worried":s.glance=Vector2(.42*sin(7.*t),-.62)*response
 elif mood=="thoughtful":s.glance=Vector2(.65,.68)*response
 elif mood=="wary":s.glance.x=.52*response
 # Keep the chest, gait and foot planting exactly where the job put them.
 # A cook can look back briefly, a walker only diverts their gaze a little.
 var turn=Vector3.ZERO
 if attention>0.:
  var aim=m.body.to_local(exchange.point if exchange else g.pos+U*1.5)-m.head.position
  var limit=.43 if walking else (.55 if busy else .97)
  var tilt=clampf(atan2(aim.y,Vector2(aim.x,aim.z).length()),-.37,.44)
  var swivel=clampf(atan2(-aim.x,-aim.z),-limit,limit)
  var relative=Vector2(m.head.rotation.y+s.turn.y-swivel,tilt-m.head.rotation.x-s.turn.x)
  s.look=Vector2(clampf(relative.x/.52,-1.,1.),clampf(relative.y/.31,-1.,1.))
  turn=Vector3(tilt-m.head.rotation.x,swivel-m.head.rotation.y,0.)*attention*smoothstep(.085,.215,age)
  turn*=.48 if busy or walking else .9
 var nod=smoothstep(.1,.42,t)-smoothstep(.42,.83,t)
 var beat=Vector3(-.18*nod,0.,.057*response)
 match mood:
  "grateful":beat=Vector3(-.34*(smoothstep(.06,.6,t)-smoothstep(.79,1.44,t)),0.,-.048*response)
  "happy":beat=Vector3(-.14*nod+.103*sin(13.*t)*response,0.,-.09*response)
  "thoughtful":beat=Vector3(.1,-.14,.14)*response
  "worried":beat=Vector3(-.17,.21*sin(6.*t),-.073)*response
  "wary":beat=Vector3(.075,-.24,.027)*response
 # A listener acknowledges the first phrase. The reply starts after
 # the speaker has finished, without mirroring their arm or mouth.
 var respect=s.get("arrival","")=="respect"
 var speaking_time=-1.
 if exchange:
  var elapsed=Neighbour.LENGTH-exchange.seconds
  var second=exchange.get("second",false)
  var listen=elapsed-(.28 if second else 3.43)
  speaking_time=elapsed-(3.43 if second else .28)
  var close=exchange.get("close",false)
  var depth=.26 if exchange.get("elder",false) else (.19 if close else .115)
  var yes=smoothstep(.37,.68,listen)-smoothstep(.68,1.09,listen)
  var tilt0=smoothstep(.04,.35,listen)-smoothstep(1.5,2.16,listen)
  beat=Vector3(-depth*yes,.0,(.112 if close else .052)*tilt0)
  if exchange.speaking:beat+=Vector3(-.088,.0,-.047)*sin(PI*clampf(speaking_time/2.8,0.,1.))
 elif respect:
  var bow=smoothstep(.25,.674,age)-smoothstep(.92,1.4,age)
  beat=Vector3(-.34,0.,0.)*bow
  turn.x=lerpf(turn.x,-m.head.rotation.x,bow)
 turn+=beat*gain*(.52 if busy or walking else 1.)
 s.turn=s.turn.lerp(turn,blend)
 m.head.rotation+=s.turn*(1.-bite)
 # Never release a utensil, pencil, tool or the swinging arms of a walker.
 if busy or walking or a.get("pastime","")!="" or m.get("work_count",0)>0 or (a.get("tool") and a.tool.visible):
  s.weight=0.
 elif exchange:
  # Leave study, eating and floor-sitting contacts to their pose solvers.
  s.weight=0.
  if task=="Waiting for the bus" and exchange.speaking:
   var sweep=smoothstep(.12,.58,speaking_time)-smoothstep(1.46,2.17,speaking_time)
   _offer(g,m,sweep,exchange.get("close",false),exchange.get("elder",false))
 elif respect:
  s.weight=smoothstep(.075,.59,age)-smoothstep(1.36,1.97,age)
  if s.weight>.0001:_namaskaram(g,m,s.weight,age)
 elif s.get("arrival","")=="welcome":
  s.weight=smoothstep(.12,.56,age)-smoothstep(1.19,1.86,age)
  _offer(g,m,s.weight,true,false)
 elif response>0. or s.weight>.005:
  _reply_hand(g,m,s,t,mood,gain,blend)
 if mood=="neutral" and age>3.6 and greet<=0. and s.weight<.005:
  m.erase("family_reaction")

static func _reply_hand(g,m,s,t,mood,gain,blend):
 # Shoulder-relative marks also work on an adult sitting on a cot or a
 # child sitting cross-legged. The arm never pulls the pelvis off the mat.
 var point=Vector3(-.26,1.14,-.38)
 var wave=0.
 var weight=smoothstep(.09,.5,t)-smoothstep(1.23,1.91,t)
 match mood:
  "warm","happy":
   wave=sin(11.5*t)*gain
   var lift=.34*gain
   if not s.contact:lift*=.46
   point=Vector3(-.405+.127*wave,1.25+lift+.023*cos(10.*t),-.276)
  "grateful":point=Vector3(.055,1.207,-.195)
  "thoughtful":point=m.body.to_local(m.head.get_node("Portrait").to_global(Vector3(-.082,.009,-.161)))
  "worried":point=Vector3(-.107,1.288,-.204)
  "wary":point=Vector3(-.252,1.213,-.439)
  _:weight*=.7
 if s.weight<.005:s.palm=point
 s.palm=s.palm.lerp(point,blend)
 s.weight=lerpf(s.weight,weight,blend)
 # Interpolate the palm in space first. Blending between two nearly
 # opposite forearm rotations alone can flip the wrist en route to the chin.
 var palm=m.hands[0].to_global(Vector3.DOWN*.052)
 g.grasp(m,0,palm.lerp(m.body.to_global(s.palm),s.weight),smoothstep(0.,.38,s.weight))
 m.hands[0].rotation.z+=.39*wave*s.weight

# Restrict the formal greeting to a first warm exchange with an elder.
# A familiar visitor gets an invitation, and a wary person keeps space.
static func _welcome(g,a,mood):
 if mood not in ["warm","happy"]:return ""
 var trust=0
 if a.has("id") and g.get("social"):trust=g.social.trust(a.id)
 if trust<0:return "listen"
 if trust>0:return "welcome"
 var visitor=g.hero.get("profile",{}).get("age",0)
 var senior=visitor>=60 and visitor-a.m.profile.age>=18
 if senior and mood=="warm" and a.task in ["Idle","Getting ready","Back from school","Waiting for the bus"]:
  return "respect"
 return ""

# Solve the two fixed-length bones in torso coordinates, then align the
# free palm independently. Both elbow poles swing outside the ribcage.
static func _present(g,m,i,wrist,palm,weight,spread):
 var arm=m.arms[i]
 var fore=m.fore[i]
 var hand=m.hands[i]
 var side=i*2.-1.
 var start=m.body.to_local(hand.global_position)
 var point=start.lerp(wrist,weight)+Vector3(.053*side,0.,-.118)*sin(PI*weight)
 var elbow=g.limb_joint(arm.position,point,Vector3(side*.81,-1.,-.22),.284,.23)
 var upper=Basis(Quaternion(-U,(elbow-arm.position).normalized()))
 var lower=Basis(Quaternion(-U,(point-elbow).normalized()))
 var rest=arm.basis*fore.basis*hand.basis
 arm.basis=arm.basis.orthonormalized().slerp(upper,minf(1.,weight*2.))
 fore.basis=fore.basis.orthonormalized().slerp(upper.transposed()*lower,minf(1.,weight*2.))
 var forward=Basis(X,PI*.5)
 var face=rest.orthonormalized().slerp(forward,minf(1.,2.*weight)) if weight<.5 else forward.slerp(palm,2.*weight-1.)
 hand.basis=(arm.basis*fore.basis).transposed()*face
 Hands.flex(hand,spread*weight,0.)

static func _namaskaram(g,m,weight,t):
 var height=1.235+.039*(smoothstep(.39,.82,t)-smoothstep(1.09,1.49,t))
 for i in 2:
  var s=i*2.-1.
  var wrist=Vector3(s*.168*m.hands[i].mesh.get_aabb().size.y,height,-.314)
  var palm=Basis(X,PI-.27)*Basis(U,-.182*s)*Basis(Z,-.053*s)
  _present(g,m,i,wrist,palm,weight,.93)

static func _offer(g,m,w,close,elder):
 if w<=.0001:return
 var open=.08 if close and not elder else 0.
 var wrist=Vector3(-.24-open,1.112+open,-.344)
 var inward=Vector3(.23,-.12,-1.).normalized()
 var back=Vector3.UP
 var across=back.cross(inward).normalized()
 var palm=Basis(inward.cross(across),-inward,-across)
 _present(g,m,0,wrist,palm,w,.37)
