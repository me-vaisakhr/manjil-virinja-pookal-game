extends RefCounted

# Inspection objects are detached, with no gameplay collision, scripts or stock.
const Craft=preload("res://craft.gd")
const Page=preload("res://newspaper.gd")
const Hens=preload("res://hens.gd")
const Food=preload("res://refreshments.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const MILK=Color("fff3cf")
const BARK=Color("85502c")
const BRASS=Color("cf933d")
const CORD=Color("f1daa1")
const LEAF=Color("68913b")

func build(key:String,_minutes:float)->Node3D:
 var model=Node3D.new()
 model.name=key
 var b=Craft.new()
 b.anatomical=true
 match key:
  "chicken":
   var bird=Node3D.new()
   model.add_child(bird)
   Hens.build(null,bird,Color("bc733d"),0)
   bird.rotation.y=1.96
  "paper":
   Page.copy(model)
  "banana":
   var fruit=Food.new()
   for i in 3:fruit._banana(b,i,false)
   b.rod(Vector3(-.081,.04,0),Vector3(-.095,.057,0),.008,Color("8e913e"),.006,10)
   b.egg(Vector3(-.095,.057,0),Vector3(.006,.004,.006),BARK)
   b.egg(Vector3(.084,.042,0),Vector3.ONE*.007,Color("58311b"))
  "fruit":_mango(b)
  "okra":_okra(b)
  "thread":_thread(b)
  "fish":_pearlspot(b)
  "rice","dal","spice":_provisions(b,key)
  "branch","branch_rod","rod":_pole(b,key)
  _:
   model.free()
   return null
 if not b.vertices.is_empty():
  var piece=b.flush(model)
  if key in ["rice","dal","spice","thread"]:piece.rotation.x=.32
  elif key=="fruit":piece.rotation.z=.26
  elif key=="okra":piece.rotation.z=-.68
 return model

func _thread(b):
 var cotton=Color("be4834")
 b.rod(-Y*.063,Y*.063,.039,BARK,-1,28)
 for k in [-1.,1.]:
  b.rod(Y*.054*k,Y*.067*k,.059,Color("c98b49"),.056,32)
  b.rod(Y*.067*k,Y*.0673*k,.016,Color("583822"),-1,24)
  b.ring(Y*.0674*k,X,Z,.046,.0016,BRASS,32)
 b.rod(-Y*.054,Y*.054,.052,cotton,-1,36)
 for j in 29:
  b.ring(Y*(-.051+j*.00363),X,Z,.0518,.00194,cotton.lightened(.09+.075*sin(j*1.71)),28)
 var p=Z*.053+Y*.031
 for i in range(1,33):
  var t=i/32.
  var q=p
  if i<=16:
   q=Z.rotated(Y,t*PI*.8)*.054+Y*(.031-t*.104)
  else:
   var u=(t-.5)*2.
   q=Z.rotated(Y,PI*.4)*.054+Y*(-.021-u*.043)+X*.054*u+Z*.042*u*u
  b.rod(p,q,.00165,cotton.lightened(.42),-1,6)
  p=q

func _leaf(b,a,end,span):
 var rib=a.lerp(end,.46)+Y*.008
 var l=rib+X*.005+Y*span-Z*span*.57
 var r=rib-X*.005-Y*span+Z*span*.57
 b.face(a,rib,end,l,LEAF)
 b.face(a,r,end,rib,LEAF.lightened(.19))
 b.rod(a,rib,.0012,Color("b9bf61"),.0008,6)
 b.rod(rib,end,.0008,Color("b9bf61"),.00025,6)

func _mango(b):
 b.egg(O,Vector3(.067,.091,.061),Color.WHITE,32,20)
 for i in b.vertices.size():
  var p=b.vertices[i]
  var t=clampf(.5+p.y/.182,0.,1.)
  p.x=p.x*(.72+t*.5)+.015*pow(1.-t,3)
  p.z*=.83+t*.27
  b.vertices[i]=p
  b.colors[i]=Color("e68628").lerp(Color("ffc53a"),t).lerp(Color("92ac40"),smoothstep(.78,1.,t))
 var stem=Vector3(.012,.117,0)
 b.rod(Y*.085,stem,.005,BARK,.0036,8)
 _leaf(b,stem-Y*.005,Vector3(.107,.071,.015),.016)
 for j in 30:
  var a=j*2.4
  var t=.22+.57*absf(sin(j*.913))
  var q=sqrt(1.-pow(2.*t-1.,2.))
  var p=Vector3(.067*q*cos(a)*(.72+t*.5)+.015*pow(1.-t,3),.182*(t-.5),.061*q*sin(a)*(.83+t*.27))
  b.egg(p,Vector3.ONE*.00121,Color("bf6b2f"),6,3)

func _okra(b):
 for i in [-1.,0.,1.]:
  var p=X*i*.04-Z*.018*(1.-i*i)
  var q=p+Y*(.129-.009*i)+X*i*.014
  var base=p-Y*.081
  var col=LEAF.lightened(.09*(i+1.))
  b.rod(base,p,.021,col,.019,6)
  b.rod(p,q,.019,col,.002,6)
  for j in 6:
   var ray=Z.rotated(Y,j*TAU/6.)
   b.rod(base+ray*.021,p+ray*.019,.0019,col.lightened(.23),.0015,5)
   b.rod(p+ray*.019,q+ray*.002,.0015,col.lightened(.23),.00037,5)
  b.rod(base-Y*.018,base,.012,LEAF.darkened(.14),.024,6)
  b.rod(base-Y*.033,base-Y*.017,.006,LEAF,.008,6)
  b.rod(base-Y*.033,base-Y*.034,.006,CORD,-1,6)

func _provisions(b,key):
 var dye={"rice":MILK,"dal":Color("efae34"),"spice":Color("bd4922")}[key]
 var clay=Color("b25132")
 var n=40
 # Slipped earthen bowl with an ochre rim. Shallow mound beneath loose grains.
 b.rod(-Y*.091,-Y*.076,.078,clay.darkened(.19),.082,n)
 b.rod(-Y*.076,-Y*.043,.082,clay,.126,n)
 b.rod(-Y*.043,O,.126,clay,.14,n)
 for j in 3:b.ring(-Y*(.013+.008*j),X,Z,.136-.0026*j,.0018,BRASS if j!=1 else CORD,n)
 b.ring(O,X,Z,.138,.007,clay.lightened(.21),n)
 b.egg(O,Vector3(.133,.055,.133),dye.darkened(.06),32,13)
 var size0={"rice":Vector3(.008,.003,.0031),"dal":Vector3(.006,.0036,.006),"spice":Vector3(.003,.002,.003)}[key]
 for j in 188:
  var a=j*2.39996
  var r=.129*sqrt(j/188.)
  var p=Z.rotated(Y,a)*r+Y*(.055*sqrt(1.-r*r/(.133*.133)))
  b.egg(p,size0,dye.lightened(.125+.12*cos(j)),7,4)
 if key=="spice":
  for i in [-1.,1.]:
   var a=Vector3(-.069,.049,.02*i)
   var q=Vector3(.073,.063,.012*i+.033)
   b.rod(a,q,.011,Color("85442b"),.009,12)
   b.rod(q,q+X*.0004,.005,Color("502620"),-1,10)
  _leaf(b,Vector3(-.082,.052,.034),Vector3(.012,.069,.071),.019)

func _pole(b,key):
 var cane=key=="rod"
 var base=Vector3(-.91,-.73,0)
 var tip=Vector3(.95,.75,0)
 var p=base
 var shaft=(tip-base).normalized()
 var perpendicular=shaft.cross(Z)
 for i in range(1,11):
  var t=i*.1
  var q=base.lerp(tip,t)+Y*(sin(t*PI)*.113+(.0 if cane else .026*sin(i*1.68)))
  var col=Color("bd883f") if cane else BARK.lightened(.06*(i%3))
  var r=.034-.023*t
  var along=(q-p).normalized()
  b.rod(p,q,r+.003,col,r,12)
  b.rod(q-along*.018,q,r+.004,BARK.darkened(.24),r+.003,12)
  if i in [3,5,7,9]:
   if cane:
    b.ring(q+perpendicular*(r+.023),Z,perpendicular,.024,.006,Color("989891"),14)
   else:
    var nub=q-perpendicular*(.23 if i==5 else .065)+Z*.04
    b.rod(q,nub,r*.79,col,r*.31,9)
    b.egg(nub,Vector3.ONE*r*.34,CORD,6,4)
  p=q
 if key=="branch":return
 var grip=base.lerp(tip,.1)+Y*(sin(PI*.1)*.113+(.0 if cane else .026*sin(1.68)))
 b.rod(base,grip,.043,BARK.darkened(.38),.04,12)
 for i in 12:
  var at=base.lerp(grip,i/12.)
  b.rod(at,at+shaft*.009,.045,BRASS if cane else CORD,-1,12)
 b.rod(p-shaft*.053,p,.017,CORD,-1,10)
 var hook=p-Y*.899
 b.rod(p,hook,.0043,MILK,-1,6)
 var bob=p-Y*.57
 b.egg(bob,Vector3(.046,.09,.046),Color("d64523"),16,10)
 b.rod(bob-Y*.024,bob+Y*.007,.046,MILK,.047,15)
 for j in 11:
  var a=j*PI*.105
  var q=hook-X*.075
  b.rod(q+X*.075*cos(a)-Y*.075*sin(a),q+X*.075*cos(a+.33)-Y*.075*sin(a+.33),.008,Color("777972"),-1,6)

func _pearlspot(b):
 b.material.roughness=.43
 b.egg(O,Vector3(.218,.131,.071),Color.WHITE,48,30)
 for i in b.vertices.size():
  var p=b.vertices[i]
  var olive=Color("d7d5a3").lerp(Color("588476"),smoothstep(-.1,.06,p.y))
  var strength=1.-smoothstep(.19,.42,absf(sin(PI*20.*(p.x-p.y*.095))))
  b.colors[i]=olive.lerp(Color("345844"),strength*(1.-smoothstep(.118,.145,absf(p.x))))
 for side in [-1.,1.]:
  var eye=Vector3(-.157,.033,side*.045)
  b.egg(eye,Vector3.ONE*.02,BRASS,16,8)
  b.egg(eye+Z*.012*side,Vector3.ONE*.013,Color("172117"),16,8)
  b.egg(eye+Z*.024*side+Y*.004,Vector3.ONE*.004,MILK)
  for j in range(-2,3):
   for k in 10:
    var x=(k-4.5)*.026+.009*(j%2)
    var y=j*.031
    var z=.071*sqrt(1.-pow(x/.218,2)-pow(y/.131,2))
    b.egg(Vector3(x,y,z*side),Vector3.ONE*.0034,CORD,6,4)
  Hens.feather(b,Vector3(-.083,-.014,.06*side),Vector3(.037,-.069,.081*side),Y,.03,Z*.015*side,Color("c98c4e"))
  var copper=Color("d8824a")
  for j in 12:
   var x=-.088+j*.022
   var y=.13*sqrt(1.-x*x/(.218*.218))
   Hens.feather(b,Vector3(x,(y-.019)*side,0),Vector3(x+.061,(y+.04)*side,0),X,.019,Z*.003,copper)
  for j in 7:
   var end=Vector3(.296-.018*cos(j*.29),side*(.006+j*.014),0)
   Hens.feather(b,X*.179,end,Y,.023,Z*.005,copper.lerp(BRASS,.08*j))
 b.egg(-X*.211-Y*.013,Vector3(.011,.008,.021),Color("b07856"))
