extends RefCounted
# Chayakada fittings are relative to the same finished floor as the waiter,
# with +Z towards the road. Keep the original table and counter clearances.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const PAPER=Color("e5d09e")
const CHALK=Color("f6e6bd")
const RED=Color("993421")
const JADE=Color("3b7563")
const DARK=Color("1f4039")
const INK=Color("35271e")
const COIR=Color("a16d37")
const OAK=Color("683c26")
const TIN=Color("999589")
const IRON=Color("2d2a25")
const GOLD=Color("ce9141")
var fan
var steam=[]
var fry
var c
var metal
var shop
var rng=RandomNumberGenerator.new()

var last_time=-1.
var angular_speed=0.
func advance(t,opened,minutes,powered=true):
 # Let the blades coast and spin up without jumping to an unrelated phase.
 var dt=clampf(t-last_time,0.,.1) if last_time>=0. else 0.
 last_time=t
 angular_speed=move_toward(angular_speed,5.714 if opened and powered else 0.,dt*6.6)
 if not opened:angular_speed=0.
 if angular_speed>0.:fan.rotate_y(angular_speed*dt)
 for i in steam.size():
  var w=steam[i]
  var a=fposmod(t*.56+i*.38,1.)
  var s=.61+.74*a
  w.position=Vector3(.538+.066*sin(t*1.5+i)*a,1.53+a*.296,3.208+.058*a*cos(i+t))
  w.scale=Vector3(s,.6+.7*a,s)
  w.scale*=sin(a*PI)*.92+.05
  w.visible=opened
 fry.visible=opened and minutes>=900. and minutes<1200.

func build(owner):
 shop=owner
 c=owner.c
 metal=owner.metal
 rng.seed=198406
 _portico()
 _sign()
 _boiler()
 _interior()
 _mural()
 _reading()
 _fan()
 _tea_case()
 # Stay cold until the shop clock has read the saved time.
 advance(0.,false,0.)
 # Never retain the builder, which holds the owner's info dictionary.
 shop=null
 c=null
 metal=null

func _label(pt,ml,en,size,tint,yaw=0.):
 var label=shop._label(pt,ml,en,size,tint,yaw)
 label.visibility_range_end=26.
 return label

func _wear(p,width,height,tint,b=Basis.IDENTITY,amount=47):
 # Shallow irregular flaked paint around exposed edges. Flat faces avoid
 # the per-fragment cost of another shader over the whole building.
 for i in amount:
  var a=rng.randf_range(-.49,.49)
  var d=rng.randf_range(-.49,.49)
  if i%3==0:a=signf(a)*.479
  else:d=signf(d)*.465
  var at=p+b.x*a*width+b.y*d*height
  var x=b.x*minf(width*(.50-absf(a)),rng.randf_range(.006,.054))
  var y=b.y*minf(height*(.50-absf(d)),rng.randf_range(.002,.019))
  c.face(at-x-y*.64,at+x*.24-y,at+x+y*.23,at-x*.38+y,tint.darkened(rng.randf_range(0.,.22)))

func _shade(p,width,drop):
 # A coir-bound roll of split bamboo. Thin strips at the loose end.
 var n=ceili(drop/.03)
 for i in n:
  var q=p-U*.029*i+Z*.022*sin(i*.45)
  c.box(q,Vector3(width,.027,.016),Color("b78346").darkened(.24*rng.randf()))
 var core=p-U*(.029*n+.041)
 c.rod(core-X*width*.506,core+X*width*.506,.067,COIR,.067,16)
 c.rod(core-X*width*.512,core+X*width*.512,.025,OAK)
 for i in 5:
  var shift=X*((i-2.)*.213*width)
  var q=core+shift
  c.rod(p+shift+Z*.034,q+Z*.068,.007,OAK)
  for d in [-.009,.008]:c.ring(q+X*d,U,Z,.069,.0045,OAK,11)
 c.rod(core+X*width*.445,core+X*width*.446-U*.183,.005,INK)
 c.egg(core+X*width*.446-U*.185,Vector3(.014,.022,.016),OAK)

