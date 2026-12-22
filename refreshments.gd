extends RefCounted

# Countertop objects. All coordinates are metres. The plate, tumbler and
# hanging stalk have independent anchors so a serving can travel on a tray.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const METAL=Color("dce3dd")
const GLASS=Color("c4e1dc")
const NUT=Color("d69846")
const FRIED=Color("d17a26")
const BLACK=Color("46301f")
const SALT=Color("fff3ce")
const SIP=["chaya","kattan","water"]
const DISH=["puttu","appam","dosa","idli","meals"]
const PORTIONS={"puttu":3,"appam":3,"dosa":3,"idli":2,"meals":3,"banana":3,"pazhampori":3,"biscuit":2,"murukku":2,"unda":2}
# One mesh per portion. Copies share their mesh but carry their own transforms.
static var _meshes:Dictionary={}

func _model(parent,id):
 var obj=Node3D.new()
 obj.set_meta("food_id",id)
 parent.add_child(obj)
 obj.name=id.capitalize().replace(" ","")
 return obj

func _part(parent,key,draw,at=O):
 var n:MeshInstance3D
 if not _meshes.has(key):
  var b=Craft.new()
  b.anatomical=true
  draw.call(b)
  n=b.flush(parent,at)
  _meshes[key]=n.mesh
 else:
  n=MeshInstance3D.new()
  n.mesh=_meshes[key]
  parent.add_child(n)
  n.position=at
 n.name=key
 n.visibility_range_end=44.
 var mat=n.mesh.surface_get_material(0)
 if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
  n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return n

func make(parent:Node3D,id:String)->Node3D:
 var obj=_model(parent,id)
 if id in SIP:
  _glass(obj,id)
 elif id in PORTIONS:
  if id in DISH:
   _part(obj,"SteelPlate",_plate)
   _part(obj,"LeafAndBowls",_bowls)
   var curry=_part(obj,"Curry_"+id,_curries.bind(id))
   curry.name="Curries"
   _part(obj,"Side_"+id,_side.bind(id))
  _portions(obj,id,false)
 return obj

func bite(parent:Node3D,id:String)->Node3D:
 if id in SIP:return make(parent,id)
 var obj=_model(parent,id)
 if id=="banana":_part(obj,"BananaPeel",_peel)
 if id in ["banana","pazhampori"]:_portions(obj,id,true)
 else:
  var small=_part(obj,"Bite_"+id,_small_bite.bind(id))
  if id=="biscuit":
   small.scale=Vector3(.7,1.,.7)
   small.position.x=-.011
 return obj

func _portions(obj,id,held):
 for i in PORTIONS[id]:
  var name0=("Held_" if held else "Plate_")+id+"_"+str(i)
  var n=_part(obj,name0,_food.bind(id,i,held))
  n.set_meta("piece",i)

func remaining(model:Node3D,fraction:float,tilt=0.,axis=Vector3.RIGHT):
 var u=clampf(fraction,0.,1.)
 var id=model.get_meta("food_id","")
 if id in SIP:
  _fill(model,id,u,tilt,axis)
  return
 var count=roundi(u*PORTIONS.get(id,1))
 for n in model.get_children():
  if n.has_meta("piece"):
   n.visible=n.get_meta("piece")<count
  elif n.name=="Curries":
   n.scale.y=.4+.6*u
   n.position.y=.007*(1.-n.scale.y)
  elif n.name.begins_with("Bite_"):
   n.visible=u>.001

func bunch(parent:Node3D)->Node3D:
 var obj=_model(parent,"banana")
 _part(obj,"Stalk",_stalk)
 for i in 6:
  var n=_part(obj,"Hand_"+str(i),_hand.bind(i))
  n.visibility_range_end=41.
  n.set_meta("stock",i)
 return obj

func jar(parent:Node3D,id:String)->Node3D:
 var obj=_model(parent,id)
 _part(obj,"PressedGlass",_jar_glass)
 _part(obj,"GlassBeads",_jar_beads)
 _part(obj,"Lid_"+id,_lid.bind(id))
 for i in 6:
  var n=_part(obj,"JarLayer_"+id,_layer.bind(id),U*(.016+i*.0395))
  n.visibility_range_end=26.
  n.rotation.y=i*1.135+.27*sin(i)
  n.set_meta("stock",i)
 return obj

