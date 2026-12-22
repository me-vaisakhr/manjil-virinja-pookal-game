extends RefCounted
# One temporary, open-sided structure. Guests walk down both sides of
# the flower carpet. The bamboo supports and backdrop sit on the perimeter.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const CANE=Color("a4773d")
const COIR=Color("604229")
const CREAM=Color("ffefc8")
const GOLD=Color("ebb649")
const RED=Color("a32427")
const GREEN=Color("1e6145")
const BLOOM=Color("ff9730")
const YELLOW=Color("ffcf34")
const PETAL=Color("fff8cd")
const CENTRE=Vector3(0.,.032,1.8)
const POST=4.7
const RINGS=[[RED,YELLOW,BLOOM,PETAL],[GREEN,RED,YELLOW,RED,PETAL],[BLOOM,YELLOW,GREEN,PETAL,RED]]

var root:Node3D
var posts:StaticBody3D
var canopy:StaticBody3D
var bulb_material:StandardMaterial3D
var light:OmniLight3D
var decor={}
var carpet=[]
var current=[]

func build(_g,parent:Node3D)->Node3D:
 if is_instance_valid(root):return root
 root=Node3D.new()
 root.name="Palm and bamboo pandal"
 parent.add_child(root)
 posts=StaticBody3D.new()
 canopy=StaticBody3D.new()
 for body in [posts,canopy]:
  body.collision_mask=0
  root.add_child(body)
 root.visibility_changed.connect(_visibility)
 _visibility()
 var b=Craft.new()
 for s in [-1.,1.]:
  for z in [-3.7,0.,3.65]:
   var base=Vector3(s*POST,0.,z)
   var width=.42 if z>3. else .24
   _collision(posts,base+U*1.61,Vector3(width,3.22,width))
   b.rod(base-U*.09,base+U*3.35,.088,CANE,.063,8)
   for h in [.25,.81,1.47,2.09,2.68,3.16]:
    b.rod(base+U*h,base+U*(h+.044),.093 if h<2.7 else .10,COIR,-1,6)
   if z>3.:_plantain(b,base,s)
  b.rod(Vector3(s*POST,3.2,-3.91),Vector3(s*POST,3.2,3.91),.074,CANE)
  b.rod(Vector3(-4.91,3.22,s*3.69),Vector3(4.91,3.22,s*3.69),.081,CANE)
  for x in [-POST,0.,POST]:
   b.rod(Vector3(x,3.19,3.78*s),Vector3(x,4.03,0.),.066,CANE)
  for z in [-3.7,3.65]:
   b.rod(Vector3(s*POST,2.69,z),Vector3(s*(POST-.69),3.22,z),.046,CANE)
 b.rod(Vector3(-4.96,4.03,0.),Vector3(4.96,4.03,0.),.077,CANE)
 _collision(posts,Vector3(0.,1.56,-3.7),Vector3(9.4,3.12,.19))
 _collision(canopy,Vector3(0.,3.36,0.),Vector3(9.98,.39,7.94))
 _canvas(b)
 _mat(b)
 _toran(b)
 b.flush(root).name="Cane frame and woven mats"
 for kind in ["fair","wedding"]:
  _backdrop(b,kind=="wedding")
  decor[kind]=b.flush(root)
  decor[kind].name=kind.capitalize()+" hangings"
 _flowers(b)
 _lamps()
 current=[]
 show_stage("fair","prepare",0,false)
 return root

func _visibility():
 var visible=root.is_visible_in_tree()
 posts.collision_layer=4 if visible else 0
 canopy.collision_layer=32 if visible else 0

func _collision(body,p,size):
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=size
 shape.position=p
 body.add_child(shape)

func show_stage(kind:String,stage:String,petals:int,night:bool):
 if current.size() and current[0]==kind and current[1]==stage and current[2]==petals and current[3]==night:return
 current=[kind,stage,petals,night]
 for key in decor:decor[key].visible=kind==key
 for j in carpet.size():carpet[j].visible=j<petals
 bulb_material.emission_enabled=night
 light.visible=night
 light.light_energy=1.45 if stage in ["main","meal"] else .85

