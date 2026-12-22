extends RefCounted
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
 var trim=wall.darkened(.37)
 for side in [-1,1]:
  # Keep real openings through the plaster and grille. A waist-high
  # wall and bars occupy the same collision span as their wooden frames.
  var x=side*2.51
  for band in [[.716,.756],[2.681,.69]]:
   b.box(Vector3(x,band[0],1.51),Vector3(3.40,band[1],.19),wall)
  b.box(Vector3(x,.554,1.51),Vector3(3.40,.43,.20),trim)
  for s in [-1.,1.]:
   b.box(Vector3(x+s*1.21,1.72,1.51),Vector3(.99,1.26,.19),wall)
  window(b,Vector3(x,1.719,1.51),0.)
  b.box(Vector3(4.1*side,1.67,-.8),Vector3(.20,2.70,4.57),wall)
  b.box(Vector3(4.1*side,.553,-.8),Vector3(.22,.43,4.58),trim)
  var back=Vector3(2.72*side,1.722,-3.05)
  window(b,back,PI)
  for y in [.716,2.68]:b.box(Vector3(back.x,y,back.z),Vector3(1.48,.756 if y<1. else .69,.19),wall)
  b.box(Vector3(3.823*side,1.68,-3.05),Vector3(.75,2.7,.19),wall)
 b.box(Vector3(0.,1.68,-3.05),Vector3(3.98,2.7,.19),wall)
 b.box(Vector3(0.,2.69,1.51),Vector3(1.63,.68,.2),wall)
 b.box(U*.342-Z*.75,Vector3(8.,.014,4.39),Color("814334"))
 for j in 7:b.box(Vector3(0,2.788,.97-j*.58),Vector3(8.14,.135,.106),TEAK)
 jamb(b,Vector3(0,SILL,FRONT_Z),0.)

static func window(b,p,angle):
 var r=Basis(U,angle)
 for side in [-1.,1.]:
  b.box(p+r.x*.74*side,Vector3(.089,1.27,.215),TEAK,r)
  b.box(p+U*.627*side,Vector3(1.69,.092,.32),TEAK,r)
  for j in 3:b.box(p+r.x*(.112+.224*j)*side,Vector3(.029,1.24,.038),IRON,r)
  # Open timber shutters folded flat against the exterior.
  var q=p+r.x*side*1.142+r.z*.14
  b.box(q,Vector3(.651,1.24,.058),TEAK,r)
  for y in [-.449,.449]:b.box(q+U*y+r.z*.046,Vector3(.628,.088,.032),DARK,r)
  for j in [-1,0,1]:b.box(q+r.x*j*.168+r.z*.032,Vector3(.012,1.23,.009),DARK,r)

static func jamb(b,p,angle):
 var r=Basis(U,angle)
 for side in [-1.,1.]:
  b.box(p+r.x*.754*side+U,Vector3(.123,2.04,.244),TEAK,r)
  for face in [-1,1]:
   b.box(p+r.x*.765*side+r.z*.121*face+U,Vector3(.088,2.05,.036),DARK,r)
 b.box(p+U*2.051,Vector3(1.793,.132,.29),TEAK,r)
 b.box(p+U*2.149,Vector3(1.863,.064,.32),DARK,r)
 b.box(p+U*.016,Vector3(1.51,.026,.206),COIR,r)

func _leaf(g,outer):
 if not leaves.has(outer):
  var b=Craft.new()
  var tone=TEAK if outer else Color("895334")
  b.box(X*.69+U*.99,Vector3(1.37,1.98,.058),tone.darkened(.24))
  for x in [.082,.69,1.298]:
   b.box(Vector3(x,.986,0),Vector3(.121,1.968,.098),tone)
  for y in [.099,.835,1.89]:b.box(Vector3(.69,y,0),Vector3(1.36,.156,.101),tone)
  for x in [.385,.995]:
   for y in [.469,1.364]:
    var h=.503 if y<1. else .82
    b.box(Vector3(x,y,0),Vector3(.412,h,.075),tone)
    b.box(Vector3(x,y,0),Vector3(.35,h-.08,.089),tone.lightened(.066))
  for y in [.28,1.65]:b.rod(U*y,U*(y+.188),.031,BRASS)
  for k in [-1.,1.]:
   var latch=Vector3(1.234,.96,k*.066)
   b.box(latch,Vector3(.075,.25,.038),BRASS)
   b.rod(latch,latch+Z*k*.055,.023,BRASS)
   b.rod(latch+Z*k*.055,latch+Z*k*.055-X*.131,.021,BRASS)
  var sample=b.flush(g)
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
 for side in [-1.,1.]:
  for span in [[-3.,SIDE_Z-.8],[SIDE_Z+.8,1.45]]:
   var p=Vector3(PART*side,1.61,(span[0]+span[1])*.5)
   var size=Vector3(.132,2.58,span[1]-span[0])
   b.box(p,size,LIME)
   b.box(p-U*.976,size*Vector3(1.1,.24,1.),h.trim)
   block(g,h.frame,p,size)
  b.box(Vector3(PART*side,2.63,SIDE_Z),Vector3(.142,.57,1.66),LIME)
  var doorway=Vector3(PART*side,SILL,SIDE_Z)
  jamb(b,doorway,PI*.5)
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
 # Cane bench, woven reed mat, wall calendar and carved pendulum clock.
 b.box(Vector3(0,.77,-2.573),Vector3(2.24,.118,.61),TEAK)
 for x in [-.963,.963]:
  for z in [-2.747,-2.371]:b.box(Vector3(x,.552,z),Vector3(.083,.43,.081),DARK)
 for j in 7:b.box(Vector3(0.,.833,-2.817+.079*j),Vector3(2.16,.011,.039),COIR)
 b.box(Vector3(0,.358,-.96),Vector3(1.946,.008,1.775),COIR)
 for i in range(-8,9):b.box(Vector3(.106*i,.364,-.96),Vector3(.033,.003,1.735),cloth if absi(i)>6 else COIR.darkened(.115))
 b.box(Vector3(-.845,1.81,-2.931),Vector3(.556,.724,.016),MILK)
 b.box(Vector3(-.845,2.05,-2.916),Vector3(.545,.214,.018),cloth)
 for j in 5:
  for k in 7:b.box(Vector3(-1.064+k*.075,1.864-j*.069,-2.918),Vector3(.035,.029,.012),CLAY if k==0 else IRON)
 b.box(Vector3(.36,2.,-2.87),Vector3(.434,.776,.12),TEAK)
 var clock=Vector3(.36,2.126,-2.797)
 b.rod(clock,clock+Z*.02,.182,LIME,.18,16)
 for dir in [U*.14,(X+U)*.069]:b.rod(clock+Z*.026,clock+Z*.026+dir,.011,DARK)
 b.rod(clock-U*.144,clock-U*.376,.009,BRASS)
 b.egg(clock-U*.389,Vector3(.065,.065,.024),BRASS)