func _portico():
 # Painted shopfront, turned foot collars and patched limewash.
 for x in [-4.15,-1.74,1.74,4.15]:
  var low=.86 if x==-1.74 else .36
  var p=Vector3(x,low,3.)
  var span=2.27-low
  c.box(p+U*span*.5,Vector3(.207,span,.21),JADE.darkened(.07))
  _wear(p+Z*.107+U*span*.5,.204,span,Color("ab8453"),Basis.IDENTITY,23)
  for y in [low+.019,low+.082,2.207,2.253]:
   c.box(Vector3(x,y,3.),Vector3(.249,.034,.237),DARK)
  for s in [-1,1]:
   var knot=Vector3(x+s*.106,2.004,3.)
   c.rod(knot,knot+Vector3(.32*s,.352,0),.061,OAK,.073,6)
 c.box(Vector3(0,2.401,3.016),Vector3(9.03,.154,.224),OAK)
 _shade(Vector3(-2.944,2.413,3.309),2.141,.307)
 _shade(Vector3(2.94,2.413,3.309),2.145,.159)
 # A faded frame and open, removable planks beside the right entrance.
 for x in [1.814,3.802]:
  var p=Vector3(x,.926,1.694)
  c.box(p,Vector3(.171,1.848,.065),JADE)
  _wear(p+Z*.035,.167,1.84,OAK,Basis.IDENTITY,22)
 c.box(Vector3(2.810,1.98,1.69),Vector3(2.165,.105,.066),DARK)
 # A hand-lettered enamel strip on the old timber counter.
 var board=Vector3(-1.59,.405,3.565)
 c.box(board,Vector3(4.03,.432,.034),OAK)
 c.box(board+Z*.02,Vector3(3.984,.39,.014),DARK)
 for sign0 in [-1.,1.]:
  c.box(board+U*.168*sign0+Z*.029,Vector3(3.919,.009,.004),GOLD)
  c.box(board+X*1.96*sign0+Z*.029,Vector3(.009,.34,.004),GOLD)
 var names=["പുട്ടും കടലയും","ദോശ ചമ്മന്തി","ഇഡ്ഡലി സാമ്പാർ","അപ്പം സ്റ്റൂ"]
 var fallback=["Puttu & Kadala","Dosa & Chammanthi","Idli & Sambar","Appam & Stew"]
 for j in 4:
  var p=board+X*(j-1.5)*.964+Z*.036
  _print(p,names[j],fallback[j],.876,.00291,CHALK)
  if j!=3:c.box(p+X*.482,Vector3(.047,.047,.004),GOLD,Basis(Z,PI*.25))
 _wear(board+Z*.031,3.977,.385,INK,Basis.IDENTITY,45)
 # The counter fascia has worn through to bare timber near the hinges.
 _wear(Vector3(-1.57,.408,3.543),4.482,.577,Color("a37947"),Basis.IDENTITY,92)
 for x in [-3.72,-2.76,-1.82,-.89,.03,.57]:
  for h in [.048,.767]:
   var p=Vector3(x,h,3.545)
   metal.rod(p,p+Z*.009,.012,IRON)
 for z in [-2.716,-1.1,.577,1.64,2.616]:
  c.box(Vector3(0,2.487,z),Vector3(8.087,.134,.108),INK)
  c.box(Vector3(0,2.418,z),Vector3(8.087,.017,.107),OAK)
 # Laminated louvres and timber shadow lines on the shop shutter rails.
 for x in [-3.956,1.831,3.89]:
  c.box(Vector3(x,1.196,1.348),Vector3(.107,2.38,.068),OAK)
 for i in 34:
  var p=Vector3(-3.947+i*.233,2.538,-.708)
  c.box(p,Vector3(.017,.021,4.38),INK)