func set_stock(model:Node3D,count:int):
 for n in model.get_children():
  if n.has_meta("stock"):n.visible=n.get_meta("stock")<count

# Sweep a round profile without faces across the centre, keeping openings
# in coiled snacks, vessel mouths, the rolled dosa and glass rims.
func _lathe(b,o,profile,col,sides=28):
 for j in range(1,profile.size()):
  var p=profile[j-1]
  var q=profile[j]
  for k in sides:
   var a=Z.rotated(U,k*TAU/sides)
   var c=Z.rotated(U,(k+1)*TAU/sides)
   b.face(o+a*p.x+U*p.y,o+c*p.x+U*p.y,o+c*q.x+U*q.y,o+a*q.x+U*q.y,col)

func _hoop(b,o,r,thick,col,sides=30):
 _lathe(b,o,[Vector2(r-thick,0),Vector2(r,-thick),Vector2(r+thick,0),Vector2(r,thick),Vector2(r-thick,0)],col,sides)

func _jar_glass(b):
 b.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 b.material.albedo_color.a=.12
 b.material.roughness=.18
 b.material.cull_mode=BaseMaterial3D.CULL_BACK
 _lathe(b,O,[Vector2(.083,.005),Vector2(.106,.011),Vector2(.112,.023),Vector2(.112,.249),Vector2(.107,.26),Vector2(.084,.275),Vector2(.082,.29)],GLASS,32)

func _lid(b,id):
 b.material.roughness=.29
 b.material.metallic=.39
 var paint={"biscuit":"b2452f","murukku":"246258","unda":"906437"}.get(id,"425e52")
 var col=Color(paint)
 b.rod(U*.285,U*.297,.09,col,.087,32)
 b.rod(U*.297,U*.308,.086,col.lightened(.12),.065,32)
 _hoop(b,U*.286,.09,.0022,METAL)
 _hoop(b,U*.297,.086,.0013,METAL)
 _hoop(b,U*.307,.068,.0011,METAL)
 b.rod(U*.308,U*.317,.024,METAL,.014,16)
 b.rod(U*.317,U*.327,.022,BLACK,.027,20)
 b.rod(U*.327,U*.33,.027,BLACK.lightened(.2),.023,20)

func _layer(b,id):
 if id=="murukku":
  for i in 2:_coil(b,U*(.010+.019*i),.071,0.,1.,48)
 elif id=="biscuit":
  for i in 6:
   var p=Z.rotated(U,TAU*i/6.)*.067
   for j in 3:
    var center=p+U*(.006+.0125*j)
    _lathe(b,center,[Vector2(.029,-.006),Vector2(.031,.003),Vector2(.029,.005),Vector2(0,.005)],NUT.lightened(.055*j),12)
 else:
  for i in 12:
   var p=Z.rotated(U,i*TAU/(8. if i<8 else 4.))*(.081 if i<8 else .038)
   var center=p+U*(.019+.001*cos(i))
   b.egg(center,Vector3(.021,.019,.021),Color("ab5723").lightened(.05*(i%4)),8,5)
   for j in 4:
    var a=Vector3(sin(j+i),sin(j*3.),cos(j+i)).normalized()
    b.egg(center+a*.0198,Vector3(.0027,.0022,.0025),NUT,4,2)

# A banana follows a curved axis, with longitudinal ridges, green at the
# neck, individual bloom spots and a narrow dried flower at the distal tip.
func _stalk(b):
 b.rod(O,-U*.125,.011,Color("826337"),.013,10)
 b.rod(-U*.088,-U*.721,.027,Color("697334"),.011,12)
 for i in 6:
  var p=-U*(.12+i*.105)
  b.rod(p+U*.009,p-U*.015,.024,Color("958237"),.033,10)
 for i in 3:_hoop(b,-U*(.087+.009*i),.029,.004,Color("bd9456"),14)
 b.rod(-U*.715,-U*.766,.012,Color("8e6f35"),.016,10)
 b.rod(-U*.766,-U*.78,.016,BLACK,.006,10)

