extends "res://workshop_parts.gd"

# The existing separate bonnet, rear access cover or grille swings clear.
# These are the actual original faces and their per-instance finishes.
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const HINGES={
 "taxi":[Vector3(0,.62,.908),-1.08,.977,"bonnet"],
 "saloon":[Vector3(0,.591,.855),-1.13,.915,"bonnet"],
 "lorry":[Vector3(0,1.315,2.264),-.96,1.00,"bonnet"],
 "goods":[Vector3(0,1.285,2.264),-.96,1.00,"bonnet"],
 "classic":[Vector3(0,1.137,2.253),-.99,1.00,"bonnet"],
 "matador":[Vector3(0,.592,2.219),-1.81,.18,"service flap"],
 "auto":[Vector3(0,.213,-1.25),1.94,.39,"engine cover"],
 "pinkauto":[Vector3(0,.235,-1.254),1.94,.39,"engine cover"],
 "bus":[Vector3(0,1.088,3.482),-1.66,.46,"grille"],
 "privatebus":[Vector3(0,1.136,3.51),-1.73,.51,"grille"]}
const BLACK=Color("191d1c")
const WIRE=Color("3d413c")
const IRON=Color("606e6e")
const CHROME=Color("b5b9aa")
const RUST=Color("88553a")
const RED=Color("a63721")
const BRASS=Color("c88332")
var lid
var prop
var bay
var key
var art
var opened=false
var amount=0.
var fan
var contact
var support
var q
var b

func attach(target,model):
 key=model
 art=target
 q=HINGES[key]
 lid=pivot(art,q[0],"ServiceCover")
 bay=pivot(art,Vector3.ZERO,"ServiceBay")
 detach(art,key,{"top":lid,"sheet":null})
 b=Craft.new()
 if key in ["auto","pinkauto"]:rear_engine()
 elif key=="matador":inspection_port()
 elif key in ["bus","privatebus"]:grille()
 else:bonnet()
 b.flush(bay)
 b=Craft.new()
 b.rod(Vector3.ZERO,Y,.006,IRON,.005,7)
 prop=b.flush(bay)
 b=null
 opened=true
 amount=0.
 advance(0.,null)

func hose(points,r,dye):
 for i in range(1,points.size()):
  b.rod(points[i-1],points[i],r,dye,-1,8)
  if i<points.size()-1:b.egg(points[i],Vector3.ONE*r,dye,7,5)

func battery(at:Vector3,size:float):
 b.box(at-Y*.075*size,Vector3(.199,.141,.241)*size,BLACK)
 b.box(at,Vector3(.207,.023,.25)*size,Color("333e42"))
 for j in 6:
  var cap=at+Vector3(0,.009,-.089+.036*j)*size
  b.rod(cap,cap+Y*.016*size,.012*size,BRASS)
 for side in [-1.,1.]:
  var p=at+Vector3(-.061,.019,.084*side)*size
  var dye=RED if side>0 else BLACK
  b.rod(p,p+Y*.022*size,.019*size,dye,-1,10)
  b.rod(p+Y*.022*size,p+Y*.026*size,.01*size,CHROME,-1,6)
  hose([p+Y*.012*size,p+Vector3(-.061,.032,0)*size,p+Vector3(-.072,-.106,.024)*size],.008*size,dye)

func make_fan(p,r):
 var blades=Craft.new()
 blades.rod(-Z*.021,Z*.024,r*.208,IRON,-1,12)
 for i in 6:
  var a=TAU*i/6.
  blades.box(Vector3(cos(a),sin(a),0.)*r*.56,Vector3(.87,.246,.055)*r,Color("948b64"),Basis(Z,a)*Basis(X,.36))
 fan=blades.flush(bay,p)