func _canvas(b):
 # Ivory cloth is tensioned along the ridge. Each bay dips between ropes.
 for side in [-1.,1.]:
  for i in 40:
   var x=-5.+.25*i
   var col=CREAM if i%4!=0 else Color("d8b878")
   var start=Vector3(x,4.14-.065*sin(PI*(i%4)/4.),0.)
   var end=Vector3(x+.25,4.14-.065*sin(PI*((i+1)%4)/4.),0.)
   var run=Vector3(0.,-.82,4.*side)
   b.face(start,end,end+run,start+run,col.darkened(.033*(i%4)))
   for z in [.84,.91]:
    var edge=run*z+U*.006
    b.face(start+edge,end+edge,end+edge+run*.019,start+edge+run*.019,RED if z<.9 else GOLD)
   var hem=start+run
   var next=end+run
   var a=hem-U*(.14+.118*sin(PI*(i%4)/4.))
   var c=next-U*(.14+.118*sin(PI*((i+1)%4)/4.))
   b.face(hem,next,c,a,RED)
   b.face(a,c,c-U*.032,a-U*.032,GOLD)

func _mat(b):
 # Spliced reed strips with contrasting bound edges and thin woven bands.
 for i in 28:
  var color=Color("d5a365").darkened((i%3)*.025)
  if i in [0,2,25,27]:color=RED
  elif i in [1,26]:color=GOLD
  var p=Vector3(-3.36,.021,-2.94+i*.104)
  b.face(p,p+Z*.104,p+Z*.104+X*6.72,p+X*6.72,color)
 for side in [-1.,1.]:
  for j in 3:
   var p=Vector3(side*(3.34-.034*j),.025,-2.94)
   b.face(p,p+Z*2.912,p+Z*2.912+X*.024,p+X*.024,RED if j!=1 else GOLD)
 # The preparation crew marks the design in chalk before petals are laid.
 for r in [.25,.60,.96]:
  for i in 40:
   var a=_radial(i*TAU/40.)
   var c=_radial((i+1)*TAU/40.)
   b.face(CENTRE+a*r,CENTRE+a*(r+.015),CENTRE+c*(r+.015),CENTRE+c*r,CREAM)

func _plantain(b,base,s):
 var p=base+Z*.142
 b.rod(p,p+U*2.14,.103,Color("69823c"),.06,7)
 for y in [.26,1.49]:b.rod(p+U*y,p+U*(y+.052),.107,COIR,-1.,6)
 for j in 5:
  var dir=Vector3(-s*cos(1.34*j),0.,sin(1.34*j))
  var across=dir.cross(U)
  var color=Color("4c973d").darkened(.086*j)
  var prev=[]
  for i in 8:
   var u=i/7.
   var mid=p+U*(2.03+u*(1.91-.13*j)-u*u*(1.62-.08*j))+dir*u*(.77+.12*j)
   var width=.19*pow(sin(PI*.985*u),.47)
   var wing=across*width
   var row=[mid-wing-U*width*.49,mid,mid+wing-U*width*.37]
   if i:
    b.face(prev[0],prev[1],row[1],row[0],color.lightened(.1))
    b.face(prev[1],prev[2],row[2],row[1],color)
    b.face(prev[1],prev[1]+across*.013+U*.006,row[1]+across*.013+U*.006,row[1],Color("aabd52"))
   prev=row
 var point=p-X*s*.282+U*1.88
 b.rod(p+U*2.07,point,.04,Color("acb342"))
 for row in 4:
  for j in 7:
   var v=_radial(j*TAU/7.)*(.139-row*.014)
   var a=point-U*row*.072
   b.rod(a,a+v+U*.078,.032,Color("9eb53b"),.018,5)
 b.egg(point-U*.348,Vector3(.061,.123,.062),Color("8f3343"),6,4)

func _toran(b):
 # Pulled-down scallops of loose marigolds and folded leaf tips.
 for i in 96:
  var t=i/96.
  var v=(i%24)/24.
  var p=Vector3(-4.66+t*9.32,3.135-.38*4.*v*(1.-v),3.807)
  var tint=PETAL if i%12 in [0,1] else (YELLOW if i%2 else BLOOM)
  b.egg(p,Vector3(.067,.062,.058),tint,5,3)
  if i%2==1:
   var tip=p-U*(.22+.03*sin(i))+Z*.032
   b.face(p,p+X*.071,tip,tip,Color("568748"))
   b.face(p-X*.071,p,tip,tip,Color("2e6b39"))

static func _radial(a):
 return Vector3(cos(a),0.,-sin(a))

