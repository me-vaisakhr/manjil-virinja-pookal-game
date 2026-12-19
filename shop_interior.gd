extends RefCounted
# All joinery, contact points and blockers are laid out in metres relative
# to the same finished floor. In shop coordinates, +Z points out to the road.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const ROSE=Color("683923")
const WALNUT=Color("4c2a20")
const HONEY=Color("ad6b38")
const OAK=Color("89512d")
const EDGE=Color("ce9659")
const IVORY=Color("f4e2b9")
const BRASS=Color("c79342")
const TIN=Color("b9c1bd")
const IRON=Color("393e38")
const MAROON=Color("802d20")
const GREEN=Color("1d544a")
const INK=Color("172c28")
const FLOOR=.34
const TABLE=.76
const BENCH=.445
const COUNTER=.86
var world
var R:Basis
var base:Vector3
var shell:Node3D
var shopfront:Node3D
var info={}
var c=Craft.new()
var metal=Craft.new()
var menu_font

func spot(u,v,h=0.):
 return base+R*Vector3(u,h,v)

func block(u,v,w,d,h):
 var p=spot(u,v)
 var side=absf(R.z.x)>.5
 world.solid(p.x,p.z,d if side else w,w if side else d,h,p.y)

func build(g,room):
 world=g
 R=room.rot
 base=room.center+U*FLOOR
 shell=Node3D.new()
 shell.name="Chayakada"
 shell.transform=Transform3D(R,base)
 g.add_child(shell)
 shopfront=Node3D.new()
 shopfront.name="CounterStock"
 shell.add_child(shopfront)
 room.produce=shopfront
 info={"center":room.center,"rot":R,"kitchen":spot(3.09,-1.7),"kitchenTop":spot(3.60,-1.70,.855),
  "seats":[],"displays":[],"customer_route":[]}
 var yaw=atan2(R.z.x,R.z.z)
 for u in [.48,-1.75]:
  info.seats.append({"pos":spot(u,-.13),"seatTop":spot(u,-.13,BENCH),"yaw":yaw,
   "plate":spot(u,-.56,TABLE),"approach":spot(u,.78),"sideApproach":spot(u+.55,.78),
   "side":spot(u+.55,-.13),"serve":spot(u+.55,-.56),"serveYaw":yaw+PI*.5})
 for v in [4.50,4.35,4.04,3.73,3.40,2.53,1.48,.78]:
  info.customer_route.append(spot(2.81,v,-FLOOR*clampf((v-3.4)/.95,0.,1.)))
 info.customer_route.append(info.seats[1].sideApproach)
 world.interiors["Tea table"]=info.seats[0].approach
 world.interiors["Kettle"]=info.kitchen
 _furniture(room)
 _stock()
 _kitchen()
 info.period=preload("res://tea_house.gd").new()
 info.period.build(self)
 _finish(room)
 return info

func _furniture(room):
 for u in [.48,-1.75]:
  block(u-.47,-.6875,1.34,.615,TABLE)
  block(u-.47,-.13,1.34,.36,BENCH)
  _table(u-.47)
 # Narrow aisle behind the counter. Keep the stairs, pillars and serving
 # route distinct. A continuous slab covers the three front risers.
 block(-1.57,3.16,4.53,.77,COUNTER)
 block(-1.87,1.80,3.60,.40,1.87)
 block(3.745,-1.53,.55,2.55,.855)
 block(1.13,-2.62,2.84,.55,.86)
 _room(room)
 _counter()

func _stock():
 var goods=load("res://refreshments.gd").new()
 for inside in [true,false]:
  var owner=shell if inside else shopfront
  var v=-2.48 if inside else 3.18
  var row=[.12,.71,1.34] if inside else [-1.18,-2.22,-2.93]
  for i in 4:
   var id=["biscuit","murukku","unda","banana"][i]
   var fruit=i==3
   var u=(2.15 if inside else -3.61) if fruit else row[i]
   var item=goods.bunch(owner) if fruit else goods.jar(owner,id)
   item.position=Vector3(u,(2.09 if inside else 1.89) if fruit else COUNTER,v)
   var h=item.position.y+(-.42 if fruit else .16)
   info.displays.append({"id":id,"node":item,"inside":inside,"pos":spot(u,v,h),
      "approach":spot(u,-1.91 if inside else 3.91,0. if inside else -.34)})
   if fruit:
    var high=Vector3(u,2.49,v)
    c.rod(item.position,high,.009,Color("9e774b"))
    metal.ring(high-U*.038,X,U,.034,.006,IRON,12)
    c.box(high,Vector3(.128,.12,.47),ROSE)
   else:
    var pos=Vector3(u,COUNTER-.067,-2.336 if inside else 3.56)
    c.box(pos,Vector3(.38,.108,.014),IVORY)
    _label(pos+Z*.01,["ബിസ്കറ്റ്","മുറുക്ക്","ഉണ്ട"][i],["Biscuit","Murukku","Unda"][i],.00098,INK)