func bonnet():
 var sedan=key in ["taxi","saloon"]
 var base=q[0]
 var width=.55 if sedan else .429
 var z0=.981 if sedan else 2.33
 var z1=1.947 if key=="taxi" else (1.765 if sedan else 3.185)
 var y=.426 if sedan else (.963 if key=="classic" else 1.043)
 var z=(z0+z1)*.5
 var length=z1-z0
 var floor_y=y-.362
 b.box(Vector3(0,floor_y,z),Vector3(width*2.,.033,length+.15),BLACK)
 b.box(Vector3(0,y-.131,z0-.044),Vector3(width*2.,.47,.034),WIRE)
 for side in [-1.,1.]:
  b.box(Vector3(width*side,y-.158,z),Vector3(.029,.387,length+.068),WIRE)
  b.rod(Vector3(width*.72*side,y-.124,z0-.02),Vector3(width*.72*side,y-.083,z1-.03),.012,IRON)
 var block=Vector3(0,y-.135,z)
 b.box(block,Vector3(.36,.315,length*.634),Color("37524f"))
 b.box(block+Y*.152,Vector3(.325,.024,length*.67),IRON)
 b.box(block+Y*.192,Vector3(.207,.068,length*.628),Color("4f645f"))
 for i in range(4 if sedan else 6):
  var t=(i+.5)/(4. if sedan else 6.)-.5
  var v=block+Vector3(0,.172,length*.557*t)
  b.rod(v+X*.133,v+X*.133+Y*.021,.013,CHROME,-1,6)
  hose([v+X*.087,v+X*.224+Y*.012,v+X*.255-Y*.07,v+X*.23-Y*.206],.026,RUST)
  hose([v-X*.106,v-X*.157+Y*.034,block+Vector3(-.219,.151,-.085)],.006,BLACK)
  b.rod(v-X*.108,v-X*.108+Y*.024,.011,CHROME,-1,6)
 var coolant=Vector3(.21,y-.022,z1-.029)
 b.box(Vector3(0,y-.157,z1),Vector3(width*1.73,.307,.049),BLACK)
 for i in range(-14,15):
  b.box(Vector3(width*i*.058,y-.163,z1-.031),Vector3(.008,.293,.012),IRON)
 b.box(Vector3(0,y-.013,z1),Vector3(width*1.76,.04,.068),WIRE)
 b.rod(coolant,coolant+Y*.061,.031,BRASS,-1,12)
 b.rod(coolant+Y*.058,coolant+Y*.073,.037,CHROME,-1,12)
 hose([coolant-X*.085,coolant-X*.115-Z*.066+Y*.033,block+Vector3(.081,.135,length*.295)],.023,BLACK)
 battery(Vector3(-width*.692,y+.009,z-.111),.96 if sedan else .766)
 var cleaner=Vector3(width*.625,y+.031,z-.133)
 b.rod(cleaner-Y*.097,cleaner,.106,BLACK,-1,20)
 b.rod(cleaner,cleaner+Y*.016,.112,WIRE,-1,20)
 b.rod(cleaner+Y*.016,cleaner+Y*.028,.011,CHROME,-1,6)
 hose([cleaner-Y*.054,cleaner-Z*.119-Y*.018,block+Vector3(.011,.143,-length*.33)],.033,BLACK)
 make_fan(Vector3(0,y-.155,z1-.087),.125)
 contact=Vector3(-width*.687,base.y-.038,.61*length+base.z)
 support=Vector3(contact.x,y-.036,z+.204)

func grille():
 var private_bus=key=="privatebus"
 var z=3.466 if private_bus else 3.442
 var center=Vector3(0,.882 if private_bus else .86,z)
 var width=1.137 if private_bus else 1.34
 b.box(center,Vector3(width,.432,.018),BLACK)
 for i in range(-22,23):
  b.box(center+X*(width*i/46.)+Z*.014,Vector3(.006,.39,.011),IRON)
 for i in range(-9,10):
  b.box(center+Y*(.02*i)+Z*.018,Vector3(width,.003,.007),WIRE)
 for side in [-1.,1.]:
  b.box(center+X*width*.454*side+Z*.023,Vector3(.048,.404,.026),BLACK)
  for y in [-.165,0.,.165]:
   var bolt=center+X*width*.454*side+Z*.034+Y*y
   b.rod(bolt,bolt+Z*.008,.009,CHROME,-1,6)
 var cap=center+Vector3(.311,.155,.027)
 b.rod(cap,cap+Z*.017,.038,BRASS,-1,13)
 contact=q[0]+Vector3(-.461,-.339,-.002)
 support=center+Vector3(-.461,-.147,.023)

func inspection_port():
 var c=Vector3(0,.501,2.213)
 b.box(c,Vector3(.286,.161,.013),BLACK)
 for s in [-1.,1.]:
  var base=c+Vector3(s*.065,0,.011)
  b.rod(base,base+Z*.018,.046,WIRE,-1,16)
  b.rod(base+Z*.018,base+Z*.033,.034,BRASS if s>0. else RED,-1,12)
  b.box(base+Z*.034,Vector3(.048,.012,.006),CHROME)
 support=c+Vector3(.114,-.058,.016)
 contact=q[0]+Vector3(.114,-.133,0)

func rear_engine():
 var c=Vector3(0,.01 if key=="auto" else .036,-1.201)
 var w=.546 if key=="auto" else .525
 var dye=Color("252628") if key=="auto" else Color("893244")
 for s in [-1.,1.]:
  b.box(c+Vector3(w*s,.026,.021),Vector3(.288,.47,.131),dye)
 b.box(c+Vector3(0,.222,.046),Vector3(.851,.082,.14),dye)
 b.box(c+Vector3(0,-.192,.041),Vector3(.839,.044,.132),dye)
 b.box(c+Vector3(0,.004,.214),Vector3(.843,.37,.041),BLACK)
 b.box(c+Vector3(.101,-.057,.119),Vector3(.364,.178,.217),WIRE)
 for i in 9:
  b.box(c+Vector3(.066,.016+.014*i,.091),Vector3(.18,.007,.127),IRON)
 for i in 2:
  var z=c+Vector3(.217,-.041,.024-Z.z*.021*i)
  b.rod(z,z-Z*.016,.103-i*.021,BLACK if i==0 else IRON,-1,22)
 battery(c+Vector3(-.23,.059,.111),.77)
 support=c+Vector3(.372,-.121,.028)
 contact=q[0]+Vector3(.378,-.292,0)

func advance(dt,dyn):
 amount=move_toward(amount,1. if opened else 0.,dt*1.25)
 var t=smoothstep(0.,1.,amount)
 lid.rotation.x=q[1]*t
 bay.visible=t>.008
 prop.visible=t>.064
 var end=lid.position+lid.basis*(contact-lid.position)
 var v=end-support
 prop.transform=Transform3D(Basis(Quaternion(Y,v.normalized())).scaled_local(Vector3(1.,v.length(),1.)),support)
 if fan and dyn and dyn.fan:fan.rotation.z+=dt*28.