func _hand(b,i):
 var count=10-i/2
 var step=TAU/count
 for j in count:
  var r=Z.rotated(U,i*.476+j*step)
  var v=U.cross(r)
  var base=U*(-.126-i*.105)+r*.023
  var d=r*(.17-.007*i+.019*sin(i*21+j*5)+.006*cos(j*2.))
  var fall=.131+.013*cos(i+2.*j)
  var pts=[]
  var widths=[]
  for k in 14:
   var t=k/13.
   var p=base+d*pow(t,1.05)-U*(fall*sin(t*(2.06+.21*sin(j+4.*i))))+v*(.023*t*t)
   pts.append(p)
   widths.append([.008,.008,.015,.021,.023,.024,.024,.024,.023,.022,.02,.016,.009,.005][k]*(1.-.024*i))
  var col=Color("f2ad16").lerp(Color("fce65e"),.48+.4*sin(i*3+j*8))
  _skin(b,pts,widths,v,col,(i+j)%4)
  var tip=pts.back()
  var dir=(tip-pts[-2]).normalized()
  b.rod(tip,tip+dir*.009,.0065,BLACK,.0036,7)

func _skin(b,pts,widths,v,col,seed0,section=-1):
 var ring=[]
 var normal=[]
 for k in pts.size():
  var n=(pts[mini(pts.size()-1,k+1)]-pts[maxi(0,k-1)]).normalized()
  var u=n.cross(v).normalized()
  var plane=u.cross(n)
  var next=[]
  var norms=[]
  var shade=col
  if k<3 and section<=0:shade=col.lerp(Color("87943a"),.78-k*.25)
  if k>=pts.size()-2 and section in [-1,2]:shade=col.darkened(.17*(k+3-pts.size()))
  for j in 10:
   var a=j*TAU*.1
   var edge=plane*cos(a)+u*sin(a)
   next.append(pts[k]+edge*widths[k]*(.957 if j%2 else 1.))
   norms.append(edge)
  if k>0:
   for j in 10:
    var l=(j+1)%10
    var base=b.normals.size()
    b.face(ring[j],ring[l],next[l],next[j],shade.darkened(.025*(j%2)))
    b.normals[base]=normal[j]
    b.normals[base+1]=normal[l]
    b.normals[base+2]=norms[l]
    b.normals[base+3]=norms[j]
  if k>0 and k<pts.size()-1 and (k+seed0)%3==0:
   var pt=next[(k*3+seed0)%10]
   b.egg(pt,Vector3.ONE*(.001+.00045*(k%3)),Color("98511e"),5,3)
  ring=next
  normal=norms

func _plate(b):
 b.material.metallic=.69
 b.material.roughness=.28
 b.rod(O,U*.006,.128,METAL,.132,48)
 _lathe(b,O,[Vector2(.128,0),Vector2(.137,.002),Vector2(.155,.016),Vector2(.159,.018),Vector2(.158,.021),Vector2(.154,.021),Vector2(.133,.006)],METAL,48)
 _hoop(b,U*.02,.158,.002,Color("f3f2e8"),48)
 _hoop(b,U*.007,.131,.0012,Color("98a69d"),48)

func _bowls(b):
 # Banana leaf liner cut to the plate. Broad alternating vein bands.
 for j in range(-14,14):
  var z0=j*.009
  var z1=(j+1)*.009
  var x0=sqrt(.131*.131-z0*z0)
  var x1=sqrt(.131*.131-z1*z1)
  var leaf=Color("4b8838").lightened(.038*(j%2))
  b.face(Vector3(-x0,.0064,z0),Vector3(-x1,.0064,z1),Vector3(x1,.0064,z1),Vector3(x0,.0064,z0),leaf)
 b.box(U*.0067,Vector3(.259,.0006,.003),Color("a1bc56"))
 for i in 2:
  var p=Vector3(.085-.091*i,.0067,-.05-.044*i)
  var r=.041-.01*i
  b.rod(p,p+U*.003,r*.84,METAL,r*.88,22)
  _lathe(b,p,[Vector2(r*.84,0),Vector2(r,.028),Vector2(r-.002,.028),Vector2(r*.8,.003)],METAL,26)
  _hoop(b,p+U*.028,r,.0015,METAL,26)

