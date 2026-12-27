extends RefCounted
const Finish=preload("res://building_finish.gd")
# Local +Z faces the gate. The bedrooms and kitchen swap sides on adjoining plots.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const TEAK=Color("623822")
const DARK=Color("34231e")
const BRASS=Color("c69042")
const LIME=Color("ead9ad")
const COIR=Color("c3955f")
const CLAY=Color("8e4029")
const MILK=Color("f2e5c7")
const IRON=Color("383435")
const SILL=.342
const PART=1.54
const SIDE_Z=-.34
const FRONT_Z=1.53
const WIDTH=1.38
var home_time=preload("res://home_time.gd").new()
var furnishings={}
var leaves={}
var partitions={}

static func block(g,frame,local,size):
 var p=frame*local
 var d=(frame.basis*size).abs()
 if g is StaticBody3D:
  var shape=CollisionShape3D.new()
  shape.shape=BoxShape3D.new()
  shape.shape.size=Vector3(d.x,size.y,d.z)
  shape.position=p
  g.add_child(shape)
  return shape
 g.solid(p.x,p.z,d.x,d.z,d.y,p.y-size.y*.5)
 return g.walls.get_child(-1)

static func shell(g,frame,wall):
 walls(g,frame)
 exterior(g.b,wall)

static func walls(g,frame):
 for side in [-1,1]:
  block(g,frame,Vector3(2.51*side,1.66,1.51),Vector3(3.40,2.68,.2))
  block(g,frame,Vector3(4.1*side,1.67,-.8),Vector3(.21,2.7,4.58))
 block(g,frame,Vector3(0.,1.68,-3.05),Vector3(8.39,2.7,.2))

static func exterior(b,wall):
 preload("res://house_windows.gd").shell(b,wall)
 Finish.wash(b,Vector3(0.,2.69,1.51),Vector3(1.63,.68,.2),wall)
 b.box(U*.342-Z*.75,Vector3(8.,.014,4.39),Color("814334"))
 for j in 7:b.box(Vector3(0,2.788,.97-j*.58),Vector3(8.14,.135,.106),TEAK)
 jamb(b,Vector3(0,SILL,FRONT_Z),0.)

static func jamb(b,p,angle,stop=1.):
 var r=Basis(U,angle)
 var half=WIDTH*.5
 for side in [-1.,1.]:
  var gap=.046 if side<0. else .004
  var width=.124-gap
  var post=p+r.x*side*(half+gap+width*.5)
  Finish.board(b,post+U*1.,Vector3(width,2.,.24),TEAK,r)
  Finish.board(b,post+U*.092,Vector3(width+.008,.18,.278),DARK,r)
  for face in [-1.,1.]:
   var lip=post+r.z*.129*face
   Finish.board(b,lip+U*1.081,Vector3(width,1.81,.024),TEAK.darkened(.28),r)
   Finish.board(b,lip+U*1.08-r.x*side*(width*.5-.014),Vector3(.017,1.805,.042),Color("945633"),r)
  Finish.board(b,p+r.x*side*(half+.023)+r.z*.079*stop+U,Vector3(.085,1.96,.057),DARK,r)
 Finish.board(b,p+U*2.047,Vector3(1.74,.128,.29),TEAK,r)
 Finish.board(b,p+U*2.115,Vector3(1.795,.031,.316),Color("965932"),r)
 Finish.board(b,p+U*2.152,Vector3(1.844,.051,.345),DARK,r)
 Finish.board(b,p+U*1.979+r.z*.082*stop,Vector3(1.38,.039,.054),DARK,r)
 # Worn timber threshold and a pale strip on the tread.
 Finish.board(b,p+U*.01,Vector3(1.464,.022,.233),TEAK,r)
 Finish.board(b,p+U*.022,Vector3(1.307,.005,.104),Color("a97145"),r)
 var plates=b.vertices.size()
 for y in HINGES:
  b.box(p-r.x*(half+.033)+U*y+r.z*.02*stop,Vector3(.087,.071,.02),IRON,r)
 Finish.mark(b,plates,Finish.IRON,p.y)

const HINGES=[.265,1.028,1.727]
const PATINA=Color("735332")
const POLISHED=Color("e6b566")

# A single illuminated face is sufficient for flush details, including the
# grain and the lock. Winding is reversed on the inner face of the leaf.
static func _inlay(b,x,y,z,w,h,side,tint):
 var c=Vector3(x,y,z*side)
 var u=X*(w*.5*side)
 var v=U*(h*.5)
 b.face(c-u-v,c+u-v,c+u+v,c-u+v,tint)

