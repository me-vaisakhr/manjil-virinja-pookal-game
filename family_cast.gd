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
var templates={}
var tools={}

func _template(g,a):
 var p
 if a.child:
  p=School._profile(a.variant)
 else:
  p=Identity.preset(a.preset)
  p.age=69 if a.elder else 35+a.preset%11
  p.footwear=2
  p.towel=false
  p.expression=1
  if not a.elder and a.preset in [4,16]:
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
 var key=a.variant+100 if a.child else (a.preset+30 if a.elder else a.preset)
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
   # A bundle of coconut ribs, tied with two bands of coir.
   for j in 17:
    var p=X*(j-8)*.017-Z*(.38+.021*(j%3))-U*.752
    b.rod(U*.112+X*(j-8)*.001,p,.009,Rooms.COIR.darkened((j%4)*.095),.004,5)
   for y in [.014,.126]:
    var start=-U*y-Z*((y+.094)*.464)
    b.rod(start,start-U*.023-Z*.01,.039,Rooms.TEAK,-1.,6)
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
  "Sweeping":
   var sway=sin(beat*1.48)
   m.body.rotation.x=-.32
   m.head.rotation.x=-.22
   g.reach_hand(m,0,m.root.to_global(Vector3(-.14+.31*sway,.795,-.486)))
   var hand=m.root.to_local(m.hands[0].global_position)
   a.tool.transform=Transform3D(Basis(Z,.27*sway),hand)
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
 Nuance.tick(g,m,dt,a.greet>0.,a.greet>0.,not a.walking and tool=="")