const SAUCE={"idli":Color("c85b1b"),"dosa":Color("efe0bb"),"appam":Color("f8deb0"),"puttu":Color("853811"),"meals":Color("af4617")}
const BOWL=Vector3(.085,.01,-.05)
func _curries(b,id):
 b.rod(BOWL,BOWL+U*.017,.032,SAUCE[id],.037,30)
 garnish(b,BOWL+U*.017,id,.033)

static func garnish(b,p,id,r):
 var count=26 if id=="puttu" else 15
 for j in count:
  var v=p+Z.rotated(U,j*2.39996)*(r*sqrt((j+.2)/count)*.9)
  match id:
   "puttu":
    b.egg(v,Vector3(.005,.004,.005),[Color("562316"),Color("a75520"),Color("71301b")][j%3],7,4)
    b.egg(v+U*.003,Vector3(.002,.0015,.002),Color("cc803d"),5,3)
   "dosa":b.egg(v,Vector3.ONE*.0013,BLACK,5,3)
   _:
    b.box(v,Vector3(.008,.004,.009),[Color("649039"),Color("df7027"),Color("f3bd5a")][j%3],Basis(U,j*.35))
 for j in 2:
  var a=p+U*.003+X*(.004+j*.006)
  var tip=a+Vector3(.011-j*.015,.002,.014)
  b.rod(a,tip,.003,Color("3c571a"),.0005,6)
 if id=="dosa":b.rod(p-X*.017+U*.002,p+Z*.01+U*.003,.003,Color("982914"),.001)

func _side(b,id):
 var p=Vector3(-.006,.01,-.094)
 var side="idli" if id=="dosa" else "dosa"
 b.rod(p,p+U*.018,.022,SAUCE[side],.028,26)
 garnish(b,p+U*.018,side,.024)

# Three independent sections break away at coconut seams.
func _puttu(b,i):
 var a=Vector3(-.105+.065*i,.034,.032)
 var white=Color("fff8dd")
 b.rod(a,a+X*.065,.027,Color("e8cc9e"),.027,32)
 for u in [0.,.061]:
  b.rod(a+X*u,a+X*(u+.004),.0276,white,-1,30)
 for j in 106:
  var f=fposmod(j*.61803,1.)
  var v=a+X*f*.065+Z.rotated(X,j*.144)*.0267
  var col=white if f<.09 or f>.91 else [Color("c79660"),Color("fbe5b8"),Color("ead1a1")][j%3]
  b.egg(v,Vector3(.002,.0017,.0019),col,5,3)

# Thin lacy rim, thicker fermented centre, one wedge per bite.
func _appam(b,i):
 var p=Vector3(-.037,.0075,.026)
 for j in range(i*18,i*18+18):
  var a=Z.rotated(U,TAU*j/54.)
  var d=Z.rotated(U,TAU*(j+1)/54.)
  var rim=.080+.0015*sin(j*2.4)
  var edge=Color("e6af66").lightened(.155*(1.+sin(j*2.2)))
  b.face(p+U*.019,p+a*.049+U*.008,p+d*.049+U*.008,p+U*.019,Color("fff7df"))
  b.face(p+a*.049+U*.008,p+a*rim+U*.017,p+d*(.080+.0015*sin((j+1)*2.4))+U*.017,p+d*.049+U*.008,edge)
  for k in 4:
   var r=.053+.024*fposmod(j*.415+k*.295,1.)
   b.egg(p+a*r+U*(.008+(r-.049)*.30),Vector3(.0017,.0008,.0017),Color("a76a32"),5,3)

func _food(b,id,i,held):
 match id:
  "idli":
   var center=Vector3(-.078+.092*i,.007,-.019+.06*i)
   _lathe(b,center,[Vector2(0.,0.),Vector2(.036,.001),Vector2(.049,.009),Vector2(.05,.016),Vector2(.046,.023),Vector2(.035,.028),Vector2(.016,.032),Vector2(0.,.033)],Color("fff9e6"))
   for j in 39:
    var r=sqrt((j+.3)/39.)*.043
    var p=center+Z.rotated(U,j*2.4+i)*r+U*(.033-.011*pow(r/.046,2.))
    b.egg(p,Vector3(.0018,.00075,.0017),Color("e2d4ba").lightened(.17*(j%3)),6,3)
  "dosa":_dosa(b,i)
  "puttu":_puttu(b,i)
  "appam":_appam(b,i)
  "meals":_meals(b,i)
  "pazhampori":_fritter(b,i)
  "banana":_banana(b,i,held)
  "biscuit":_biscuit(b,i)
  "murukku":_coil(b,U*.006,.033,i*.5,(i+1)*.5,54)
  "unda":_unda(b,i)