func _sign():
 # Hand-painted hanging board, enamel pinstriping and iron eyes.
 var p=Vector3(-.16,2.133,3.51)
 c.box(p,Vector3(2.78,.564,.067),INK)
 c.box(p+Z*.038,Vector3(2.745,.534,.023),PAPER)
 for d in [-1.,1.]:
  c.box(p+U*d*.231+Z*.051,Vector3(2.675,.015,.005),RED)
  c.box(p+X*d*1.322+Z*.051,Vector3(.015,.47,.005),RED)
  var top=p+X*d*1.125+U*.296
  metal.ring(top,X,U,.037,.008,IRON,12)
  metal.rod(top+U*.034,top+U*.107-Z*.513,.008,IRON)
  var bolt=p+X*d*1.295+Z*.059
  for k in [-1.,1.]:metal.rod(bolt+U*k*.204,bolt+U*k*.204+Z*.007,.01,IRON)
 _wear(p+Z*.055,2.696,.51,OAK,Basis.IDENTITY,80)
 var tag=_label(p+U*.006+Z*.064,"രാജന്റെ ചായക്കട","RAJAN'S TEA SHOP",.00512,INK)
 tag.pixel_size=minf(tag.pixel_size,1.84/tag.font.get_string_size(tag.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tag.font_size).x)
 tag.visibility_range_end=81.
 tag.shaded=false
 # Small painted cup and two wisps on either end.
 for j in [-1.,1.]:
  var cup=p+X*1.083*j-U*.05+Z*.058
  c.face(cup-X*.086+U*.049,cup-X*.059-U*.058,cup+X*.059-U*.058,cup+X*.086+U*.049,RED)
  c.rod(cup-X*.101-U*.076,cup+X*.101-U*.076,.009,RED)
  c.ring(cup+X*.078,U,X,.035,.007,RED,13)
  for k in [-1.,1.]:
   var last=cup+U*.059+X*.024*k
   for i in 5:
    var end=last+U*.018+X*.013*sin(i*1.37)
    c.rod(last,end,.006,RED,.005,4)
    last=end

func _boiler():
 # Vertical brass samovar. The darkened firebox, ash vent, latch, handles,
 # spigot and centre flue are modelled separately from the tea kettle.
 # The closing planks come down across the counter at night. Store the
 # whole urn with the outdoor jars so the tap cannot protrude through them.
 var fittings=metal
 var joinery=c
 metal=Craft.new()
 c=Craft.new()
 metal.material.metallic=.39
 metal.material.roughness=.31
 metal.anatomical=true
 var p=Vector3(.538,.86,3.208)
 var br=Color("c78d43")
 metal.rod(p,p+U*.042,.158,IRON,.138,24)
 metal.rod(p+U*.042,p+U*.17,.138,OAK,.138,24)
 for i in 11:
  var part=Basis(U,(i-5)*.33)
  metal.box(p+part.z*.138+U*.107,Vector3(.025,.067,.01),INK,part)
  metal.box(p+part.z*.144+U*.103,Vector3(.017,.038,.005),RED,part)
 var bottom=p+U*.172
 metal.rod(bottom,p+U*.219,.135,br,.178,28)
 metal.rod(p+U*.219,p+U*.522,.178,br,.179,28)
 metal.rod(p+U*.522,p+U*.596,.178,br,.116,28)
 metal.rod(p+U*.595,p+U*.61,.119,IRON,.106,22)
 for h in [.208,.233,.255,.492,.521]:
  metal.ring(p+U*h,X,Z,.179 if h>.21 else .175,.005,Color("efbc68"),28)
 for s in [-1,1]:
  var mount=p+X*.179*s+U*.441
  metal.rod(mount,mount+X*.044*s,.022,IRON)
  c.rod(mount+X*.044*s-Z*.091,mount+X*.044*s+Z*.091,.022,INK,.023,12)
 var tap=p+Z*.177+U*.309
 metal.rod(tap,tap+Z*.083,.017,TIN)
 metal.rod(tap+Z*.075-U*.036,tap+Z*.075+U*.053,.012,TIN)
 c.rod(tap+Z*.075+U*.06,tap+Z*.075+U*.06-X*.057,.013,IRON)
 metal.rod(p+U*.61,p+U*.682,.045,TIN)
 metal.ring(p+U*.682,X,Z,.045,.005,IRON,22)
 metal.rod(p+U*.682,p+U*.683,.04,INK)
 metal.flush(shop.shopfront).visibility_range_end=28.
 c.flush(shop.shopfront).visibility_range_end=28.
 metal=fittings
 c=joinery
 var wisps=Craft.new()
 wisps.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 wisps.material.albedo_color=Color(1.,.99,.95,.105)
 wisps.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for i in 3:
  for k in 6:
   var a=k/6.
   var v=Vector3(.024*sin(i+k*.85),a*.126,.019*cos(i+k*.51))
   var r=.021*(1.-a*.5)
   wisps.egg(v,Vector3(r,.024,r),CHALK,6,4)
  var w=wisps.flush(shop.shopfront)
  w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  w.visibility_range_end=15.
  steam.append(w)