func _finish(room):
 metal.material.metallic=.39
 metal.material.roughness=.31
 metal.anatomical=true
 var steel=metal.flush(shell)
 steel.visibility_range_end=28.
 var woodwork=c.flush(shell)
 woodwork.material_override=world.plaster
 woodwork.visibility_range_end=67.
 room.room_lamp.light_energy=1.06
 room.room_lamp.omni_range=5.7

func _label(pt,ml,eng,size,tint,angle=0.):
 if not menu_font:
  # The sign face covers Malayalam and digits. Mixed-script menu
  # rows also use punctuation such as a centred bullet and en dash.
  menu_font=preload("res://fonts/board.tres").duplicate()
  menu_font.fallbacks=[ThemeDB.fallback_font]
 var has_ml=menu_font.has_char(0x0d15)
 var label=world.text3(shell,pt,ml if has_ml else eng,size,angle,tint)
 if has_ml:label.font=menu_font
 label.outline_size=0
 label.visibility_range_end=14.
 label.shaded=true
 return label

func _table(u):
 # Edges are rounded with beading. Legs are offset under the top so a
 # diner has knee room. The worn bench is built from two boards.
 for bench in [false,true]:
  var z=-.13 if bench else -.6875
  var top=BENCH if bench else TABLE
  var depth=.36 if bench else .615
  var n=2 if bench else 4
  var wood=OAK if bench else HONEY
  for i in n:
   var at=Vector3(u,top-.026,z+((i+.5)/n-.5)*depth)
   c.box(at,Vector3(1.34,.052,depth/n-.002),wood*(1.-.047*(i%3)))
   for h in [-1,1]:
    var nail=at+X*.61*h+U*.026
    metal.rod(nail,nail+U*.001,.0045,IRON)
  for end in [-1,1]:
   # Mortised trestles keep over 30 cm clear to each side of the
   # occupied knee and calf. The shared water jug sits on the other end.
   var post=Vector3(u+end*.128,0,z)
   for side in [-1,1]:
    var foot=post+Z*side*(depth*.5-.065)
    c.box(foot+U*(top-.05)*.5,Vector3(.064,top-.05,.064),ROSE)
    c.box(foot+U*.028,Vector3(.069,.056,.069),WALNUT)
   c.box(post+U*(top-.089),Vector3(.06,.08,depth-.06),ROSE)
   c.box(post+U*.139,Vector3(.042,.061,depth-.1),ROSE)
   c.box(post+U*.040,Vector3(.134,.076,depth-.026),ROSE)
   var end0=post+U*(top-.075)+X*.292*end
   var start=post+U*(top-.268)
   c.rod(start,end0,.026,OAK,-1,6)
   var edge=Vector3(u,top-.025,z+end*(depth*.5-.008))
   c.box(edge,Vector3(1.335,.037,.018),OAK)
   c.box(edge+U*.018,Vector3(1.336,.006,.02),EDGE)
   c.box(edge-U*.041-Z*end*.044,Vector3(1.182,.034,.033),ROSE)
 # Shared brass water jug, two tumblers and a little pickle pot.
 var p=Vector3(u-.47,TABLE,-.835)
 metal.rod(p,p+U*.13,.057,BRASS,.063,20)
 metal.rod(p+U*.13,p+U*.16,.063,BRASS,.043,20)
 metal.rod(p+U*.16,p+U*.188,.043,BRASS,.049,20)
 metal.ring(p+U*.189,X,Z,.049,.003,TIN,22)
 metal.rod(p+U*.188,p+U*.189,.044,INK,-1,20)
 metal.ring(p+X*.063+U*.117,X,U,.045,.005,BRASS,16)
 for i in 2:
  var q=p+Z*(.113+.075*i)
  metal.rod(q,q+U*.098,.033,TIN,.024,18)
  metal.ring(q+U*.005,X,Z,.034,.0018,TIN,16)
 var jar=p+X*.19
 c.rod(jar,jar+U*.06,.033,IVORY,.041,16)
 c.rod(jar+U*.06,jar+U*.071,.042,MAROON,.023,16)
 c.egg(jar+U*.072,Vector3(.011,.009,.011),MAROON)