func _dosa(b,i):
 # Fine, paper-thin roll with a golden crust, pale inner layer and crisp edge.
 var c=Vector3(-.001,.041,.033)
 var radius=.033
 var lo=-.107+i*.071
 var hi=lo+.071
 var size=42
 for j in size:
  var a=j*TAU/size-.98
  var e=a+TAU/size
  var u=Z*cos(a)+U*sin(a)
  var v=Z*cos(e)+U*sin(e)
  for k in 6:
   var x0=lerpf(lo,hi,k/6.)
   var x1=lerpf(lo,hi,(k+1)/6.)
   var x=c+X*x0
   var y=c+X*x1
   var golden=Color("ffcf78").lerp(Color("af4816"),.415+.23*cos(a*3.)+.19*sin((k+i*6)*.7+a*2.))
   b.face(x+u*radius,y+u*radius,y+v*radius,x+v*radius,golden)
   b.face(x+u*.0315,x+v*.0315,y+v*.0315,y+u*.0315,SALT)
   if (k+j)%4==0:
    var p=x+(u+v).normalized()*(radius-.0002)+X*.005
    b.egg(p,Vector3(.0021,.001,.001),golden.darkened(.24),6,3)
  for x0 in [lo,hi]:
   var p=c+X*x0
   b.face(p+u*.0315,p+u*radius,p+v*radius,p+v*.0315,SALT)
 # One turn of the thin inner curl is visible from the open ends.
 for j in 18:
  var a0=-.84+j*.18
  var a1=a0+.18
  var v=(Z*cos(a0)+U*sin(a0))*(.031-j*.00047)
  var w=(Z*cos(a1)+U*sin(a1))*(.031-(j+1)*.00047)
  b.face(c+X*lo+v,c+X*hi+v,c+X*hi+w,c+X*lo+w,SALT)
 var fold=Vector3(0.,.016,.029)
 b.rod(c+X*lo+fold,c+X*hi+fold,.0011,Color("aa5222"),.0012,6)

func _meals(b,i):
 var offsets=[Vector3(-.035,.007,.033),Vector3(.018,.007,.043),Vector3(-.002,.009,-.003)]
 var c=offsets[i]
 var radius=[.048,.046,.044][i]
 b.egg(c+U*.017,Vector3(radius,.016,radius),Color("f3dfb4"),14,7)
 for j in 61:
  var a=j*2.4
  var t=sqrt(j/62.)
  var p=c+Z.rotated(U,a)*radius*t+U*(.017+.016*sqrt(1.-t*t))
  b.egg(p,Vector3(.004+.0012*sin(j),.0022,.003-.001*cos(j)),SALT.lightened(.08*(j%3)),6,3)
 if i==2:
  for j in 12:
   var p=c+Z.rotated(U,j*2.4)*.005*sqrt(j)+U*(.036-.00034*j)
   b.egg(p,Vector3(.008,.0028,.007),Color("cf631d").lightened(.05*(j%4)),7,3)
  b.egg(c+U*.039,Vector3(.008,.002,.003),Color("527332"),7,3)
 if i==0:
  b.egg(Vector3(-.094,.015,-.021),Vector3(.029,.012,.023),Color("bc3516"),9,6)
  for k in 9:
   b.box(Vector3(-.094,.025,-.021)+Z.rotated(U,k*2.4)*.014,Vector3(.008,.005,.009),Color("ec5722"),Basis(U,k))
 elif i==1:
  var q=Vector3(.09,.018,.036)
  for j in 28:
   b.egg(q+Z.rotated(U,j*2.4)*.005*sqrt(j)+U*.005*sin(j*.61),Vector3(.008,.006,.008),Color("da9c2e").lerp(Color("8fa539"),.5+.5*sin(j)),6,4)
 else:
  var p=Vector3(-.07,.013,-.072)
  b.rod(p,p+U*.004,.036,Color("efca73"),.037,25)
  for j in 20:
   b.egg(p+Z.rotated(U,j*2.4)*.007*sqrt(j)+U*.004,Vector3(.005,.002,.005),Color("ffdf84"),7,3)