func _interior():
 # Above the counter, an exposed black supply wire reaches paired
 # porcelain cleats. A cream line separates red oxide from the limewash.
 for i in 6:
  var a=Vector3(-3.82+1.209*i,2.264,-2.856)
  c.rod(a-Z*.066,a,.022,CHALK,.022,9)
  for s in [-1.,1.]:
   var last=a+U*.012*s+Z*.006
   for k in range(1,8):
    var pt=a+X*1.209*(k/7.)+U*(.012*s-.081*sin(k*PI/7.))+Z*.006
    c.rod(last,pt,.0045,INK,-1,4)
    last=pt
 # Narrow grime edges at doorways and on the lower wall.
 _wear(Vector3(0,.502,-2.863),7.96,.671,Color("8f865d"),Basis.IDENTITY,97)
 _wear(Vector3(-.1,2.39,-2.895),7.7,.129,Color("9d8054"),Basis.IDENTITY,103)
 for i in 2:
  var facing=Basis(U,(PI*.5 if i==0 else -PI*.5))
  _wear(Vector3(-3.993 if i==0 else 3.993,.532,-.736),4.11,.687,Color("877651"),facing,56)
 # Receipts and the owner's cloth-bound account book, at the back of
 # the pass, clear of the travelling tray and Rajan's pouring hand.
 var at=Vector3(-1.187,1.381,1.328)
 var b=Basis(U,-.143)
 c.box(at+U*.016,Vector3(.297,.032,.185),PAPER,b)
 for d in [.001,.034]:c.box(at+U*d,Vector3(.305,.004,.193),RED,b)
 c.box(at+U*.037,Vector3(.304,.002,.012),GOLD,b)
 c.rod(at+U*.041-b.x*.043-b.z*.017,at+U*.041+b.x*.095-b.z*.062,.0054,INK,-1,6)
 for i in 8:
  var q=Vector3(-.874+.062*i,1.42,1.241)
  c.box(q,Vector3(.047,.074,.021),JADE.darkened(.2))
  c.box(q-Z*.012,Vector3(.039,.054,.007),PAPER)
  c.box(q-Z*.016+U*.013,Vector3(.032,.017,.003),RED)
  c.box(q-Z*.016-U*.011,Vector3(.022,.005,.003),INK)
  c.rod(q+U*.039,q+U*.062,.011,JADE,.010,8)
  c.rod(q+U*.061,q+U*.069,.013,RED)
 # Blackened backsplash behind the stove, bounded by a timber rail.
 c.box(Vector3(4.012,1.459,-1.541),Vector3(.037,1.226,2.672),Color("67533c"))
 for i in 5:
  var p=Vector3(3.99,.978+.195*i,-1.54)
  c.box(p,Vector3(.013,.19,2.64),Color("78634c").darkened(i*.047))
  for j in 6:
   var shift=Vector3(0.,0.,-.98+.371*j+(i%2)*.13)
   c.box(p+shift-X*.007,Vector3(.004,.178,.006),INK)
 # Varnished rafters and a simple ceiling rose.
 for z in [-1.992,.812]:
  var p=Vector3(0,2.413,z)
  c.box(p,Vector3(8.036,.15,.103),OAK)
  c.box(p-U*.079,Vector3(8.036,.014,.115),INK)
  for j in [-1.,1.]:
   var a=p+X*3.932*j
   c.rod(a-U*.386,a-X*.385*j,.047,OAK,.052,6)
 for u in [-2.72,2.72]:
  var p=Vector3(u,2.476,-.81)
  c.rod(p,p+U*.088,.079,IRON,.106,16)
  metal.ring(Vector3(u,2.022,-.81),X,Z,.164,.007,DARK,28)

func _fan():
 var pt=Vector3(.119,2.19,-.781)
 metal.rod(pt+U*.103,pt+U*.348,.013,IRON)
 metal.rod(pt+U*.29,pt+U*.348,.057,IRON,.091,17)
 metal.rod(pt+U*.004,pt+U*.079,.119,OAK,.109,22)
 metal.ring(pt+U*.013,X,Z,.119,.005,GOLD,23)
 metal.rod(pt-U*.036,pt+U*.006,.071,IRON,.113,22)
 metal.rod(pt-U*.036,pt-U*.038,.041,GOLD)
 var blades=Craft.new()
 for j in 3:
  var r=Basis(U,j*TAU/3.)
  blades.box(r.x*.172,Vector3(.163,.016,.048),INK,r)
  var axis=r*Basis(X,.103)
  blades.box(r.x*.388,Vector3(.41,.012,.103),Color("623b26"),axis)
  blades.box(r.x*.535,Vector3(.021,.014,.105),GOLD,axis)
  blades.box(r.x*.557,Vector3(.005,.014,.105),GOLD,axis)
 fan=blades.flush(shop.shell,pt)
 fan.name="CeilingFan"
 fan.visibility_range_end=14.

