extends RefCounted

const Rooms=preload("res://campus_rooms.gd")
const Hours=preload("res://school_hours.gd")
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const MAST=Vector3(-24.,.44,-32.7)
const GATE=Vector3(-7.6,.44,-42.65)
const OFFICE_STEPS=Vector3(-8.82,.44,-40.46)
const LIME=Color("dfceac")
const LATERITE=Color("8b4834")
const CAP=Color("a54f35")
const TEAL=Color("235c53")
const IVORY=Color("fff2ce")
const GOLD=Color("ddaa46")
var raised=false
var pennant:MeshInstance3D
var last_bell=-1
var lift=0.

func build(g):
 var root=Node3D.new()
 root.name="Kadavu school • compound"
 g.add_child(root)
 var b=Craft.new()
 # Include the office in the compound. Keep a second entrance at the
 # existing street steps so visitors can deliver letters directly.
 var frontage=-6.92
 var pier=Vector3(frontage,.44,-37.57)
 _wall(g,b,GATE+Z*1.86,Vector3(frontage,.44,GATE.z+1.86))
 _wall(g,b,Vector3(frontage,.44,GATE.z+1.86),pier)
 b.box(pier+U*.335,Vector3(.318,1.426,.318),LIME*.93)
 b.box(pier+U*1.013,Vector3(.377,.108,.377),CAP)
 _office_link(g,root,b)
 var run=[
  Vector3(frontage,.44,-34.43),Vector3(frontage,.44,-30.35),
  Vector3(-50.45,.44,-30.35),Vector3(-50.45,.44,-79.5),
  Vector3(-17.5,.44,-79.5),Vector3(-17.5,.44,-77.7)]
 for i in range(1,run.size()):_wall(g,b,run[i-1],run[i])
 # The pitch's bamboo rail continues along the bus bay between these
 # runs. Keep the gap north of the wing clear for the sports groups.
 var corner=Vector3(-17.5,.44,-56.2)
 _wall(g,b,corner-Z*2.9,corner)
 _wall(g,b,corner,Vector3(GATE.x,.44,corner.z))
 _wall(g,b,Vector3(GATE.x,.44,corner.z),GATE-Z*1.86)
 _gate(g,root,b)
 _mast(g,root,b)
 var stone=b.flush(root)
 stone.material_override=g.plaster
 stone.visibility_range_end=128.
 _schedule(g)
 lift=1. if raised else 0.
 _hoist()

static func _office_link(g,root,b):
 # The north end of the veranda meets the same walking surface as the
 # school lane. Repeat the village staircase for foot planting and ramp.
 var lip=X*.549
 var top=OFFICE_STEPS+U*g.verandas.TOP
 var toe=OFFICE_STEPS-Z*g.verandas.EXTENT
 g.verandas.add(OFFICE_STEPS,Basis(U,PI),lip.x)
 g.slope_piece(toe-lip,toe+lip,top+lip,top-lip)
 for i in 3:
  var rise=g.verandas.height(i)
  var at=toe+Z*((i+.5)*g.verandas.RUN)
  b.box(at+U*(rise*.5),Vector3(1.12,rise,g.verandas.RUN+.006),LATERITE)
  b.box(at+U*(rise-.022)-Z*.14,Vector3(1.12,.043,.043),LIME*.91)
 var span=toe.z-GATE.z
 var path=toe-Z*span*.5
 b.box(path,Vector3(1.198,.032,span+.021),Color("bd8454"))
 for i in 5:
  b.box(toe-Z*(.5+i)*span*.2+U*.015,Vector3(1.11,.012,span*.2-.024),LATERITE.lightened(.29))
 # A second, smaller wooden plate faces the school courtyard.
 var plate=Vector3(-11.821,3.0,-40.424)
 b.box(plate,Vector3(2.488,.514,.08),Rooms.TEAK)
 b.box(plate-Z*.049,Vector3(2.414,.447,.035),TEAL)
 Rooms._sign(root,plate-Z*.077,"സ്കൂൾ ഓഫീസ്",2.192,.00556,IVORY,"ml").rotation.y=PI

static func _wall(g,b,a:Vector3,d:Vector3):
 var mid=(a+d)*.5
 var length=(a-d).abs()
 var thick=Vector3(.212,0.,.212)
 var size=length+thick
 # Deeper footings at the paddy edge follow the drop outside the lawn.
 g.solid(mid.x,mid.z,size.x,size.z,1.57,-.14)
 b.box(mid-U*.17,length+thick+U*.82,LATERITE*.81)
 b.box(mid+U*.568,length+thick*.9+U*.666,LIME)
 b.box(mid+U*.85,length+thick*.93+U*.09,TEAL)
 b.box(mid+U*.934,length+thick*1.19+U*.076,CAP)
 var sections=ceili(a.distance_to(d)/3.42)
 for j in sections:
  var p=a.lerp(d,float(j)/sections)
  b.box(p+U*.335,Vector3(.318,1.426,.318),LIME*.93)
  b.box(p+U*.134,Vector3(.337,.277,.337),LATERITE)
  b.box(p+U*1.013,Vector3(.377,.108,.377),CAP)