func _room(_room_entry):
 c.box(Vector3(0,.079,-2.878),Vector3(8.01,.158,.042),WALNUT)
 for s in [-1,1]:
  c.box(Vector3(s*4.01,.079,-.745),Vector3(.04,.158,4.24),WALNUT)
  c.box(Vector3(s*4.015,.53,-.745),Vector3(.028,.72,4.24),GREEN)
  c.box(Vector3(s*3.994,.92,-.745),Vector3(.025,.05,4.24),IVORY)
 c.box(Vector3(0,.53,-2.88),Vector3(8.01,.72,.03),GREEN)
 c.box(Vector3(0,.92,-2.857),Vector3(8.01,.05,.037),IVORY)
 _hutch(Vector3(1.13,0,-2.62),2.84,.55,COUNTER,0.)
 _window()
 _front_wall()
 _lamps(_room_entry)
 _board()

func _counter():
 _hutch(Vector3(-1.57,0,3.16),4.53,.77,COUNTER,0.)
 # The brass hot-water urn occupies the street end of the counter.
 for y in [.52,1.08,1.64]:
  c.box(Vector3(-1.87,y,1.78),Vector3(3.52,.045,.38),ROSE)
  c.box(Vector3(-1.87,y,1.975),Vector3(3.52,.022,.01),EDGE)
  for i in 8:
   var q=Vector3(-3.31+i*.196,y+.023,1.76)
   if i<3 and y>1.:
    _canister(q,.079,.162+.073*((i+1)%3),[MAROON,GREEN,IVORY][i%3])
   elif y>1.5 or y<1.:
    for j in 2:
     var place=q+X*(j-.5)*.087
     metal.rod(place,place+U*.126,.041,TIN,.029,16)
     metal.ring(place+U*.008,X,Z,.043,.002,BRASS,16)
   elif i in [4,6]:
    metal.rod(q,q+U*.212,.124,TIN,.138,22)
    metal.rod(q+U*.214,q+U*.232,.14,TIN,.025,22)
    c.egg(q+U*.24,Vector3(.026,.02,.026),WALNUT,9,5)
  if y<1.:
   for i in 3:
    var pot=Vector3(-1.443+i*.481,y+.023,1.77)
    c.rod(pot,pot+U*.245,.142,OAK,.15,20)
    c.rod(pot+U*.245,pot+U*.306,.15,ROSE,.104,20)
    metal.rod(pot+U*.306,pot+U*.33,.119,TIN,.092,22)
    metal.ring(pot+U*.082,X,Z,.148,.008,BRASS,22)
 for x in [-3.59,-.15]:
  c.box(Vector3(x,.875,1.69),Vector3(.083,1.77,.20),WALNUT)

func _hutch(center,width,depth,top,angle):
 var rot=Basis(U,angle)
 var n=ceili(width/.202)
 c.box(center+U*(top-.09)*.5,Vector3(width-.061,top-.09,depth-.062),WALNUT,rot)
 for i in n:
  var p=center+rot.x*width*((i+.5)/n-.5)+rot.z*(depth*.5-.022)
  var paint=Color("437866") if center.z>2. else Color("755038")
  c.box(p+U*(top-.06)*.5,Vector3(width/n-.006,top-.13,.034),paint*(.91+.084*sin(i*17.)),rot)
 for y in [.051,top-.095]:
  c.box(center+U*y,Vector3(width,.092,depth),ROSE,rot)
 c.box(center+U*(top-.027),Vector3(width,.054,depth),HONEY,rot)

func _canister(p,r,h,col):
 c.rod(p,p+U*h,r,col,-1,16)
 metal.rod(p+U*h,p+U*(h+.017),r+.004,TIN,-1,16)
 metal.ring(p+U*.013,X,Z,r,.002,TIN,16)
 c.box(p+U*h*.55+Z*r,Vector3(r*1.18,h*.29,.004),IVORY)
 c.box(p+U*h*.56+Z*(r+.003),Vector3(r*.89,h*.046,.003),INK)