func _tea_case():
 # A narrow glazed display set into the existing street-facing rack.
 # Two steel trays, one of them filled only at evening tea.
 var p=Vector3(-.974,1.105,1.807)
 for y in [0.,.18,.344]:
  c.box(p+U*y,Vector3(1.308,.018,.293),OAK)
  metal.box(p+U*y+Z*.147,Vector3(1.308,.007,.019),GOLD)
 for x in [-.642,0.,.642]:
  c.box(p+X*x+U*.174+Z*.136,Vector3(.021,.334,.026),OAK)
 var front=Craft.new()
 front.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 front.material.albedo_color.a=.16
 front.material.roughness=.25
 var left=p-X*.642+U*.008+Z*.138
 var right=left+X*1.284
 front.face(left,right,right+U*.331,left+U*.331,Color("add1ce"))
 front.flush(shop.shell).visibility_range_end=14.
 for i in 2:
  var seat=p+U*(.019+.182*i)
  metal.box(seat,Vector3(1.18,.012,.252),TIN)
  metal.box(seat+Z*.121+U*.008,Vector3(1.18,.016,.011),TIN)
 # Low stacks of tea biscuits alongside the darker sweet unda.
 for i in 5:
  for j in 2:
   var q=p+X*(-.501+.095*i)+Z*(.1*j-.05)+U*.025
   for k in range(4+posmod(i*3+j,5)):
    var edge=q+U*(k*.013)+X*.003*sin(i*k)
    c.rod(edge,edge+U*.011,.038,Color("d48834").lightened(.1*rng.randf()),.037,11)
    c.rod(edge+U*.011,edge+U*.012,.034,GOLD,.035,11)
 for i in 6:
  for j in 3:
   var mid=p+X*(.051+i*.094)+Z*((j-1)*.076)
   c.egg(mid+U*.057,Vector3(.037,.032,.035),Color("9f4e20").lightened(.11*rng.randf()),8,5)
   if i!=5 and j!=2:
    c.egg(mid+Vector3(.047,.093,.038),Vector3(.036,.031,.035),Color("b96020").darkened(.15*rng.randf()),8,5)
 var snacks=Craft.new()
 var meals=preload("res://refreshments.gd").new()
 for i in 3:meals._fritter(snacks,i)
 fry=Node3D.new()
 fry.name="EveningFritters"
 shop.shell.add_child(fry)
 var origin=snacks.flush(fry)
 for i in 14:
  var f=origin if i==0 else origin.duplicate()
  if i!=0:fry.add_child(f)
  f.position=p+X*(.217*((i%5)-2))+Z*(floori(i/5.)-1)*.063+U*.204
  f.rotation.y=sin(i*3.)*.075
  f.visibility_range_end=11.

