extends RefCounted

# Visuals only. Reuse the commuter's real wheel and steering nodes. The
# rideable vehicles, riders, lights and traffic bodies never change owner.
const Craft=preload("res://craft.gd")
const Enamel=preload("res://enamel.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const STEEL=Color("aaa9a2")
const DARK=Color("373837")
const RUBBER=Color("202021")
const AMBER=Color("e3821b")
var active=0
var swaps=0
var models={}

func tick(g):
 active=0
 var built=false
 for c in g.traffic_brain.commuters:
  if c.model!="bullet" and c.model!="scooter":continue
  var art=c.art
  if not is_instance_valid(art):continue
  var at=art.global_position+Y*.52
  var d2=minf(at.distance_squared_to(g.cam.global_position),at.distance_squared_to(g.actor.global_position))
  var state=models.get(art)
  # A garage change replaces mesh resources. Invalidate just that model.
  if state and _changed(state):
   if state.far:_switch(state,false)
   for n in state.simple:n.queue_free()
   models.erase(art)
   state=null
  if not art.is_visible_in_tree():continue
  # Use full geometry up close. Extend that range with zoom and keep a
  # dead band so a stopped bike doesn't alternate detail with camera bob.
  var threshold=(2.25 if state and state.far else 2.65)*maxf(1.,.589/tan(deg_to_rad(g.cam.fov)*.5))
  var far=d2>threshold*threshold
  if not state:
   if not far or built or d2>34.*34.:continue
   state=_create(c)
   models[art]=state
   built=true
  if state.far!=far:_switch(state,far)
  if far:active+=1

func _switch(state,far):
 for i in state.original.size():
  state.original[i].layers=0 if far else state.layers[i]
 for n in state.simple:n.visible=far
 state.far=far
 swaps+=1

func _changed(state):
 for i in state.painted.size():
  if state.painted[i].mesh.get_instance_id()!=state.ids[i]:return true
 return false

func _create(c):
 var art=c.art
 var parts=art.get_meta(&"paint_parts")
 var state={"far":false,"original":parts.values(),"layers":[],"simple":[],"painted":[],"ids":[]}
 for n in state.original:state.layers.append(n.layers)
 # Read the four enamel channels without reading vertex buffers back.
 var p=Enamel.defaults(c.model)
 for key in ["Body/paint","Body/vinyl","FrontWheel/alloy"]:
  var n=parts[key]
  state.painted.append(n)
  state.ids.append(n.mesh.get_instance_id())
  var delta=n.get_meta(&"enamel_delta",{})
  for channel in delta:
   if p.has(channel):p[channel]=(p[channel]+delta[channel]).clamp()
 var bullet=c.model=="bullet"
 var b=Craft.new()
 b.anatomical=true
 b.material.vertex_color_is_srgb=true
 for hub in [c.front,c.rear]:
  _wheel(b,c.hub.y if hub==c.front else hub.position.y,bullet,p.rims)
  state.simple.append(b.flush(hub))
 if bullet:_bullet(b,p)
 else:_scooter(b,p)
 state.simple.append(b.flush(art))
 _fork(b,p,bullet)
 state.simple.append(b.flush(c.fork,-c.fork.position))
 for n in state.simple:
  n.name="Commuter silhouette"
  n.layers=parts["Body/paint"].layers
  n.visible=false
 return state

func _wheel(b,r,bullet,rims):
 # Lathed rubber, turned metal rim and drum. A dozen crossed spokes
 # indicate spin on the Bullet. The Chetak has pressed steel discs.
 var inner=.247 if bullet else .133
 var profile=[Vector2(-.028,inner),Vector2(-.045,inner+.036),Vector2(-.022,r-.004),
  Vector2(0,r),Vector2(.022,r-.004),Vector2(.045,inner+.036),Vector2(.028,inner)]
 var a=Y
 for i in range(1,21):
  var d=Y*cos(TAU*i/20.)+Z*sin(TAU*i/20.)
  for j in range(1,profile.size()):
   var p=profile[j-1]
   var q=profile[j]
   b.face(X*p.x+a*p.y,X*p.x+d*p.y,X*q.x+d*q.y,X*q.x+a*q.y,RUBBER)
  b.face(-X*.028+a*inner,X*.028+a*inner,X*.028+d*inner,-X*.028+d*inner,rims)
  for s in [-1.,1.]:
   var x=X*s*.029
   b.face(x+a*inner,x+d*inner,x+d*(inner-.015),x+a*(inner-.015),rims)
  a=d
 if bullet:
  for i in 12:
   var t=TAU*i/12.
   b.rod((Y*cos(t+.4)+Z*sin(t+.4))*.07,(Y*cos(t)+Z*sin(t))*.242,.003,STEEL,-1.,3)
 else:
  b.rod(-X*.023,X*.023,.127,rims,-1.,14)
  for i in 5:
   var t=TAU*i/5.
   var pos=(Y*cos(t)+Z*sin(t))*.1
   b.rod(pos-X*.029,pos+X*.029,.011,DARK,-1.,4)
 b.rod(-X*.06,X*.06,.074,STEEL,-1.,12)

func _guard(b,center,start,end):
 var a=Y*sin(start)+Z*cos(start)
 for i in range(1,13):
  var t=lerpf(start,end,i/12.)
  var d=Y*sin(t)+Z*cos(t)
  for s in [-1.,1.]:
   var side=center+X*s*.075
   b.face(center+a*.377,center+d*.377,side+d*.34,side+a*.34,STEEL)
  a=d

func _bullet(b,p):
 _guard(b,Vector3(0,.33,-.685),1.115,3.487)
 b.egg(Vector3(0,.814,.131),Vector3(.16,.13,.225),p.body,14,9)
 b.egg(Vector3(0,.748,-.27),Vector3(.14,.063,.242),p.seat,12,7)
 b.egg(Vector3(0,.798,-.636),Vector3(.15,.088,.229),p.seat,12,7)
 b.box(Vector3(0,.616,-.39),Vector3(.18,.148,.35),p.body)
 b.rod(Vector3(0,.9,.411),Vector3(0,.67,-.31),.048,p.body)
 b.box(Vector3(0,.33,-.086),Vector3(.23,.198,.27),DARK)
 b.rod(Vector3(-.135,.327,.079),Vector3(.135,.327,.079),.124,STEEL,-1.,14)
 b.rod(Vector3(0,.38,.09),Vector3(0,.66,.12),.107,DARK)
 for j in 6:b.box(Vector3(0,.432+j*.036,.112),Vector3(.21,.013,.21),STEEL)
 for s in [-1.,1.]:
  b.egg(Vector3(.154*s,.822,.18),Vector3(.009,.024,.086),p.trim)
  b.rod(Vector3(s*.094,.67,-.534),Vector3(s*.101,.33,-.672),.024,STEEL)
  b.rod(Vector3(s*.095,.33,-.685),Vector3(s*.095,.326,-.183),.021,p.body)
  b.rod(Vector3(s*.074,.348,-.185),Vector3(s*.084,.646,-.26),.028,p.body)
  b.rod(Vector3(s*.015,.57,-.998),Vector3(s*.17,.56,-1.013),.01,STEEL)
  b.egg(Vector3(s*.17,.56,-1.028),Vector3(.034,.034,.035),AMBER)
 b.rod(Vector3(-.113,.54,.18),Vector3(-.166,.186,.17),.025,STEEL)
 b.rod(Vector3(-.166,.186,.17),Vector3(-.166,.214,-.986),.023,STEEL,.041)
 b.box(Vector3(0,.499,-1.018),Vector3(.19,.191,.059),RUBBER)
 b.box(Vector3(0,.558,-1.056),Vector3(.118,.066,.035),Color("ba281d"))

func _scooter(b,p):
 b.box(Vector3(0,.211,.012),Vector3(.397,.042,.535),p.trim)
 b.egg(Vector3(0,.491,-.415),Vector3(.164,.192,.369),p.body,12,8)
 for s in [-1.,1.]:
  b.egg(Vector3(.138*s,.427,-.493),Vector3(.114,.176,.335),p.body,14,8)
  b.rod(Vector3(.135*s,.522,-.635),Vector3(.224*s,.512,-.69),.014,STEEL)
  b.egg(Vector3(.224*s,.512,-.709),Vector3(.033,.033,.036),AMBER)
 for z in [-.555,-.19]:
  b.egg(Vector3(0,.727,z),Vector3(.159,.058,.18),p.seat,12,7)
  b.box(Vector3(0,.646,z-.04),Vector3(.18,.124,.23),p.body)
 b.rod(Vector3(0,.17,-.83),Vector3(0,.586,-.698),.082,p.trim)
 b.rod(Vector3(0,.475,-.748),Vector3(0,.73,-.888),.031,DARK)
 b.rod(Vector3(0,.73,-.856),Vector3(0,.73,-.946),.212,RUBBER,-1.,18)
 b.rod(Vector3(0,.73,-.945),Vector3(0,.73,-.95),.132,p.rims,-1.,14)
 b.box(Vector3(0,.45,-.854),Vector3(.16,.075,.048),Color("ba281d"))
 # Swept leg shield from footboard up to the steering head.
 var previous=[]
 for row in [[.21,.25,.19],[.292,.343,.23],[.49,.44,.25],[.67,.49,.25],[.865,.457,.24],[.941,.44,.094]]:
  var strip=[]
  for j in range(-3,4):
   var t=j/3.
   strip.append(Vector3(t*row[2],row[0],row[1]-.057*t*t))
   if not previous.is_empty() and j> -3:
    b.face(previous[j+2],previous[j+3],strip[j+3],strip[j+2],p.body)
  previous=strip

func _fork(b,p,bullet):
 var head=Vector3(0,.943,.528) if bullet else Vector3(0,1.032,.502)
 var r=.1 if bullet else .084
 b.rod(head-Z*.176,head,r*.92,p.body,r*1.05,14)
 b.rod(head,head+Z*.032,r*1.05,STEEL,r,14)
 b.egg(head+Z*.032,Vector3(r,r,.021),Color("f5e4bd"),12,6)
 if bullet:_guard(b,Vector3(0,.326,.685),.496,3.007)
 else:b.egg(Vector3(0,.364,.629),Vector3(.111,.126,.246),p.body,12,7)
 for s in [-1.,1.]:
  var axle=Vector3(s*.092,.326,.685) if bullet else Vector3(s*.065,.214,.617)
  var stem=Vector3(s*.09,.96,.375) if bullet else Vector3(s*.064,.966,.455)
  b.rod(axle,stem,.021,STEEL)
  b.rod(axle.lerp(stem,.47),stem,.032,p.body,.04)
  var grip=Vector3(.33*s,1.055,.275) if bullet else Vector3(.267*s,.993,.384)
  b.rod(stem,grip,.021,STEEL if bullet else p.body)
  b.rod(grip-X*.06*s,grip+X*.06*s,.021,RUBBER)
  var mirror=Vector3(.348*s,1.248,.32) if bullet else Vector3(.319*s,1.186,.411)
  b.rod(grip-X*.083*s,mirror,.007,STEEL)
  b.egg(mirror,Vector3(.059,.06,.023),Color("94a7ad"))
  var lamp=Vector3(.174*s,.827,.475) if bullet else Vector3(.17*s,1.001,.491)
  b.rod(stem,lamp,.011,STEEL)
  b.egg(lamp,Vector3(.034,.034,.039),AMBER)