func _kettle(p):
 metal.rod(p,p+U*.022,.117,IRON,.125,24)
 metal.rod(p+U*.022,p+U*.15,.125,TIN,.129,24)
 metal.rod(p+U*.15,p+U*.222,.129,TIN,.065,24)
 metal.rod(p+U*.222,p+U*.236,.081,TIN,.061,24)
 c.egg(p+U*.248,Vector3(.022,.019,.022),IRON)
 for y in [.043,.071,.145]:metal.ring(p+U*y,X,Z,.129,.0027,TIN,24)
 for d in [-1,1]:
  var a=p+Z*d*.124+U*.126
  metal.rod(a,a+U*.16,.008,IRON)
  metal.rod(a+U*.16,p+Z*d*.077+U*.323,.008,IRON)
 c.rod(p+U*.323+Z*.084,p+U*.323-Z*.084,.018,WALNUT)
 var q=p+X*.177+U*.149+Z*.073
 var spout=p+X*.24+U*.238+Z*.113
 metal.rod(p+U*.082+X*.082,q,.046,TIN,.027,20)
 metal.rod(q,spout,.027,TIN,.022,20)
 metal.rod(spout,spout+U*.001,.017,INK,-1,20)

func _kitchen():
 _hutch(Vector3(3.745,0,-1.53),2.55,.55,.855,-PI*.5)
 _hearth()

func _board():
 c.box(Vector3(-1.884,1.593,-2.84),Vector3(2.05,1.117,.088),ROSE)
 c.box(Vector3(-1.884,1.593,-2.792),Vector3(1.957,1.025,.024),INK)
 _label(Vector3(-1.884,1.96,-2.775),"കടവ്  •  ചായക്കട","KADAVU",.0021,EDGE)
 for i in 4:
  var y=1.76-i*.178
  var row=[
   ["ദോശ / ഇഡ്ഡലി, സാമ്പാർ","Dosa or Idli • Sambar",2,"5 – 11"],
   ["ഊണ്","Rice meals",3,"11 – 3"],
   ["പഴംപൊരി","Pazhampori",1,"3 – 8"],
   ["ചായ / കട്ടൻചായ","Chaya or Kattan",1,"5 – 8"]][i]
  _label(Vector3(-2.583,y,-2.774),row[3],row[3],.00164,IVORY)
  var dish=_label(Vector3(-1.867,y,-2.774),row[0],row[1],.00182,IVORY)
  dish.pixel_size=minf(dish.pixel_size,.926/dish.font.get_string_size(dish.text,HORIZONTAL_ALIGNMENT_LEFT,-1,dish.font_size).x)
  var cost="%d/-"%row[2]
  _label(Vector3(-1.124,y,-2.774),cost,cost,.002,Color("f7bb60"))
 for y in [1.86,1.12]:
  c.box(Vector3(-1.884,y,-2.777),Vector3(1.742,.004,.003),IVORY)
 for x in [-2.355,-1.363]:c.box(Vector3(x,1.49,-2.777),Vector3(.003,.65,.003),IVORY)
 c.box(Vector3(-1.92,1.058,-2.73),Vector3(2.03,.039,.157),WALNUT)
 c.rod(Vector3(-2.58,1.085,-2.68),Vector3(-2.493,1.085,-2.68),.006,IVORY)
 c.box(Vector3(-1.441,1.093,-2.72),Vector3(.16,.032,.079),GREEN)
 c.box(Vector3(-1.441,1.112,-2.72),Vector3(.167,.018,.084),HONEY)
 _clock(Vector3(-.49,1.87,-2.79))

func _clock(p):
 c.rod(p-Z*.107,p,.269,WALNUT,-1,40)
 metal.ring(p,X,U,.253,.011,BRASS,42)
 c.rod(p,p+Z*.005,.245,IVORY,-1,40)
 for i in 60:
  var rot=Basis(Z,-TAU*i/60.)
  c.box(p+rot.y*.219+Z*.006,Vector3(.009 if i%5==0 else .003,.026 if i%5==0 else .013,.003),INK,rot)
  if i%15==0:
   var n=str(i/5 if i else 12)
   _label(p+rot.y*.176+Z*.008,n,n,.001,INK)
 for hand in [0,1]:
  var length=.184 if hand else .126
  var clock=Craft.new()
  clock.box(U*(length*.5-.017),Vector3(.012 if hand else .022,length+.028,.003),MAROON if hand else INK)
  var key="clock_min" if hand else "clock_hr"
  info[key]=clock.flush(shell,p+Z*(.012+.006*hand))
  info[key].visibility_range_end=22.
 world.village_clock.bind_face(info.clock_hr,info.clock_min,Z,"tea")
 metal.rod(p+Z*.02,p+Z*.025,.011,BRASS,-1,12)