func _mural():
 # A locally painted two-ink tea advertisement. Artwork is built up in thin
 # layers like the stencils used for the hill ranges and the plucker's field.
 var p=Vector3(1.067,1.691,-2.866)
 c.box(p,Vector3(1.641,.787,.027),RED)
 p+=Z*.017
 c.box(p,Vector3(1.598,.747,.009),CHALK)
 p+=Z*.006
 c.box(p+U*.087,Vector3(1.558,.538,.003),Color("e9bf70"))
 var sun=p+X*.379+U*.164+Z*.003
 c.rod(sun,sun+Z*.001,.131,Color("cc5533"),-1,27)
 for j in range(-3,4):
  var ray=Basis(Z,j*.31)
  c.box(sun+ray.y*.164,Vector3(.005,.035,.002),RED,ray)
 for j in 3:
  var tint=[Color("73906c"),Color("477761"),Color("1f5347")][j]
  var last
  for i in range(42):
   var x=-.775+i*(1.55/41.)
   var y=cos(x*5.71+j*2.16)*.062+sin(x*8.55-j*.77)*.039+.113-.118*j
   y=maxf(y,-.245)
   var q=p+X*x+U*y+Z*(.005+j*.002)
   if last!=null:
    var l=q
    var r=last
    l.y=p.y-.256
    r.y=l.y
    c.face(r,l,q,last,tint)
   last=q
 # Hand-picked leaf emblem
 var stem=p+X*.47-U*.182+Z*.011
 for j in [-1,1]:
  var d=Vector3(j*.131,.113,0.)
  c.face(stem,stem+U*.08+X*.044*j,stem+d,stem+X*.097*j+U*.041,Color("afbb53"))
  c.rod(stem+Z*.002,stem+d*.81+Z*.002,.003,CHALK)
 c.rod(stem-U*.027,stem+U*.073,.002,CHALK)
 var caption=p-U*.272+Z*.023
 c.box(caption,Vector3(1.557,.16,.012),RED)
 _label(caption+Z*.01,"മലനാട്   ചായപ്പൊടി","MALANAD TEA",.00224,CHALK)
 _label(p-X*.308+U*.234+Z*.012,"നല്ല ചായ","FRESH TEA",.00256,DARK)
 _wear(p+Z*.034,1.546,.667,Color("cebf94"),Basis.IDENTITY,21)
 # Each side of the clock gets its own nail and hanging wire.
 for x in [0.495,1.655]:
  metal.rod(Vector3(x,2.084,-2.857),Vector3(x,2.247,-2.866),.004,IRON)
 # Two hand-painted re-release bills. Screen-printed motifs, no actor art.
 # The serving window ends at 1.292. Mount the board on the end
 # stile, stopping short of the doorpost at 1.728 and the sill.
 c.box(Vector3(1.237,1.724,1.633),Vector3(.892,.669,.034),OAK)
 for i in 2:
  var anchor=Vector3(1.023+.427*i,1.724,1.666)
  var n=c.vertices.size()
  var first=shop.shell.get_child_count()
  _bill(anchor,i)
  for j in range(n,c.vertices.size()):
   c.vertices[j]=anchor+(c.vertices[j]-anchor)*Vector3(.763,.763,1.)
  for j in range(first,shop.shell.get_child_count()):
   var label=shop.shell.get_child(j)
   if label is Label3D:
    label.position=anchor+(label.position-anchor)*Vector3(.763,.763,1.)
    label.pixel_size*=.763

func _print(p,ml,en,width,size,tint):
 var label=_label(p,ml,en,size,tint)
 var font=label.font if label.font else ThemeDB.fallback_font
 var pixels=font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x
 label.pixel_size=minf(size,width/maxf(pixels,1.))
 label.visibility_range_end=12.
 label.cast_shadow=0

