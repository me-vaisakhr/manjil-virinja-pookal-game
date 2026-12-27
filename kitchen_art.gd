extends RefCounted
# Everything lives in shop floor coordinates. A single mesh per group of
# stationary vessels keeps the close-up fittings cheap in the street view.
const Craft=preload("res://craft.gd")
const Food=preload("res://refreshments.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const IRON=Color("24201e")
const STEEL=Color("9b9c90")
const TIN=Color("756f63")
const BRASS=Color("ae7c3f")
const WOOD=Color("623220")
const CHALK=Color("f6e5b9")
const TEAL=Color("215b50")
const CLAY=Color("9a4430")
const TOP=.855
const PAN=Vector3(3.692,1.02,-2.238)
const BATTER=Vector3(3.636,1.011,-2.617)
const RACK=Vector3(3.653,1.084,-.811)
const MAKER=Vector3(3.685,1.057,-.475)
const POT={"idli":Vector3(3.61,.993,-1.38),"dosa":Vector3(3.862,.968,-1.38),"puttu":Vector3(3.61,.992,-1.124),"appam":Vector3(3.862,.995,-1.124)}
const IDLIS=[Vector3(-.064,0,.052),Vector3(.056,0,.054),Vector3(-.059,0,-.064),Vector3(.061,0,-.063)]

static func dress(shop):
 var b=shop.c
 var m=shop.metal
 # Faded sea-green tiles, oxide grout and smoke stains over the wood fire.
 for j in 16:
  for i in 6:
   var p=Vector3(3.964,.944+i*.163,-2.75+j*.163)
   var soot=exp(-pow((p.z+2.24)/.38,2))*exp(-i*.35)
   var col=Color("649383") if i in [0,4] else Color("e3c999")
   b.box(p,Vector3(.009,.158,.158),col.darkened(.10+.06*sin(j*7+i*3)+.58*soot))
   if i==4:
    b.box(p-X*.006,Vector3(.005,.044,.044),CHALK,Basis(X,PI/4))
    b.box(p-X*.01,Vector3(.004,.023,.023),TEAL,Basis(X,PI/4))
 # Glazed bharanis with dark shoulders, painted bands and tied cotton lids.
 for j in 3:
  var p=Vector3(2.45-j*.246,.86,-2.669)
  b.rod(p,p+U*.191,.086,CHALK,.099,22)
  b.rod(p+U*.19,p+U*.24,.099,WOOD,.073,22)
  b.rod(p+U*.24,p+U*.264,.075,WOOD,.078,22)
  b.rod(p+U*.265,p+U*.27,.096,Color("e6ca94"),.082,14)
  b.ring(p+U*.247,X,Z,.078,.004,BRASS,18)
  for h in [.04,.13,.151]:b.rod(p+U*h,p+U*(h+.008),.1,[CLAY,TEAL,WOOD][j],-1.,22)
 # A coconut scraper, halves and woven winnowing tray on the prep ledge.
 var p=Vector3(3.064,.925,-2.814)
 for j in 19:
  b.ring(p+U*.58,X,U,.015+.011*j,.006,Color("ac702e").lightened(.15*(j%2)),22)
 for x in [-.11,.10]:
  var at=p+X*x+Z*.089
  b.egg(at,Vector3(.091,.087,.084),WOOD,12,7)
  b.rod(at,at+Z*.057,.082,CHALK,.077,16)
  b.rod(at+Z*.057,at+Z*.058,.053,Color("8e6341"),-1,16)
 b.box(p-U*.034+Z*.13,Vector3(.518,.063,.26),WOOD)
 # Strings of sun-dried chillies beside a brass oil flask.
 for j in 2:
  var a=Vector3(3.385+j*.135,1.99,-2.72)
  b.rod(a,a-U*.46,.004,WOOD)
  for k in 15:
   var t=a-U*(.095+k*.023)
   var d=Z.rotated(U,k*2.39+j)*.057-U*.051
   b.rod(t,t+d*.46,.003,Color("826b22"))
   b.rod(t+d*.46,t+d,.012,Color("aa2814").lightened(.09*(k%3)),.003,6)
 # Folded check cloth draped over the edge of the stove.
 p=Vector3(3.444,.697,-1.958)
 b.box(p,Vector3(.014,.331,.147),CHALK)
 b.box(p+Vector3(.076,.163,0),Vector3(.158,.01,.147),CHALK)
 for k in range(-3,4):b.box(p-X*.008+Z*k*.019,Vector3(.002,.328,.004),CLAY)
 for k in range(-7,8):b.box(p-X*.009+U*k*.021,Vector3(.002,.004,.147),CLAY)
 for j in 6:
  var q=Vector3(3.447,.559,-2.61+j*.418)
  m.ring(q,Z,U,.033,.005,BRASS,12)
  m.rod(q+U*.021,q+U*.021+X*.044,.011,BRASS)

static func _stove(b,p,r):
 # Tapered fired-clay surround with an open mouth on the cook's side.
 var o=Vector3(p.x,TOP,p.z)
 var h=p.y-TOP-.025
 for i in range(3,29):
  var a=-X.rotated(U,i*TAU/32.)
  var d=-X.rotated(U,(i+1)*TAU/32.)
  var col=CLAY.darkened(.14+.06*sin(i*2.3))
  b.face(o+a*r,o+d*r,o+d*(r-.018)+U*h,o+a*(r-.018)+U*h,col)
  b.face(o+a*(r-.018)+U*h,o+d*(r-.018)+U*h,o+d*(r-.052)+U*h,o+a*(r-.052)+U*h,IRON)
  b.face(o+a*(r-.052),o+a*(r-.052)+U*h,o+d*(r-.052)+U*h,o+d*(r-.052),IRON)
 for j in 3:
  var q=o+X.rotated(U,j*TAU/3.)*(r-.038)
  b.rod(q+U*(h-.012),q+U*(h+.022),.025,IRON,.022)
 for j in [-1,0,1]:
  var log_end=o-X*(r+.046-abs(j)*.022)+Z*j*.036+U*.019
  b.rod(log_end,o+U*.031+Z*j*.016,.018,WOOD,.014,8)
  b.rod(log_end-X*.003,log_end,.015,Color("ba7942"),-1,8)
 for j in 13:
  b.egg(o+U*.05+X.rotated(U,j*2.4)*r*.49,Vector3(.028,.014,.023),Color("4a2419"),6,3)

# Uneven soot, heat tint and short scrub marks around each curved belly.
# The original lip and lid radii remain the animation contact points.
static func _seasoned(b,base,h,r0,r1,metal):
 var bands=[0.,.13,.37,.79,1.]
 var tones=[Color("241f1b"),Color("463429").lerp(metal,.22),metal.darkened(.25),metal.darkened(.12)]
 for j in 24:
  var a=X.rotated(U,TAU*j/24.)
  var z=X.rotated(U,TAU*(j+1)/24.)
  for k in 4:
   var v=bands[k]
   var w=bands[k+1]
   var low=base+U*h*v
   var high=base+U*h*w
   var lower=lerpf(r0,r1,v)
   var upper=lerpf(r0,r1,w)
   var tone=tones[k].darkened(.06+.059*sin(j*5.32+k))
   if k==2 and sin(j*2.66+base.z*7.)>.28:tone=tones[1].lerp(tone,.52)
   b.face(low+a*lower,low+z*lower,high+z*upper,high+a*upper,tone)
  if j%3==1:
   var v=.47+.24*sin(j*1.21)
   var p=base+U*h*v
   var r=lerpf(r0,r1,v)+.0009
   b.rod(p+a*r,p+z*r+U*.001,.00085,metal.lightened(.06),-1,4)

static func _pot(b,p,r,col):
 var bottom=Vector3(p.x,TOP,p.z)
 var h=p.y-TOP
 _seasoned(b,bottom,h*.55,r*.69,r,col)
 b.rod(bottom+U*h*.55,p-U*.012,r,col.darkened(.09),r*.88,24)
 b.ring(bottom+U*h*.558,X,Z,r,.0025,col.darkened(.4),24)
 b.rod(p-U*.013,p,r*.88,col.darkened(.45),r*.878,24)
 b.ring(p+U*.003,X,Z,r*.9,.006,col.lightened(.16),24)
 for i in [-1,1]:b.ring(p-U*.019+X*i*r*.925,X,U,.019,.003,col,12)

static func fixtures(parent):
 var b=Craft.new()
 _stove(b,PAN,.178)
 _stove(b,Vector3(RACK.x,.924,RACK.z),.148)
 _stove(b,Vector3(MAKER.x,.923,MAKER.z),.115)
 b.rod(PAN-U*.017,PAN,.171,IRON,.19,40)
 b.ring(PAN,X,Z,.188,.005,Color("423e39"),36)
 for j in [-1,1]:
  b.ring(PAN+Z*.193*j,X,Z,.031,.007,IRON,16)
 # Oil speckles, small scratches and concentric seasoning on cast iron.
 for j in 110:
  var p=PAN+Z.rotated(U,j*2.4)*(.18*sqrt(j/110.))
  b.egg(p,Vector3(.003,.0004,.0012),Color("494138"),4,2)
 for id in POT:
  var p=POT[id]
  if id=="puttu":_pot(b,p,.109,CLAY)
  b.rod(p-U*.001,p+U*.001,.091,Food.SAUCE[id],.091,28)
  Food.garnish(b,p+U*.002,id,.087)
  if id=="puttu":
   for j in 55:
    b.egg(p+Z.rotated(U,j*2.4)*(.083*sqrt(j/55.))+U*.002,Vector3(.007,.005,.007),Color("481e14").lightened(.044*(j%3)),6,4)
 b.rod(BATTER-U*.006,BATTER+U*.0015,.105,Color("fff5df"),-1,26)
 b.flush(parent).visibility_range_end=21.
 b=Craft.new()
 b.anatomical=true
 b.material.roughness=.57
 b.material.metallic=.38
 _pot(b,BATTER,.122,STEEL)
 for id in ["idli","appam","dosa"]:_pot(b,POT[id],.107,BRASS if id=="idli" else STEEL)
 _seasoned(b,RACK-U*.16,.143,.128,.153,TIN)
 b.ring(RACK-U*.015,X,Z,.151,.008,STEEL,28)
 b.rod(RACK-U*.014,RACK,.146,TIN,.143,32)
 b.rod(RACK,RACK+U*.053,.008,STEEL)
 for offset in IDLIS:
  b.ring(RACK+offset,X,Z,.05,.003,STEEL,16)
 for i in 30:
  var p=RACK+X.rotated(U,i*TAU/30.)*.126
  b.rod(p,p+U*.001,.003,IRON,-1,6)
 for j in [-1,1]:b.ring(RACK-U*.057+Z*.161*j,Z,U,.027,.006,IRON,14)
 _seasoned(b,MAKER-U*.136,.075,.086,.117,TIN)
 b.rod(MAKER-U*.061,MAKER,.117,STEEL,.041,28)
 b.ring(MAKER,X,Z,.042,.004,BRASS,20)
 b.flush(parent).visibility_range_end=21.

static func moving(parent):
 var parts={}
 var b=Craft.new()
 b.material.metallic=.38
 b.material.roughness=.55
 b.rod(O,U*.039,.154,STEEL,.13,32)
 b.rod(U*.039,U*.064,.13,STEEL,.06,32)
 b.rod(U*.064,U*.068,.06,STEEL,.013,30)
 b.rod(U*.068,U*.094,.013,IRON,.025,16)
 b.ring(U*.003,X,Z,.152,.006,TIN,30)
 parts.lid=b.flush(parent,RACK)
 var kit=Food.new()
 for i in 4:
  var cake=Craft.new()
  kit._food(cake,"idli",0,false)
  parts["cake"+str(i)]=cake.flush(parent,RACK+IDLIS[i]+Vector3(.078,-.007,.019))
 # Hollow mouth and dark inner wall, with the brass rim above the bore.
 kit._lathe(b,O,[Vector2(.038,0.),Vector2(.039,.259),Vector2(.034,.259)],STEEL)
 kit._lathe(b,O,[Vector2(.034,.259),Vector2(.033,.045),Vector2(0.,.045)],IRON)
 for j in 18:
  var a=X.rotated(U,j*2.4)
  var p=U*(.056+.008*j)
  b.rod(p+a*.039,p+a.rotated(U,.31)*.039+U*.003,.0009,TIN,-1,4)
 for y in [.011,.041,.228,.257]:
  b.ring(U*y,X,Z,.039,.003,BRASS,24)
 for y in [.045,.207]:b.rod(U*y-X*.034,U*y-X*.085,.006,BRASS)
 b.rod(-X*.085+U*.036,-X*.085+U*.219,.015,WOOD,-1,10)
 parts.tube=b.flush(parent,MAKER)
 b.rod(O,U*.013,.043,TIN,.036,20)
 b.rod(U*.013,U*.024,.036,STEEL,.009,20)
 b.rod(U*.024,U*.04,.01,IRON,.014,12)
 parts.cap=b.flush(parent,MAKER+U*.259)
 b.rod(O,U*.285,.004,WOOD,.006)
 b.rod(O,U*.006,.025,TIN)
 parts.pusher=b.flush(parent)
 # Wok, spatula, coconut-shell scoop and serving spoon.
 kit._lathe(b,O,[Vector2(0.,0.),Vector2(.059,.006),Vector2(.104,.025),Vector2(.145,.062),Vector2(.149,.06),Vector2(.106,.02),Vector2(.059,0.),Vector2(0.,-.004)],IRON,32)
 for side in [-1,1]:b.ring(Z*side*.155+U*.072,Z,U,.024,.005,IRON,16)
 parts.wok=b.flush(parent)
 b.box(O,Vector3(.118,.003,.079),TIN)
 b.rod(-X*.043,-X*.302+U*.088,.006,STEEL,.008,9)
 b.rod(-X*.207+U*.056,-X*.318+U*.093,.012,WOOD,.014,10)
 parts.blade=b.flush(parent)
 b.egg(O,Vector3(.042,.022,.042),Color("563726"),16,6)
 b.rod(-X*.028,-X*.228+U*.132,.006,WOOD,.009,9)
 parts.scoop=b.flush(parent)
 b.egg(O,Vector3(.042,.023,.042),STEEL,16,6)
 b.rod(-X*.034,-X*.202+U*.181,.006,STEEL,.009,9)
 parts.spoon=b.flush(parent)
 for id in POT:
  b=Craft.new()
  b.rod(O,U,.004,Food.SAUCE[id],.006,9)
  parts["stream_"+id]=b.flush(parent)
  b.rod(U*.013,U*.019,.031,Food.SAUCE[id],.036,16)
  parts["fill_"+id]=b.flush(parent)
 b=Craft.new()
 b.rod(O,U,.005,Color("fff2d7"),.008,10)
 parts.milk=b.flush(parent)
 b.rod(U*.012,U*.018,.031,Color("fff2d7"),.036,18)
 parts.spoonful=b.flush(parent)
 for pale in [true,false]:
  b=Craft.new()
  _roast(b,pale)
  parts["fresh" if pale else "golden"]=b.flush(parent)
 b=Craft.new()
 _lace(b)
 parts.appam=b.flush(parent)
 # Thin crossing flame sheets inside each clay mouth, below the pan.
 var flames=Node3D.new()
 parent.add_child(flames)
 for p in [PAN,RACK,MAKER]:
  var pivot=Node3D.new()
  flames.add_child(pivot)
  pivot.position=Vector3(p.x-.076,TOP+.028,p.z)
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://wood_fire.gdshader")
  var mesh=QuadMesh.new()
  mesh.size=Vector2(.195,.128 if p==PAN else .086)
  mesh.center_offset=U*(mesh.size.y*.5)
  mesh.material=mat
  for turn in [PI*.5,PI*.5-.65,PI*.5+.65]:
   var tongue=MeshInstance3D.new()
   tongue.mesh=mesh
   tongue.rotation.y=turn
   tongue.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   tongue.visibility_range_end=12.
   pivot.add_child(tongue)
 parts.fire=flames
 for key in parts:
  parts[key].name=key
  if parts[key] is GeometryInstance3D:parts[key].visibility_range_end=18.
 return parts

# A handle runs through the centre of each palm along local X. The curled
# fingers replace the ordinary open hand only during firm tool contact.
static func grip(parent,skin,side):
 var b=Craft.new()
 b.anatomical=true
 b.egg(Vector3(-.013,.019,.017*side),Vector3(.047,.022,.03),skin,12,8)
 for j in 4:
  var x=(j-1.5)*.017
  var prev=Vector3(x,.023,.015*side)
  for k in 5:
   var a=.43+k*.87
   var next=Vector3(x,.023*cos(a),-.022*side*sin(a))
   b.rod(prev,next,.009,skin,-1,8)
   b.egg(next,Vector3.ONE*.009,skin,8,5)
   prev=next
 var thumb=Vector3(.019,.003,.023*side)
 b.rod(Vector3(-.031,.02,.032*side),thumb,.014,skin,.012,10)
 b.egg(thumb,Vector3(.015,.013,.013),skin,8,5)
 var hand=b.flush(parent)
 hand.hide()
 return hand

static func _roast(b,pale):
 var col=Color("fff0cb") if pale else Color("d57920")
 b.rod(-U*.002,U*.002,.129,col,.129,48)
 for i in 5:
  var r=.027+i*.024
  var line=Color("e6c999") if pale else Color("f7b743")
  b.ring(U*.0021,X,Z,r,.0013,line,38)
 for j in 310:
  var a=Z.rotated(U,j*2.4)
  var p=a*(.128*sqrt(j/310.))+U*.0023
  var r=.001+.002*(.5+.5*sin(j*47.))
  var tint=Color("dcc394") if pale else [Color("b35313"),Color("f4ae40"),Color("8c3a12")][j%3]
  b.egg(p,Vector3(r,.00051,r),tint,5,2)
 for j in 60:
  var a=Z.rotated(U,j*TAU/60.)
  b.egg(a*.128,Vector3(.004,.0018,.006),col,6,3)
 b.rod(-U*.0025,-U*.002,.129,Color("be6019"),-1,48)

static func _lace(b):
 for j in 48:
  var a=Z.rotated(U,j*TAU/48.)
  var d=Z.rotated(U,(j+1)*TAU/48.)
  b.face(U*.017,a*.059+U*.011,d*.059+U*.011,U*.017,Color("fff8e3"))
  b.face(a*.059+U*.011,a*.124+U*.046,d*.124+U*.046,d*.059+U*.011,Color("f8dea4"))
  for k in 5:
   var r=.063+.056*fposmod(j*.313+k*.27,1.)
   b.egg(a*r+U*(.011+(r-.059)*.54),Vector3(.002,.0008,.002),Color("ce9948"),5,2)