func _window():
 var center=Vector3(-4.109,1.492,-.77)
 for s in [-1,1]:
  var end=center+U*s*.569
  c.box(end,Vector3(.28,.074,3.242),WALNUT)
  c.box(end+X*.146,Vector3(.024,.035,3.295),HONEY)
  c.box(center+Z*s*1.539,Vector3(.237,1.116,.09),ROSE)
  c.box(center+Z*s*.523,Vector3(.211,1.116,.071),ROSE)
 for j in 18:
  var delta=((j%6)-2.5)*.155+(floori(j/6.)-1)*1.026
  var at=center+Z*delta
  c.rod(at-U*.541,at+U*.541,.014,IRON,.014,8)
 # Narrow wooden storm shutters folded against the outside of the wall.
 for s in [-1,1]:
  var leaf=center-X*.149+Z*s*1.913
  c.box(leaf,Vector3(.062,1.168,.659),WALNUT)
  for j in 11:
   c.box(leaf-X*.043+U*(j-5)*.096,Vector3(.052,.094,.59),GREEN,Basis(Z,-.29))
  for j in [-1.,1.]:
   metal.box(leaf-X*.08+U*.397*j,Vector3(.021,.036,.536),IRON)
 c.box(center-U*.615,Vector3(.393,.055,3.292),OAK)

func _lamps(room):
 var bulbs=Craft.new()
 bulbs.material.emission_enabled=true
 bulbs.material.emission=Color("ffda83")
 bulbs.material.emission_energy_multiplier=1.35
 for u in [-2.72,2.72]:
  var p=Vector3(u,1.995,-.81)
  metal.ring(p+U*.026,X,Z,.169,.006,BRASS,26)
  bulbs.egg(p,Vector3(.048,.067,.048),IVORY,14,7)
  var l=OmniLight3D.new()
  l.omni_range=2.73
  l.light_energy=1.04
  l.light_color=Color("ffcf8b")
  l.position=spot(u,-.81,1.927)-room.room_lamp.position
  room.room_lamp.add_child(l)
 var glow=bulbs.flush(shell)
 glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 glow.reparent(room.room_lamp,true)
 glow.visibility_range_end=29.

func _hearth():
 # Two iron stove rings leave a length of clear granite between them.
 c.box(Vector3(3.745,.836,-1.53),Vector3(.56,.037,2.555),IRON)
 for z in [-2.34,-.551]:
  var p=Vector3(3.738,.856,z)
  c.rod(p,p+U*.055,.216,IRON,.194,26)
  for i in 13:
   var coal=p+X*.144*sin(i*.48)+Z*.144*cos(i*.48)+U*.06
   c.egg(coal,Vector3(.031,.023,.032),MAROON if i%2 else Color("d97b33"),6,3)
  for s in [-1,1]:c.box(p+X*.097*s+U*.079,Vector3(.031,.047,.34),IRON)
  if z> -1.:
   _kettle(p+U*.103)
  else:
   p+=U*.103
   metal.rod(p,p+U*.21,.143,TIN,.192,28)
   metal.rod(p+U*.21,p+U*.229,.20,TIN,.199,28)
   c.rod(p+U*.228,p+U*.229,.188,Color("b64718"),-1,24)
   for i in 11:
    var at=p+Vector3(.14*cos(2.32*i),.23,.114*sin(i*2.32))
    c.egg(at,Vector3(.021,.009,.017),Color("f7ad59") if i%3 else GREEN,7,4)
   for s in [-1,1]:metal.ring(p+U*.187+Z*.20*s,U,Z,.042,.008,TIN,16)
 var handle=Vector3(3.82,1.36,-2.56)
 metal.rod(handle,handle+Vector3(-.058,-.181,.158),.009,IRON,.007,10)
 metal.ring(handle,Z,U,.018,.004,IRON,14)
 # Wall-mounted ladles, tea strainer and nested stainless-steel plates.
 for mount in [-2.312,-.565]:
  metal.rod(Vector3(3.918,1.674,mount),Vector3(4.03,1.674,mount),.018,IRON)
 metal.rod(Vector3(3.918,1.674,-2.393),Vector3(3.918,1.674,-.495),.016,TIN,.016,12)
 for i in 6:
  var p=Vector3(3.917,1.676,-2.249+i*.307)
  metal.ring(p,X,U,.031,.004,BRASS,14)
  p-=U*.031
  var bottom=p-U*(.239+(i%3)*.05)
  metal.rod(p,bottom,.008,TIN)
  if i%3==0:
   metal.egg(bottom-U*.05,Vector3(.029,.069,.052),TIN,13,8)
  elif i%3==1:
   metal.ring(bottom-U*.059,U,Z,.06,.006,TIN,19)
   for j in range(-3,4):
    var r=sqrt(.0036-j*j*.000196)
    metal.rod(bottom+Vector3(0.,j*.014-.059,-r),bottom+Vector3(0.,j*.014-.059,r),.002,TIN,-1,4)
  else:
   metal.box(bottom-U*.067,Vector3(.009,.145,.091),TIN)
   for j in range(-1,2):
    c.box(bottom+Vector3(-.005,-.073,.023*j),Vector3(.002,.081,.008),IRON)
 c.box(Vector3(3.852,1.876,-1.524),Vector3(.356,.035,2.387),WALNUT)
 for col in range(5):
  var p=Vector3(3.836,1.895,-.634-.387*col)
  for i in range(5+col):
   metal.rod(p,p+U*.023,.105,TIN,.149,20)
   metal.ring(p+U*.023,X,Z,.15,.004,TIN,22)
   p.y+=.016