func _bill(wall,ship):
 var a=wall+Z*.012
 var ink=Color("6d2228") if ship else Color("1b485c")
 var base=Color("e3c089") if ship else Color("e6d3af")
 var mid=Color("c35430") if ship else Color("58888c")
 var bright=Color("e9a344") if ship else Color("cc5260")
 c.box(wall,Vector3(.536,.814,.020),base)
 c.box(a,Vector3(.506,.777,.002),ink)
 c.box(a+U*.063+Z*.002,Vector3(.482,.474,.002),bright if ship else Color("a2c5af"))
 _print(a+U*.342+Z*.013,"ഇന്ന്  •  ശ്രീ തീയറ്റർ","SREE  •  TODAY",.442,.00104,CHALK)
 var picture=a+U*.063+Z*.005
 var solar=picture+X*(.078 if ship else -.104)+U*.116
 c.rod(solar,solar+Z*.001,.09,Color("f9dd8e") if ship else CHALK,-1,25)
 for row in 3:
  var shade=[mid,ink.lightened(.19),ink][row]
  var base_y=-.011-.084*row
  var last=picture-X*.241+U*base_y+Z*(.003+.002*row)
  for j in range(1,14):
   var next=picture+X*(-.241+.482*j/13.)+Z*(.003+.002*row)
   var y=base_y+(.018*sin(j*2.31+row) if ship else .096*sin(j*.67+row*.85)+.04)
   next+=U*y
   var dy=picture.y-.237
   c.face(last,Vector3(last.x,dy,last.z),Vector3(next.x,dy,next.z),next,shade)
   last=next
 if ship:
  var foot=picture-U*.084+Z*.011
  c.face(foot-X*.218+U*.038,foot-X*.136-U*.049,foot+X*.128-U*.034,foot+X*.206+U*.018,INK)
  for i in 2:
   var mast=foot+X*(i*.142-.08)
   var top=mast+U*(.295 if i==0 else .236)
   c.rod(mast,top,.005,INK,.003,6)
   for s in [-1,1]:
    var v=X*s*(.102 if s==-1 and i==0 else .065)
    c.face(top+U*-.023,mast+U*.055,mast+U*.039+v,top-U*.135+v*.76,CHALK if s>0 else RED)
   c.face(top,top+X*.086-U*.014,top+X*.025-U*.036,top-U*.031,RED)
  for j in 6:
   var p=foot-U*(.071+.014*j)+X*(.094*sin(j*4.))
   c.box(p,Vector3(.181-.013*j,.004,.001),mid if j%2==0 else base)
 else:
  for j in 3:
   var foot=picture-U*.229+X*(.041*j-.039)+Z*.01
   var blossom=foot+X*(j*.116-.11)+U*(.308-.117*absf(j-1))
   c.rod(foot,blossom,.004,Color("78a276"),.002,5)
   for k in 7:
    var theta=k*TAU/7.+j
    var d=Vector3(cos(theta),sin(theta),0.)
    var tangent=Vector3(-sin(theta),cos(theta),0.)
    var tip=blossom+d*(.072 if j==1 else .056)
    c.face(blossom,blossom+d*.025+tangent*.029,tip,blossom+d*.039-tangent*.016,bright.lightened(.048*k))
   c.rod(blossom,blossom+Z*.004,.022,Color("f9d78d"),-1.,9)
 _wear(a+Z*.023,.52,.80,base,Basis.IDENTITY,20)
 var title=a-U*.239+Z*.028
 if ship:_print(title,"പടയോട്ടം","PADAYOTTAM",.447,.00208,Color("ffdc76"))
 else:
  _print(title+U*.03,"മഞ്ഞിൽ വിരിഞ്ഞ","MANJIL VIRINJA",.462,.00138,CHALK)
  _print(title-U*.032,"പൂക്കൾ","POOKKAL",.365,.0016,Color("ffb5a4"))
 c.box(a-U*.346+Z*.008,Vector3(.485,.068,.003),base)
 _print(a-U*.347+Z*.024,"6.30  •  9.30" if ship else "2.30  •  4.30","6.30  •  9.30" if ship else "2.30  •  4.30",.434,.00102,ink)
 var corner=a+Vector3(.267,-.406,.029)
 c.face(corner-X*.055,corner-X*.05+U*.044,corner+U*.056,corner-X*.042+U*.042,CHALK)

func _reading():
 # The same printed edition is open at the free end of the guest table.
 preload("res://newspaper.gd").copy(shop.shell,Vector3(shop.DESKS[1]-.11,.767,-.55),.76,Basis(U,.191)*Basis(X,-PI*.5))
 # Water rings, corners repaired with thin brass plates.
 for u in shop.DESKS:
  for j in range(3):
   var old=Vector3(u-.125+.062*cos(j+u),.7607,-.719+.101*sin(j+u))
   c.ring(old,X,Z,.034,.0011,OAK.lightened(.088),18)
  for s in [-1.,1.]:
   var end=Vector3(u+s*.598,.733,-.378)
   metal.box(end,Vector3(.132,.024,.007),GOLD.darkened(.37))
   for k in [-1.,1.]:metal.rod(end+X*.043*k,end+X*.043*k+Z*.006,.004,IRON)
 # Cotton tea towel over the side of the kitchen rail.
 var cloth=Vector3(3.898,1.649,-1.038)
 for i in 11:
  var at=cloth+Z*(i-5)*.021-X*(.014*cos(i*1.404)+.031)
  var col=Color("a64734") if i in [1,3,7,9] else Color("e2b776")
  c.box(at-U*.169,Vector3(.01,.379,.023),col)
  c.box(at-U*.301-X*.006,Vector3(.004,.018,.023),RED)
  c.box(at-U*.329-X*.006,Vector3(.004,.005,.023),RED)
  c.rod(at-U*.353,at-U*(.378+.007*sin(i*4.)),.002,CHALK)