static func _panel(b,x,y,width,height,side,tone):
 var c=Vector3(x,y,0.)
 var corners=[]
 var first=b.vertices.size()
 # Routed rim, shadow line and bevel up to the raised central panel.
 for row in [[.0,.041,DARK],[.015,.046,tone.lightened(.108)],[.032,.022,tone.darkened(.31)],[.061,.035,tone]]:
  var a=c+Z*(side*row[1])
  var u=X*((width*.5-row[0])*side)
  var v=U*(height*.5-row[0])
  var q=[a-u-v,a+u-v,a+u+v,a-u+v]
  if not corners.is_empty():
   for i in 4:
    var j=(i+1)%4
    b.face(corners[i],corners[j],q[j],q[i],row[2])
  corners=q
 var boards=2 if width<.6 else 5
 var w=(width-.122)/boards
 var h=height-.122
 for i in boards:
  var at=x+(i-(boards-1)*.5)*w
  _inlay(b,at,y,.035,w-.002,h,side,tone*[1.04,.95,1.,1.08,.93][i])
  # Tapered streaks in the vertical grain. Vary their length and position.
  var foot=Vector3(at+.052*sin(i*7.+x*20.),y-.38*h,.0358*side)
  var tip=foot+U*h*(.49+.23*cos(i*3.3+y*7.))
  b.face(foot,foot+X*.009*side+U*.035,tip,foot-X*.002*side+U*.06,tone.darkened(.125))

 Finish.mark(b,first,Finish.TEAK)
 Finish.routed(b,first,3,Z*side)

static func _handle(b,side,outer):
 var start=b.vertices.size()
 var axis=Z*side
 var p=Vector3(1.283,1.036,0.)
 var bronze=BRASS if outer else Color("967042")
 # Cast pull on two projecting bosses. The grip wears brighter than the
 # tarnished escutcheon. Leave knuckle space between handle and timber.
 b.box(p+axis*.044,Vector3(.082,.326,.012),PATINA)
 _inlay(b,p.x,p.y,.051,.063,.296,side,bronze)
 for h in [-.102,.102]:
  var mount=p+U*h
  b.rod(mount+axis*.05,mount+axis*.114,.032,PATINA,.017,6)
  _inlay(b,p.x,p.y+h*1.33,.052,.011,.011,side,DARK)
 b.rod(p+axis*.114-U*.111,p+axis*.114+U*.111,.017,POLISHED if outer else BRASS,-1.,7)
 b.box(p-U*.216+axis*.046,Vector3(.062,.074,.012),bronze)
 _inlay(b,p.x,.828,.053,.021,.021,side,DARK)
 _inlay(b,p.x,.807,.053,.012,.023,side,DARK)
 Finish.mark(b,start,Finish.BRASS)
 if outer and side<0.:
  # The inside sliding bolt is parked clear of the strike.
  var bolt=Vector3(1.224,1.344,-.063)
  start=b.vertices.size()
  b.box(bolt+Z*.017,Vector3(.282,.086,.011),IRON)
  Finish.mark(b,start,Finish.IRON)
  start=b.vertices.size()
  b.rod(bolt-X*.127,bolt+X*.127,.014,BRASS,-1.,6)
  for x in [-.093,.094]:b.box(bolt+X*x,Vector3(.024,.047,.052),PATINA)
  b.box(bolt+X*.016-Z*.025-U*.021,Vector3(.019,.058,.052),BRASS)
  Finish.mark(b,start,Finish.BRASS)

# All of the joinery and hardware share the one moving surface. The
# village reuses one exterior mesh and one simpler partition mesh.
static func carve_door(b,outer,shades=[1.,.93,1.04,.91,1.09,.96]):
 var start=b.vertices.size()
 var tone=Color("774128") if outer else Color("956142")
 var center=WIDTH*.5
 b.box(X*center+U,Vector3(WIDTH-.018,1.942,.041),DARK)
 b.box(Vector3(.081,1.,0),Vector3(.146,1.944,.083),tone*shades[0])
 b.box(Vector3(1.288,1.,0),Vector3(.168,1.944,.083),tone*shades[1])
 Finish.mark(b,start,Finish.TEAK)
 for rail in [[.124,.192,2],[.912,.19,3],[1.901,.142,4]]:
  Finish.board(b,Vector3(.679,rail[0],0),Vector3(1.046,rail[1],.082),tone*shades[rail[2]])
 for opening in [[.518,.593],[1.418,.818]]:
  if outer:Finish.board(b,Vector3(.679,opening[0],0),Vector3(.102,opening[1],.081),tone*shades[5])
  for side in [-1.,1.]:
   for x in ([.391,.967] if outer else [.679]):
    _panel(b,x,opening[0],.47 if outer else 1.046,opening[1],side,tone*shades[2 if x<.65 else 5])
 for y in HINGES:
  b.rod(U*(y-.071),U*(y+.071),.022,IRON,-1.,7)
  b.rod(U*(y+.071),U*(y+.085),.023,PATINA,.016,6)
  for side in [-1.,1.]:
   start=b.vertices.size()
   b.box(Vector3(.072,y,.043*side),Vector3(.119,.062,.009),IRON)
   Finish.mark(b,start,Finish.IRON)
   for x in [.039,.102]:_inlay(b,x,y,.048,.013,.013,side,BRASS)
 for side in [-1.,1.]:
  _handle(b,side,outer)
  # Repeated contact wears the finish along the bottom rail and stile.
  for i in 6:
   var x=.256+i*.161
   _inlay(b,x,.045+(i%3)*.015,.0418,.04+.017*i,.007,side,tone.lightened(.146))
  for x in [.026,.139,1.214,1.356]:
   _inlay(b,x,.38+x*.61,.042,.005,.366+x*.235,side,tone.darkened(.2))