func _front_wall():
 var p=Vector3(-.177,1.726,1.48)
 for s in [-1.,1.]:
  c.box(p+U*.343*s,Vector3(2.947,.062,.26),ROSE)
  c.box(p+X*1.405*s,Vector3(.079,.71,.21),ROSE)
  c.box(p+X*.481*s,Vector3(.045,.65,.19),WALNUT)
 c.box(Vector3(-.177,1.357,1.403),Vector3(2.971,.047,.375),OAK)
 for j in 6:
  var q=Vector3(.206+.102*j,1.381,1.306)
  metal.rod(q,q+U*.117,.036,TIN,.026,18)
  metal.ring(q+U*.006,X,Z,.037,.002,TIN,14)
 for span in [[-4.02,1.916],[3.708,4.02]]:
  var u=(span[0]+span[1])*.5
  var w=span[1]-span[0]
  c.box(Vector3(u,.079,1.368),Vector3(w,.158,.042),WALNUT)
  c.box(Vector3(u,.53,1.376),Vector3(w,.72,.032),GREEN)
  c.box(Vector3(u,.92,1.362),Vector3(w,.05,.037),IVORY)
 # Veneered valve radio with woven grille and dial. A small wall
 # calendar and tear-off papers occupy the quiet end of the room.
 var shelf=Vector3(-2.287,1.283,1.231)
 c.box(shelf,Vector3(1.211,.044,.31),ROSE)
 for s in [-1.,1.]:
  var at=shelf+X*s*.484-U*.04
  c.rod(at-Z*.109,at-U*.2+Z*.146,.023,WALNUT,.023,6)
 var radio=shelf+U*.209
 c.box(radio,Vector3(.626,.375,.265),WALNUT)
 c.box(radio-Z*.136,Vector3(.585,.337,.012),OAK)
 var grille=radio-Z*.146+X*.107
 c.box(grille,Vector3(.316,.302,.009),INK)
 for i in 34:
  c.box(grille+X*(i-16.5)*.009-Z*.008,Vector3(.005,.293,.004),EDGE)
 for j in 12:
  c.box(grille+U*(j-5.5)*.025-Z*.011,Vector3(.306,.004,.004),HONEY)
 var dial=radio-X*.159+U*.082-Z*.156
 c.box(dial,Vector3(.207,.082,.012),IVORY)
 for i in 18:
  c.box(dial+X*(i-8.5)*.011-Z*.01,Vector3(.003,.028 if i%3 else .041,.004),IRON)
 c.box(dial+X*.021-Z*.012,Vector3(.006,.081,.003),MAROON)
 for s in [-1.,1.]:
  var knob=dial-U*.147+X*.059*s
  metal.rod(knob,knob-Z*.037,.044,BRASS,.043,16)
  c.rod(knob-Z*.037,knob-Z*.046,.038,IRON,.034,16)
  c.box(knob-Z*.047+U*.014,Vector3(.004,.031,.002),IVORY)
 var date=Vector3(-3.451,1.546,1.353)
 c.box(date,Vector3(.542,.841,.035),IVORY)
 c.box(date-Z*.019+U*.312,Vector3(.548,.221,.007),MAROON)
 _label(date-Z*.025+U*.309,"ജൂൺ  1984","JUNE  1984",.00137,IVORY,PI)
 for i in 30:
  var point=date+Vector3((3-(i+5)%7)*.069,.144-floori((i+5)/7.)*.1,-.021)
  _label(point,str(i+1),str(i+1),.00096,MAROON if (i+5)%7==0 else INK,PI)