func _fritter(b,i):
 var profile=[]
 for k in 8:
  var s=i*7+k
  var x=-.081+s*.162/21.
  var p=Vector3(x,.020+.0015*sin(.7*s),.002*cos(.49*s))
  var curve=clampf(1.-pow(absf(x/.087),6.),.38,1.)
  var ring=[]
  for j in 16:
   var a=TAU*j/16.
   var t=(1.+.054*sin(s+j*2.)+.044*cos(j*5.+s*3.))*curve
   ring.append(p+Vector3(0.,cos(a)*.016,sin(a)*.026)*t)
  if k>0:
   for j in 16:
    var m=(j+1)%16
    var col=Color("ffba31").lerp(Color("be5313"),.43+.26*sin(s*.7+j)+.17*cos(j*2.4+s))
    b.face(profile[j],profile[m],ring[m],ring[j],col)
    if (j+2*s)%5==0:
     b.egg(ring[j],Vector3(.003,.0014,.0029),col.lightened(.12),5,3)
  if k in [0,7]:
   for j in 16:b.face(p,ring[j],ring[(j+1)%16],p,SALT if s%21 else FRIED)
  profile=ring

# The skin stays in the grip. Each of the three edible sections above
# the thumb has a real end face for the next bite to meet.
static func banana_point(piece:float):
 var t=piece/PORTIONS.banana
 return Vector3(lerpf(-.027,.106,t),.024+.022*t*t,0.)

func _peel(b):
 var base=banana_point(0.)
 var stem=Vector3(-.10,.04,0.)
 var gold=Color("ffbf18")
 _skin(b,[stem,Vector3(-.084,.031,0.),Vector3(-.057,.025,0.),base],[.009,.02,.023,.023],Z,gold,1)
 b.rod(stem,stem+Vector3(-.009,.006,0.),.007,Color("775830"),.004,8)
 b.rod(base-X*.001,base,.021,SALT,-1,14)
 for j in 3:
  var side=Z.rotated(X,j*TAU/3.+.48)
  var edge=X.cross(side)
  var p=base+side*.021
  var w=edge*.016
  for k in 8:
   var t=(k+1.)/8.
   var q=base+side*(.021+.051*sin(t*1.96))-X*(.085*t*t)-U*(.027*t)
   var v=edge*(.016-.011*pow(t,3.))
   b.face(p-w,p+w,q+v,q-v,gold)
   b.face(p-w-side*.002,q-v-side*.002,q+v-side*.002,p+w-side*.002,Color("ffe17a"))
   p=q
   w=v

func _banana(b,i,held):
 if held:
  for k in 4:
   var a=i+k*.25
   b.rod(banana_point(a),banana_point(a+.25),.02,SALT,.012 if a==2.75 else .02,14)
  return
 var pts=[]
 var widths=[]
 for j in 6:
  var t=(5*i+j)/15.
  var p=Vector3(lerpf(-.081,.081,t),.021+.019*pow(t*2.-1.,2.),0.)
  pts.append(p)
  widths.append(.02*[.4,.75,.91,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,.91,.74,.46][i*5+j])
 _skin(b,pts,widths,Z,Color("ffcf35"),i,i)
 b.rod(pts[-1]-.0002*X,pts[-1],widths[-1]*.953,SALT,-1,13)
 if i==0:
  b.rod(pts[0],pts[0]+Vector3(-.008,.007,0.),.006,Color("775830"),.004,8)
 if i==2:
  b.rod(pts[-1],pts[-1]+Vector3(.005,.004,0.),.005,BLACK,.0035,8)