func _backdrop(b,wedding):
 var color=Color("962735") if wedding else GREEN
 for i in 60:
  var p=Vector3(-4.7+i*9.4/60.,.029,-3.68+.064*(i%2))
  var q=p+Vector3(9.4/60.,0.,.064 if i%2==0 else -.064)
  var fabric=color if i<10 or i>=50 else (CREAM if wedding else Color("d1a14e"))
  b.face(p,q,q+U*3.14,p+U*3.14,fabric.darkened(.123*(i%2)))
  for y in [.17,.28,2.85]:
   var a=p+U*y+Z*.012
   var d=q+U*y+Z*.012
   b.face(a,d,d+U*.04,a+U*.04,GOLD if wedding else color)
 for i in 17:
  var p=Vector3((i-8)*.54,3.09,-3.51)
  if wedding:
   var height=1.46-.7*cos(i*.91)
   for j in 8:
    var a=p-U*height*j/8.
    b.rod(a,a-U*height/8.,.039,RED if j%4==2 else YELLOW,-1,5)
   b.egg(p-U*height,Vector3(.073,.102,.073),RED,6,3)
  else:
   var point=p-U*(.61-.16*cos(i*2.))
   b.face(p-X*.247,p+X*.247,point,point,[RED,CREAM,GREEN][i%3])
 # Eight-petal applique above the performers.
 var centre=Vector3(0.,2.17,-3.382)
 b.rod(centre-Z*.026,centre+U*1.036-Z*.026,.01,COIR,-1.,4)
 for i in 8:
  var axis=Basis(Z,i*PI*.25)
  var a=centre+axis.y*.28
  b.face(centre,a+axis.x*.145,centre+axis.y*.49,a-axis.x*.145,color)
 b.rod(centre-Z*.01,centre+Z*.02,.146,GOLD,-1,16)
 b.rod(centre+Z*.02,centre+Z*.046,.111,RED,-1,16)

func _flowers(b):
 # Three independent batches build outwards. A peak every eighth of a
 # revolution forms the paired pointed petals inside the final border.
 for step in 3:
  var count=[48,96,144][step]
  for i in count:
   var a=i*TAU/count
   var c=(i+1)*TAU/count
   var left=_bands(step,a)
   var right=_bands(step,c)
   for j in left.size()-1:
    var tone=RINGS[step][j]
    var p=CENTRE+U*.011
    b.face(p+_radial(a)*left[j],p+_radial(a)*left[j+1],p+_radial(c)*right[j+1],p+_radial(c)*right[j],tone.darkened(.05*(i%3)))
  var layer=b.flush(root)
  layer.name="Petal ring "+str(step+1)
  layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  carpet.append(layer)

func _bands(step,a):
 var tip=absf(sin(4.*a))
 match step:
  0:return [0.,.065,.115,.21-.064*tip,.268]
  1:return [.268,.30,.35+.174*tip,.39+.18*tip,.42+.17*tip,.622]
  _:return [.622,.651,.705,.75+.112*absf(sin(12.*a)),.892,.982]

func _lamps():
 var b=Craft.new()
 for side in [-1.,1.]:
  for i in 16:
   var t=i/16.
   var p=Vector3(side*4.4,3.12-.29*sin(PI*t),-3.62+7.24*t)
   var end=p-U*.096
   b.rod(p,end,.021,COIR,-1.,4)
   b.rod(p,Vector3(p.x,3.12-.29*sin(PI*(t+.0625)),p.z+.4525),.009,COIR,-1.,4)
 b.flush(root).name="Lamp cords"
 for side in [-1.,1.]:
  for i in 16:
   var p=Vector3(side*4.4,3.024-.29*sin(PI*i/16.),-3.62+i*.4525)
   b.egg(p,Vector3(.044,.063,.044),CREAM,5,3)
 var bulbs=b.flush(root)
 bulbs.name="Strung lamps"
 bulbs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 bulb_material=StandardMaterial3D.new()
 bulb_material.albedo_color=CREAM
 bulb_material.emission=Color("ffd18a")
 bulb_material.emission_energy_multiplier=2.2
 bulbs.material_override=bulb_material
 light=OmniLight3D.new()
 root.add_child(light)
 light.position=Vector3(0.,2.84,.15)
 light.omni_range=7.85
 light.light_color=Color("ffda99")
 light.distance_fade_enabled=true
 light.distance_fade_begin=23.
 light.distance_fade_length=11.