func _leaf(g,outer):
 if not leaves.has(outer):
  var b=Craft.new()
  carve_door(b,outer)
  var sample=b.flush(g)
  if g.get("architecture"):sample.mesh.surface_set_material(0,g.architecture)
  leaves[outer]=sample.mesh
  sample.free()
 var leaf=MeshInstance3D.new()
 leaf.mesh=leaves[outer]
 leaf.name="Panelled teak door"
 leaf.visibility_range_end=86.
 g.add_child(leaf)
 return leaf

func distant_door(g,frame):
 var door=_leaf(g,true)
 door.transform=frame.translated_local(Vector3(-WIDTH*.5,SILL,FRONT_Z))
 return door

func _door(g,h,at,angle,arc,label,opened):
 var leaf=_leaf(g,label=="front")
 var frame=h.frame*Transform3D(Basis(U,angle),at)
 var collider=block(g,Transform3D.IDENTITY,U,Vector3(WIDTH,2.,.086))
 var d={"leaf":leaf,"block":collider,"local":at,"frame":frame,"arc":arc,"name":label,
  "open":opened,"fraction":float(opened),"pivot":frame.translated_local(-X*WIDTH*.5)}
 h.doors.append(d)
 place(d)

static func place(d):
 var r=Basis(U,d.arc*smoothstep(0.,1.,d.fraction))
 d.leaf.transform=d.pivot*Transform3D(r,Vector3.ZERO)
 d.block.transform=d.leaf.transform.translated_local(X*WIDTH*.5+U*.99)

func furnish(g,h):
 var b=Craft.new()
 if h.player:preload("res://domestic_kitchen.gd").fittings(b,true)
 for side in [-1.,1.]:
  for span in [[-3.,SIDE_Z-.8],[SIDE_Z+.8,1.45]]:
   var p=Vector3(PART*side,1.61,(span[0]+span[1])*.5)
   var size=Vector3(.132,2.58,span[1]-span[0])
   b.box(p,size,LIME)
   b.box(p-U*.976,size*Vector3(1.1,.24,1.),h.trim)
   block(g,h.frame,p,size)
  b.box(Vector3(PART*side,2.63,SIDE_Z),Vector3(.142,.57,1.66),LIME)
  var doorway=Vector3(PART*side,SILL,SIDE_Z)
  jamb(b,doorway,PI*.5,-side)
  _door(g,h,doorway,PI*.5,-side*PI*.5,"kitchen" if h.k==side else "bedroom",true)
 if not h.player:
  _door(g,h,Vector3(0,SILL,FRONT_Z),0.,PI*.5,"front",false)
  var orient=h.frame*Transform3D(Basis.IDENTITY.scaled(Vector3(h.k,1.,1.)),Vector3.ZERO)
  var style=h.index%3
  if not furnishings.has(style):
   var set0=Craft.new()
   _interior(set0,style)
   var mesh=set0.flush(g)
   furnishings[style]=mesh.mesh
   mesh.free()
  var room=MeshInstance3D.new()
  g.add_child(room)
  room.name="Household furniture"
  room.mesh=furnishings[style]
  room.transform=orient
  room.visibility_range_end=31.
  block(g,orient,Vector3(-3.2,.57,-1.592),Vector3(1.226,.49,2.29))
  block(g,orient,Vector3(3.51,.673,-1.59),Vector3(.902,.684,2.46))
  block(g,orient,Vector3(0,.623,-2.575),Vector3(2.25,.55,.615))
  var lamp=OmniLight3D.new()
  lamp.name="Hall bulb"
  lamp.position=h.frame*Vector3(.03,2.31,-.43)
  lamp.light_color=Color("ffdb96")
  lamp.light_energy=1.04
  lamp.omni_range=4.68
  lamp.distance_fade_enabled=true
  lamp.distance_fade_begin=9.
  lamp.distance_fade_length=7.
  lamp.hide()
  g.add_child(lamp)
  h.lamp=lamp
  # The porcelain switch and surface conduit go up to the pendant.
  b.box(Vector3(1.08,1.62,1.38),Vector3(.209,.218,.078),TEAK)
  b.rod(Vector3(1.08,1.62,1.35),Vector3(1.08,1.62,1.292),.063,MILK)
  b.box(Vector3(1.08,1.62,1.278),Vector3(.024,.063,.033),DARK)
  b.rod(Vector3(1.08,1.62,1.38),Vector3(1.08,2.808,1.38),.014,DARK)
  b.rod(Vector3(.03,2.835,-.43),Vector3(.03,2.482,-.43),.012,DARK)
  b.rod(Vector3(.03,2.482,-.43),Vector3(.03,2.363,-.43),.044,LIME,.209)
  b.egg(Vector3(.03,2.318,-.43),Vector3(.06,.084,.06),MILK)
 # The player home has its own switches and pendant lights.
 var key="player" if h.player else h.trim.to_html()
 var partition
 if partitions.has(key):
  partition=MeshInstance3D.new()
  partition.mesh=partitions[key]
  g.add_child(partition)
 else:
  partition=b.flush(g)
  partitions[key]=partition.mesh
 partition.name="Kitchen and bedroom"
 partition.transform=h.frame
 partition.visibility_range_end=43.