func _biscuit(b,i):
 var p=U*.006
 for j in 18:
  var a=Z.rotated(U,(i*18+j)*TAU/36.)
  var e=Z.rotated(U,(i*18+j+1)*TAU/36.)
  var l=p+a*.033-U*.006
  var r=p+e*.033-U*.006
  b.face(l,r,r+U*.011,l+U*.011,NUT)
  b.face(p+U*.005,l+U*.011,r+U*.011,p+U*.005,Color("efb965"))
  b.face(p-U*.006,r,l,p-U*.006,NUT)
  if j%2==0:
   b.egg(p+a*.03+U*.005,Vector3(.0024,.0017,.0024),NUT,7,4)
   b.egg(p+a*.019+U*.005,Vector3(.0015,.0009,.0015),Color("855328"),6,3)
 b.box(p,Vector3(.0007,.01,.066),NUT)

func _unda(b,i):
 var c=U*.0245
 for j in 8:
  var lo=j*PI/16.
  var hi=(j+1)*PI/16.
  var sign0=i*2-1
  var edge=[Vector2(.024*cos(lo),sign0*.023*sin(lo)),Vector2(.024*cos(hi),sign0*.023*sin(hi))]
  if sign0<0:edge.reverse()
  _lathe(b,c,edge,Color("a45424"),16)
 b.rod(c-U*.0002,c+U*.0002,.024,NUT,.024,16)
 for j in 40:
  var v=(j+.5)/40.
  var p=c+Z.rotated(U,j*2.4)*.024*sqrt(1.-v*v)+U*.023*v*(i*2-1)
  b.egg(p,Vector3(.0026,.0015,.002),NUT.lightened(.11*(j%3)),6,3)

func _coil(b,o,r,lo,hi,segments):
 var previous=[]
 var step=TAU*3.18
 var thick=r*.133
 for i in range(roundi(lo*segments),roundi(hi*segments)+1):
  var t=i/float(segments)
  var a=t*step
  var v=Z.rotated(U,a)
  var p=o+v*r*(.127+t*.867)+U*(.0005*sin(a*3.))
  var ring=[]
  for j in 8:
   var normal=v*cos(j*PI/4.)+U*sin(j*PI/4.)
   ring.append(p+normal*thick*(.991+.07*sin(j*3.+i*4.)))
  if i>roundi(lo*segments):
   for j in 8:
    var m=(j+1)%8
    var col=FRIED.lerp(Color("ffbe50"),.43+.26*cos(i*2.3+j*2.))
    b.face(previous[j],ring[j],ring[m],previous[m],col)
  if i in [roundi(lo*segments),roundi(hi*segments)]:b.egg(p,Vector3.ONE*thick,FRIED,8,4)
  previous=ring

func _small_bite(b,id):
 match id:
  "murukku":_coil(b,U*.008,.024,.51,.89,36)
  "biscuit":_biscuit(b,0)
  "puttu","appam":
   b.egg(U*.012,Vector3(.021,.014,.018),SALT,11,6)
   b.egg(U*.016+X*.012,Vector3(.01,.01,.012),SAUCE[id],8,5)
   if id=="puttu":b.egg(U*.023+X*.014,Vector3.ONE*.005,Color("71301b"),7,4)
  "dosa":
   b.box(U*.011,Vector3(.038,.011,.023),NUT,Basis(Z,.2))
   b.box(U*.015,Vector3(.029,.011,.023),Color("f1bd65"),Basis(Z,-.28))
   b.egg(Vector3(.012,.011,.001),Vector3(.009,.007,.013),SAUCE[id],8,5)
  _:
   var color=Color("b76c36") if id=="unda" else SALT
   b.egg(U*.013,Vector3(.018,.013,.015),color,12,7)
   for k in 16:
    var p=U*.015+Z.rotated(U,k*2.4)*.004*sqrt(k)+U*.009*(1.-k/16.)
    b.egg(p,Vector3(.004,.003,.003),color.lightened(.12*(k%3)),6,4)
   if id=="idli":b.egg(X*.014+U*.01,Vector3(.008,.009,.012),Color("c9511f"),8,5)

func _glass(obj,id):
 _part(obj,"Tumbler",_pressed)
 _part(obj,"GlassRim",_rim)
 var liquid=MeshInstance3D.new()
 obj.add_child(liquid)
 liquid.name="Drink"
 liquid.mesh=ArrayMesh.new()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.roughness=.21
 liquid.visibility_range_end=44.
 if id=="water":
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.albedo_color.a=.46
  liquid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 liquid.material_override=mat
 if id=="chaya":_part(obj,"Froth",_froth)
 _fill(obj,id,1.,0.,X)