static func _gate(g,root,b):
 for side in [-1.,1.]:
  var p=GATE+Z*side*1.86
  g.solid(p.x,p.z,.49,.49,3.46,.36)
  b.box(p+U*1.598,Vector3(.412,3.32,.412),LIME)
  b.box(p+U*.342,Vector3(.475,.723,.475),TEAL)
  for h in [.718,2.569,3.282]:b.box(p+U*h,Vector3(.496,.098,.496),LATERITE)
  # Dark painted cast-iron leaves folded back along the roadside.
  var rail=p+X*.162+Z*side*.96
  for h in [.335,1.378]:b.box(rail+U*h,Vector3(.068,.079,1.848),Rooms.IRON)
  for j in range(-5,6):
   var bar=rail+Z*j*.177
   b.box(bar+U*.831,Vector3(.038,1.38,.038),Rooms.IRON)
   b.rod(bar+U*1.52,bar+U*1.628,.04,GOLD,.001,4)
 var lintel=GATE+U*2.963
 g.solid(lintel.x,lintel.z,.43,4.1,.685,lintel.y-.342)
 b.box(lintel,Vector3(.437,.69,4.158),TEAL)
 b.box(lintel+U*.359,Vector3(.541,.084,4.282),CAP)
 for side in [-1.,1.]:
  var face=lintel+X*side*.234
  Rooms._sign(root,face+U*.086,"കടവ് വിദ്യാലയം",3.516,.00645,IVORY,"ml").rotation.y=side*PI*.5
  Rooms._sign(root,face-U*.167,"KADAVU PRIMARY SCHOOL",3.498,.0032,GOLD).rotation.y=side*PI*.5

func _mast(g,root,b):
 # Red-oxide stepped base, a painted steel pole, cleat, pulley and rope.
 g.solid(MAST.x,MAST.z,1.332,1.332,.406,.43)
 g.solid(MAST.x,MAST.z,.166,.166,6.67,.44)
 for i in 3:
  var w=1.332-i*.281
  b.box(MAST+U*(.063+.132*i),Vector3(w,.132,w),LATERITE if i!=1 else LIME)
 b.rod(MAST+U*.395,MAST+U*.641,.204,TEAL,.159,10)
 b.rod(MAST+U*.641,MAST+U*6.64,.075,LIME,.042,10)
 b.egg(MAST+U*6.712,Vector3.ONE*.098,GOLD,9,5)
 b.rod(MAST+U*6.51,MAST+U*6.51+X*.179,.039,TEAL)
 b.rod(MAST+U*1.345,MAST+U*1.345+X*.174,.032,TEAL)
 for dx in [.092,.149]:
  b.rod(MAST+U*1.344+X*dx,MAST+U*6.51+X*dx,.009,IVORY,-1.,5)
 for i in 4:
  b.ring(MAST+U*(1.267+i*.036),X,Z,.126,.013,IVORY,10)
 # An open book on the school's own green and gold pennant. Model the
 # forked tail and embroidered border so it reads from both directions.
 var cloth=Craft.new()
 var edge=[Vector3(0.,.362,0.),Vector3(1.364,.362,0.),Vector3(1.075,0.,0.),
  Vector3(1.364,-.362,0.),Vector3(0.,-.362,0.)]
 var centre=X*.585
 for i in edge.size():
  var a=edge[i]
  var d=edge[(i+1)%edge.size()]
  var inner_a=a.lerp(centre,.056)
  var inner_d=d.lerp(centre,.056)
  cloth.face(a,d,inner_d,inner_a,GOLD)
  cloth.face(inner_a,inner_d,centre,centre,TEAL)
 for side in [-1.,1.]:
  for direction in [-1.,1.]:
   var spine=X*.492+Z*direction*.005
   var page=spine+X*side*.195+U*.056
   cloth.face(spine+U*.069,page+U*.076,page-U*.129,spine-U*.166,IVORY)
  cloth.ring(U*.313*side-X*.028,X,U,.033,.009,GOLD,7)
 pennant=cloth.flush(root)
 pennant.name="Kadavu • book pennant"
 pennant.visibility_range_end=106.
 var fabric=ShaderMaterial.new()
 fabric.shader=Shader.new()
 fabric.shader.code="""shader_type spatial;
render_mode cull_disabled;
void vertex(){
 float free_edge = max(0., VERTEX.x);
 VERTEX.z += free_edge*(.094*sin(4.7*TIME-5.*free_edge)+.037*sin(6.8*TIME-8.*free_edge+VERTEX.y));
 VERTEX.y -= free_edge*(.066+.024*cos(4.7*TIME-5.*free_edge));
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.95;
}"""
 pennant.material_override=fabric

func _schedule(g):
 # An interaction can change the hoist between the two daily bells.
 var phase=(1 if g.mins>=540. else 0)+(1 if g.mins>=Hours.LAST_GAME else 0)
 var bell=g.day*3+phase
 if bell==last_bell:return
 last_bell=bell
 raised=phase==1 and Hours.weekday(g.day)

func _hoist():
 pennant.position=MAST+X*.178+U*lerpf(1.887,6.104,lift)
 pennant.visible=lift>0.

func tick(g,dt):
 _schedule(g)
 var next=move_toward(lift,1. if raised else 0.,dt*.39)
 if next==lift:return
 lift=next
 _hoist()
