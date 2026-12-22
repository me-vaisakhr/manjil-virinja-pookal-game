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
 var effort=1.-smoothstep(0.,1.,pause)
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

# The face has separate blink, speech and smile channels. Change the last
# one and the brow height without losing eye motion or the spoken syllable.
const Portrait=preload("res://portrait.gd")
# Smile, brow lift and lid narrowing.
const EXPRESSION={
 "neutral":Vector3(.24,.03,0.),
 "warm":Vector3(.83,.38,.06),
 "happy":Vector3(.99,.57,.19),
 "grateful":Vector3(.72,.46,.05),
 "thoughtful":Vector3(.13,-.29,.12),
 "worried":Vector3(.01,.88,0.),
 "wary":Vector3(.01,-.84,.27)
}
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
  var base=Vector3(Nuance.SMILE[m.profile.expression],Nuance.BROW[m.profile.expression],0.)
  m.family_reaction={"mood":mood,"last":0.,"start":clock-5.,"turn":Vector3.ZERO,
   "tone":base,"palm":Vector3.ZERO,"weight":0.,"contact":false}
 var s=m.family_reaction
 if greet>s.last+.01 or mood!=s.mood:
  s.start=clock if mood!="neutral" or greet>0. else clock-2.6
  s.contact=greet>0.
 s.last=greet
 s.mood=mood
 var age=maxf(0.,clock-s.start)
 var style=a.get("trait","friendly")
 var gain=EMPHASIS.get(style,1.)
 var t=age*(.96+.021*(m.profile.seed%5))*(1.12 if style=="lively" else 1.)
 var response=0. if looking else smoothstep(0.,.27,t)-smoothstep(1.48,2.48,t)
 var blend=1.-exp(-10.*dt)
 var attention=smoothstep(0.,.48,greet)
 var walking=a.get("walking",false)
 var bite=m.get("food_lift",0.) if task=="Eating" else 0.
 if task=="Lunch break":
  var mouth=m.head.to_global(Vector3(-.033,.069,-.163))
  bite=1.-smoothstep(.08,.24,m.hands[0].global_position.distance_to(mouth))
 var busy=task not in ["Getting ready","Waiting for the bus","Back from school","Resting","","Idle"]
 var friendly=mood in ["warm","happy","grateful"] or (mood=="neutral" and style in ["friendly","lively"])
 var target=EXPRESSION.get(mood,EXPRESSION.neutral)
 if friendly:
  target.x=minf(1.,target.x+.28*response*gain)
  if style=="reserved":target.x*=.83
 if mood=="neutral" and greet<=0.:
  target=Vector3(Nuance.SMILE[m.profile.expression],Nuance.BROW[m.profile.expression],0.)
 s.tone=s.tone.lerp(target,blend)
 if m.has("face_anim") and m.has("nuance"):
  var blink=m.face_anim.lids.get_blend_shape_value(0)
  var laugh=0.
  if mood=="happy":
   laugh=response*pow(maxf(0.,sin(t*13.)),2.)
  var look=m.nuance.eyes
  if mood=="worried":look+=Vector2(.62*sin(7.*t),-.52)*response
  elif mood=="thoughtful":look+=Vector2(.64,.71)*response
  elif mood=="wary":look.x+=.66*response
  var speech=maxf(m.nuance.mouth,.52*laugh)*(1.-bite)
  if exchange:
   var syllable=clampf(.46+.24*sin(clock*24.)+.27*sin(clock*13.3),0.,.85)
   speech=syllable*(1.-bite) if exchange.speaking else 0.
  Portrait.animate(m,maxf(blink,s.tone.z+.16*laugh),look,s.tone.x,speech,s.tone.y+.09*speech)
 # Keep the chest, gait and foot planting exactly where the job put them.
 # A cook can look back briefly, a walker only diverts their gaze a little.
 var turn=Vector3.ZERO
 if attention>0.:
  var aim=m.body.to_local(exchange.point if exchange else g.pos+U*1.5)-m.head.position
  var limit=.43 if walking else (.55 if busy else .97)
  var tilt=clampf(atan2(aim.y,Vector2(aim.x,aim.z).length()),-.37,.44)
  var swivel=clampf(atan2(-aim.x,-aim.z),-limit,limit)
  turn=Vector3(tilt-m.head.rotation.x,swivel-m.head.rotation.y,0.)*attention
  turn*=.48 if busy or walking else .9
 var nod=smoothstep(.1,.42,t)-smoothstep(.42,.83,t)
 var beat=Vector3(-.18*nod,0.,.057*response)
 match mood:
  "grateful":beat=Vector3(-.34*(smoothstep(.06,.6,t)-smoothstep(.79,1.44,t)),0.,-.048*response)
  "happy":beat=Vector3(-.14*nod+.103*sin(13.*t)*response,0.,-.09*response)
  "thoughtful":beat=Vector3(.1,-.14,.14)*response
  "worried":beat=Vector3(-.17,.21*sin(6.*t),-.073)*response
  "wary":beat=Vector3(.075,-.24,.027)*response
 turn+=beat*gain*(.52 if busy or walking else 1.)
 s.turn=s.turn.lerp(turn,blend)
 m.head.rotation+=s.turn*(1.-bite)
 # Never release a utensil, pencil, tool or the swinging arms of a walker.
 if busy or walking or a.get("pastime","")!="" or m.get("work_count",0)>0 or (a.get("tool") and a.tool.visible):
  s.weight=0.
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
  "thoughtful":point=m.body.to_local(m.head.to_global(Vector3(-.082,.009,-.161)))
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