func _pressed(b):
 b.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 b.material.albedo_color.a=.15
 b.material.roughness=.2
 b.material.cull_mode=BaseMaterial3D.CULL_BACK
 b.material.render_priority=1
 _lathe(b,O,[Vector2(.025,.001),Vector2(.028,.007),Vector2(.028,.102)],GLASS,32)

func _rim(b):
 b.material.metallic=.19
 b.material.roughness=.21
 _hoop(b,U*.101,.027,.001,Color("e8f2e7"))
 _hoop(b,U*.005,.027,.001,GLASS)
 b.rod(O,U*.003,.026,GLASS,.027,26)
 for j in 12:
  var v=Z.rotated(U,j*TAU/12.)*.028
  b.rod(v+U*.007,v+U*.043,.00052,GLASS,.00023,5)

func _froth(b):
 b.rod(O,U*.003,.0257,Color("f6cb88"),.0259,26)
 for i in 43:
  var p=Z.rotated(U,i*2.4)*.024*sqrt(i/42.)
  b.egg(p+U*.003,Vector3.ONE*(.00067+.00052*(i%4)),Color("ffe2a9"),6,4)

func _fill(obj,id,fraction,tilt,axis):
 var h=obj.get_node("Drink")
 h.visible=fraction>.0001
 var foam=obj.get_node_or_null("Froth")
 if foam:foam.visible=false
 if not h.visible:return
 var slope=tan(minf(absf(tilt),1.545))
 var r=.026
 var level=.00015*fraction/(PI*r*r)
 if slope>.0001:
  var lo=-r*slope
  var hi=.097
  for _i in 14:
   var mid=(lo+hi)*.5
   var volume=0.
   for j in 28:
    var x=(j+.5)*r/14.-r
    volume+=sqrt(r*r-x*x)*clampf(mid+x*slope,0.,.097)
   if volume*r/7.>.00015*fraction:hi=mid
   else:lo=mid
  level=hi
 if foam and slope<.015 and fraction>.006:
  foam.position.y=.005+level
  foam.visible=true
 var b=Craft.new()
 var col={"chaya":Color("ba632e"),"kattan":Color("72280f"),"water":Color("a4dadf")}[id]
 var side=axis.cross(U)
 for i in 28:
  var x0=r*cos(i*PI/28.)
  var x1=r*cos((i+1)*PI/28.)
  var c=U*.005+axis*x0
  var d=U*.005+axis*x1
  var v=side*sqrt(maxf(0.,r*r-x0*x0))
  var w=side*sqrt(maxf(0.,r*r-x1*x1))
  var p=c+U*clampf(level+slope*x0,0.,.097)
  var q=d+U*clampf(level+slope*x1,0.,.097)
  if p.y<=.005 and q.y<=.005:continue
  b.face(c+v,p+v,q+w,d+w,col)
  b.face(c-v,d-w,q-w,p-v,col)
  b.face(p+v,p-v,q-w,q+w,col.lightened(.15))
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=b.vertices
 data[Mesh.ARRAY_NORMAL]=b.normals
 data[Mesh.ARRAY_COLOR]=b.colors
 data[Mesh.ARRAY_INDEX]=b.indices
 h.mesh.clear_surfaces()
 if b.vertices.size():h.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)

func _jar_beads(b):
 b.material.roughness=.29
 b.material.metallic=.39
 b.rod(O,U*.011,.103,GLASS,.108,32)
 _hoop(b,U*.014,.108,.0025,GLASS)
 _hoop(b,U*.261,.104,.0018,GLASS)
 _hoop(b,U*.279,.083,.002,GLASS)
 for i in 6:
  var r=Z.rotated(U,i*TAU/6.)
  var v=r*.1121
  b.rod(v+U*.035,v+U*.238,.0014,GLASS,.00055,5)
  b.rod(v+U*.036+U.cross(r)*.006,v+U*.141+U.cross(r)*.006,.0007,METAL,.0003,5)