static func _interior(b,style):
 var cloth=[Color("295c5c"),Color("7c3033"),Color("3d5574")][style]
 # Timber cot, coir mattress, cotton pillow and a striped folded sheet.
 var cot=Vector3(-3.2,.707,-1.592)
 b.box(cot,Vector3(1.23,.123,2.285),TEAK)
 for side in [-1,1]:
  for z in [-1.,1.]:b.box(cot+Vector3(.534*side,-.128,z),Vector3(.092,.49,.095),DARK)
 b.box(cot+U*.113,Vector3(1.18,.118,2.235),MILK)
 b.box(cot-Z*1.087+U*.146,Vector3(1.213,.419,.096),TEAK)
 b.egg(cot-Z*.778+U*.206,Vector3(.432,.093,.218),LIME)
 b.box(cot+Z*.651+U*.204,Vector3(1.194,.069,.712),cloth)
 for j in 4:b.box(cot+Z*(.418+j*.046)+U*.243,Vector3(1.198,.011,.019),COIR)
 preload("res://domestic_kitchen.gd").fittings(b,false)
 # The low arippa and an enamel pot sit beside a soot-darkened hearth.
 var stove=Vector3(3.51,.681,-1.59)
 b.box(stove,Vector3(.91,.662,2.47),CLAY)
 b.box(stove+U*.338,Vector3(.956,.061,2.48),IRON)
 for j in [-1,1]:
  var p=stove+Z*.489*j
  b.box(p-X*.458,Vector3(.04,.24,.311),DARK.darkened(.42))
  for k in [-1.,1.]:b.rod(p-X*.622+Z*k*.036-U*.066,p-X*.426+Z*k*.055-U*.052,.028,TEAK)
  p.y=1.072
  b.rod(p,p+U*.136,.14,IRON,.247,14)
  b.rod(p+U*.136,p+U*.24,.247,CLAY if j>0 else MILK,.22,14)
  b.rod(p+U*.24,p+U*.249,.229,BRASS,.229,14)
  b.rod(p+U*.249,p+U*.253,.202,Color("a45b23") if j>0 else LIME,.202,14)
  b.rod(p+U*.247,p+U*.43-X*.27,.012,COIR)
 for h in [1.735,2.161]:
  b.box(Vector3(3.823,h,-1.55),Vector3(.352,.047,2.59),TEAK)
  for i in 7:
   var jar=Vector3(3.784,h+.023,-2.53+i*.32)
   var height=.168+.032*((i+style)%4)
   b.rod(jar,jar+U*height,.091,[CLAY,BRASS,MILK,cloth][(i+style)%4],.089)
   b.rod(jar+U*height,jar+U*(height+.026),.106,DARK,.103)
 # Cane bench and woven reed mat. The timepieces mount independently of
 # the mirrored kitchen mesh so the dial and dates always read normally.
 b.box(Vector3(0,.77,-2.573),Vector3(2.24,.118,.61),TEAK)
 for x in [-.963,.963]:
  for z in [-2.747,-2.371]:b.box(Vector3(x,.552,z),Vector3(.083,.43,.081),DARK)
 for j in 7:b.box(Vector3(0.,.833,-2.817+.079*j),Vector3(2.16,.011,.039),COIR)
 b.box(Vector3(0,.358,-.96),Vector3(1.946,.008,1.775),COIR)
 for i in range(-8,9):b.box(Vector3(.106*i,.364,-.96),Vector3(.033,.003,1.735),cloth if absi(i)>6 else COIR.darkened(.115))
