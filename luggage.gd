extends "res://workshop_parts.gd"

# The entire lid moves as one casting, including key barrel, paint, external
# hinges, lettering and registration. Dimensions are local to the fleet art.
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const LINER=Color("332e29")
const METAL=Color("817d70")
const RUBBER=Color("201e1d")
const HINGE={"taxi":Vector3(0,.596,-1.444),"saloon":Vector3(0,.593,-1.276)}
const REAR={"taxi":2.064,"saloon":1.875}
const CAPACITY=6
var lid
var tub
var fruit=[]
var stays=[]
var opened=true
var amount=0.
var model
var slot

func attach(art,key,id,count):
 model=key
 slot=id
 lid=pivot(art,HINGE[key],"BootLid")
 tub=pivot(art,Vector3.ZERO,"LuggageWell")
 detach(art,key,{"boot":lid})
 var b=Craft.new()
 var tail=REAR[model]-.075
 var front=1.409 if model=="saloon" else 1.471
 var mid=-(front+tail)*.5
 var depth=tail-front
 # Lined sides behind the wings, felted floor and rubber weatherstrip.
 b.box(Vector3(0,.11,mid),Vector3(1.02,.047,depth+.083),LINER)
 b.box(Vector3(0,.311,-front+.016),Vector3(1.07,.406,.038),LINER)
 b.box(Vector3(0,.121,-tail-.023),Vector3(1.02,.055,.05),RUBBER)
 for i in 17:
  b.box(Vector3((i-8)*.055,.134,mid),Vector3(.003,.002,depth),Color("3c3731"))
 for s in [-1,1]:
  var a=Vector3(s*.501,.494,-front)
  var c=Vector3(s*.483,.375 if model=="saloon" else .328,-tail)
  b.face(a,c,Vector3(c.x,.107,c.z),Vector3(a.x,.107,a.z),LINER)
  b.face(a,c,c+X*s*.089,a+X*s*.138,LINER)
  b.rod(a,c,.012,RUBBER)
  b.box(Vector3(.454*s,.224,mid),Vector3(.069,.204,depth),Color("252526"))
 b.rod(Vector3(-.5,.152,-tail-.017),Vector3(.5,.152,-tail-.017),.012,RUBBER)
 b.box(Vector3(0,.161,-tail-.016),Vector3(.079,.023,.04),METAL)
 b.box(Vector3(0,.174,-tail-.016),Vector3(.048,.004,.022),RUBBER)
 # Jack case, retaining straps and a ventilated wooden fruit crate.
 var centre=Vector3(-.201,.145,mid)
 b.box(centre+Y*.06,Vector3(.318,.133,.249),Color("32443b"))
 b.box(centre+Y*.113,Vector3(.327,.048,.258),Color("405447"))
 for s in [-1,1]:
  b.box(centre+Vector3(.102*s,.071,0),Vector3(.024,.145,.267),Color("73513a"))
  b.box(centre+Vector3(.102*s,.096,-.137),Vector3(.03,.034,.011),METAL)
  b.rod(centre+Vector3(.051*s,.135,0),centre+Vector3(.051*s,.17,0),.008,METAL)
 b.rod(centre+Vector3(-.051,.17,0),centre+Vector3(.051,.17,0),.011,RUBBER)
 centre=Vector3(.196,.15,mid)
 var wood=Color("a47847")
 b.box(centre,Vector3(.396,.021,.271),wood)
 for s in [-1,1]:
  for t in [-1,1]:
   b.box(centre+Vector3(.182*s,.044,.119*t),Vector3(.022,.109,.019),Color("7c5031"))
  for i in 2:
   b.box(centre+Vector3(.197*s,.024+.047*i,0),Vector3(.013,.033,.27),wood)
   b.box(centre+Vector3(0,.024+.047*i,.135*s),Vector3(.407,.033,.012),wood)
   for t in [-1,1]:
    b.rod(centre+Vector3(.182*t,.024+.047*i,.133*s),centre+Vector3(.182*t,.024+.047*i,.143*s),.004,METAL)
 b.flush(tub)
 for i in CAPACITY:
  var dye=Color("d2992a").lerp(Color("95a42d"),i*.144)
  b.egg(Vector3.ZERO,Vector3(.052,.051,.047),dye,12,7)
  b.egg(Vector3(.027,.018,0),Vector3(.03,.039,.034),dye,11,6)
  b.rod(Vector3(.036,.046,0),Vector3(.05,.069,.002),.005,Color("614129"),.003)
  var mango=b.flush(tub,centre+Vector3((i%3-1)*.112,.061,-.055 if i<3 else .055),i*1.17)
  fruit.append(mango)
 show_load(count)
 # Hinged steel arms extend from the well to the underside of the lid.
 for s in [-1,1]:
  var strut=Craft.new()
  strut.rod(Vector3.ZERO,Y,.008,METAL,.006)
  stays.append(strut.flush(tub))
  var p=Vector3(.399*s,.533,-tail+.189)
  if model=="taxi":p.y=.466
  b.rod(p,p+Vector3(0,.041,.075),.01,METAL)
  b.rod(p,Vector3(0,p.y+.032,p.z-.028),.011,METAL)
 b.flush(lid,-lid.position)
 advance(0.)

func show_load(count):
 for i in fruit.size():fruit[i].visible=i<count

func advance(dt):
 amount=move_toward(amount,1. if opened else 0.,dt*(1.1 if opened else 1.35))
 var t=smoothstep(0.,1.,amount)
 lid.rotation.x=(1.27 if model=="taxi" else 1.21)*t
 tub.visible=t>.002
 for i in stays.size():
  var x=.399*(2*i-1)
  var base=Vector3(x,.245,-1.51 if model=="taxi" else -1.445)
  var contact=Vector3(x,.466 if model=="taxi" else .533,-REAR[model]+.264)
  var v=lid.position+lid.basis*(contact-lid.position)-base
  stays[i].transform=Transform3D(Basis(Quaternion(Y,v.normalized())).scaled_local(Vector3(1.,v.length(),1.)),base)
