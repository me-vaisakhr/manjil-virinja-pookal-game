extends RefCounted

# Front is +Z. The party lives outside the game's simulation and save roster.
# Animation is in seconds so the director can seek directly to any frame.
const Looks=preload("res://identity.gd")
const Craft=preload("res://craft.gd")
const Portrait=preload("res://portrait.gd")
const Tailor=preload("res://tailor.gd")
const Hair=preload("res://hair14.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.FORWARD
const RED=Color("d40815")
const WOOL=Color("fff5df")
const GOLD=Color("ffbc38")
const BOOT=Color("281b1c")
const STAR=Vector3(.18,2.57,-.342)
const DRUM=Vector3(0,1.042,-.402)
const FORM=[
 [1,0.,.72,0.],[0,-1.37,.05,.02],[9,1.39,.05,-.07],
 [13,-.83,1.23,.16],[14,.87,1.19,-.13],[5,-2.4,-.46,.23],[17,2.42,-.38,-.23]]
var walking:bool=false
# A director can crossfade the feet and facing on starts and stops.
# Negative defers to the binary walking flag used for fixed shots.
var walk_mix:float=-1.
var members=[]
var game
var b=Craft.new()

func setup(g,parent:Node3D,immediate=true):
 game=g
 b.anatomical=true
 var old=g.rng.state
 var batch=g.b
 g.b=Craft.new()
 for j in range(members.size(),FORM.size()):
  var row=FORM[j]
  var p=Looks.preset(row[0])
  p.expression=1
  p.wrist=2 if p.female else 0
  p.trim=GOLD
  p.towel=false
  p.chain=false
  p.pattern=0
  p.border=0
  match j:
   0:
    p.merge({"top":3,"bottom":4,"height":180,"hair":4,"beard":0,"hair_color":WOOL,"shirt":RED,"cloth":RED,"footwear":3,"glasses":1},true)
   1:
    p.shirt=Color("067266")
    p.cloth=WOOL
    p.top=1
   2:
    p.top=0
    p.shirt=Color("b32037")
    p.bottom=0
    p.beard=1
    p.cloth=WOOL
   3:
    p.shirt=Color("ffc338")
    p.cloth=Color("113a48")
    p.hair=2
   4:
    p.shirt=WOOL
    p.cloth=Color("bb1136")
    p.flower=true
   5:
    p.shirt=Color("b91936")
    p.cloth=WOOL
    p.flower=true
   6:
    p.shirt=Color("703347")
    p.cloth=Color("008678")
  Looks.derive(p)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,0,p.female,0.,p)
  g.cast.pop_back()
  m.root.reparent(parent,false)
  m.root.name=["Papa","Nakshatram","Chenda","CarolBoy","CarolGirl","LeadSinger","Harmony"][j]
  m.root.position=Vector3(row[1],0,row[2])
  m.off=[0.,.032,-.008,.017,-.025,.046,-.019][j]
  m.grips={}
  match j:
   0:
    _cap(m)
    _santa(m)
    _bell(m)
    _fist(m,1)
   1:
    _star(m)
    _fist(m,0)
    _fist(m,1)
   2:
    _drum(m)
    _fist(m,0)
    _fist(m,1)
   3:
    _cap(m)
   4,5:
    _book(m,Color("087366") if j==4 else Color("911834"))
  if j==4:
   # Give the pavada the same knee clearance as the long wrap.
   m.wrap.mesh.surface_get_material(0).set_shader_parameter(&"ankle_length",true)
  members.append(m)
  if not immediate:break
 g.b=batch
 g.rng.state=old
 if parent.is_inside_tree():tick(0.)

func _puff(center,radius,number,dye,squish=1.):
 for j in number:
  var a=TAU*j/number
  var pos=center+Vector3(radius*sin(a),0,radius*squish*cos(a))
  var w=radius*3.85/number
  b.egg(pos,Vector3(w,w*.96,w),dye,10,6)

func _cap(m):
 var rim=U*.257
 var bend=Vector3(.045,.43,.027)
 var tip=Vector3(.171,.413,.037)
 b.rod(rim,bend,.151,RED,.092,24)
 b.egg(bend,Vector3(.092,.078,.092),RED,18,10)
 b.rod(bend,tip,.078,RED,.045,20)
 b.egg(tip,Vector3.ONE*.045,RED,14,8)
 _puff(rim,.137,16,WOOL,1.1)
 preload("res://portrait.gd").fit(m.head,b.flush(m.head))
 b.rod(Vector3.ZERO,Vector3(.056,-.14,0),.044,RED,.014,16)
 b.egg(Vector3(.056,-.151,0),Vector3.ONE*.053,WOOL,16,9)
 _puff(Vector3(.056,-.151,0),.04,8,WOOL)
 m.tuft=b.flush(m.head,tip)
 preload("res://portrait.gd").fit(m.head,m.tuft)

func _santa(m):
 # Curl the beard away from the mouth so that the singing remains visible.
 for s in [-1,1]:
  for i in 6:
   var a=i*.247
   var pos=Vector3(s*.121*cos(a),.11-.02*i-.042*sin(a),-.05-.096*sin(a))
   b.egg(pos,Vector3(.045,.071,.046),WOOL,12,7)
  b.egg(Vector3(s*.041,.083,-.176),Vector3(.05,.019,.026),WOOL,14,8)
  b.rod(Vector3(s*.056,.082,-.18),Vector3(s*.096,.049,-.151),.023,WOOL,.009)
 for i in 7:
  var a=PI*i/6.
  b.egg(Vector3(.089*cos(a),-.043-.05*sin(a),-.119),Vector3(.042,.069,.045),WOOL,12,7)
 b.egg(Vector3(0,-.019,-.122),Vector3(.125,.111,.061),WOOL,18,10)
 preload("res://portrait.gd").fit(m.head,b.flush(m.head))
 # Rounded overcoat and a high contrast belt with a raised buckle.
 b.egg(U*1.056,Vector3(.261,.298,.26),RED,32,18)
 b.rod(U*.79,U*.962,.262,RED,.251,32)
 b.rod(U*.904,U*.995,.267,BOOT,.266,32)
 b.box(Vector3(0,.951,-.266),Vector3(.139,.096,.021),GOLD)
 b.box(Vector3(0,.951,-.279),Vector3(.097,.054,.014),BOOT)
 b.box(Vector3(.028,.951,-.288),Vector3(.061,.012,.01),GOLD)
 for i in 11:
  var v=(i+1)*.027
  var z=sqrt(maxf(.01,1.-pow((v-.055)/.298,2.)))*.26
  b.egg(Vector3(0,1.+v,-z),Vector3(.034,.03,.025),WOOL,9,5)
  if i in [1,4,7]:b.egg(Vector3(0,1.0+v,-z-.024),Vector3.ONE*.017,GOLD)
 _puff(U*.793,.255,29,WOOL)
 _puff(U*1.319,.163,15,WOOL)
 b.flush(m.body)
 for i in 2:
  b.rod(-U*.214,-U*.115,.054,RED,.064,16)
  _puff(-U*.203,.052,10,WOOL)
  b.flush(m.fore[i])
  b.rod(-U*.35,-U*.19,.072,BOOT,.083,16)
  b.rod(-U*.20,-U*.174,.088,BOOT,.089,16)
  b.flush(m.knees[i])
  b.egg(Vector3(0,.014,-.067),Vector3(.08,.061,.142),BOOT,14,8)
  b.flush(m.feet[i])

func _bell(m):
 b.rod(U*.083,-U*.079,.017,BOOT,.021)
 b.egg(U*.083,Vector3.ONE*.026,GOLD)
 b.rod(-U*.072,-U*.117,.038,GOLD,.071,18)
 b.rod(-U*.117,-U*.19,.071,GOLD,.097,20)
 b.rod(-U*.18,-U*.194,.097,Color("ef9524"),.104,20)
 b.rod(-U*.194,-U*.196,.088,Color("7b431a"),.088,18)
 b.egg(-U*.2,Vector3.ONE*.027,GOLD)
 m.bell=b.flush(m.body)

func _fist(m,i):
 # The base character has splayed fingers. Gripping a pole or a stick
 # needs a second hand shape in the tool's contact frame.
 m.hands[i].visible=false
 var skin=m.profile.skin
 var s=i*2-1
 b.egg(Vector3(s*.012,0,0),Vector3(.048,.054,.046),skin,12,8)
 for k in 4:
  var y=(k-1.5)*.021
  b.rod(Vector3(.032*s,y,-.024),Vector3(-.014*s,y,-.03),.013,skin,.011)
  b.egg(Vector3(-.014*s,y,-.03),Vector3.ONE*.012,skin)
 b.rod(Vector3(-.014*s,.031,.036),Vector3(-.036*s,.008,-.017),.018,skin,.014)
 m.grips[i]=b.flush(m.body)

func _star(m):
 var staff=STAR-U*1.44
 b.rod(staff-U*.69,STAR,.019,Color("d99149"),.014,12)
 for n in 8:
  var p=staff+U*(.27*n-.65)
  b.rod(p,p+U*.019,.021,Color("80492a"))
 b.flush(m.body)
 var paper=Craft.new()
 paper.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var radius=.648
 for i in 5:
  var axis=U.rotated(F,i*TAU/5.)
  var tip=axis*radius
  for s in [-1,1]:
   var valley=axis.rotated(F,s*PI/5.)*.277
   for side in [-1,1]:
    var apex=F*side*.171
    var ridge=axis*.249+F*side*.131
    var dye=Color("ff9d24") if s==1 else Color("e51a19")
    paper.face(apex,ridge,valley,valley,Color("ffdb42") if s==1 else Color("ff6414"))
    paper.face(ridge,tip,valley,valley,dye)
    var light=Color("fff7b3")
    paper.rod(tip,valley,.006,light,.006,5)
    paper.rod(tip,ridge,.005,Color("fff089"),.005,5)
    paper.rod(apex,valley,.004,Color("fff089"),.004,5)
    for k in 5:
     var a=k*.164+.109
     var dot=ridge.lerp(valley,.42).lerp(tip,a)
     paper.egg(dot,Vector3.ONE*(.026-.004*k),light,8,4)
    paper.egg(apex,Vector3.ONE*.069,light,12,6)
  if i in [2,3]:
   b.rod(tip,tip-U*.137,.006,GOLD)
   b.rod(tip-U*.137,tip-U*.22,.008,RED,.029)
   b.egg(tip-U*.127,Vector3.ONE*.022,GOLD)
 m.star=b.flush(m.body,STAR)
 paper.flush(m.star)
 var glow=OmniLight3D.new()
 glow.light_color=Color("ffad5d")
 glow.light_energy=1.55
 glow.omni_range=2.85
 m.star.add_child(glow)
 glow.position=Vector3(0,-.252,-.16)

func _drum(m):
 var wood=Color("8e441e")
 var rope=Color("ffe2aa")
 b.rod(-U*.489,-U*.017,.175,wood,.175,24)
 for y in [-.017,-.465]:
  b.rod(U*(y-.017),U*(y+.015),.19,Color("6c2f17"),.19,28)
  b.rod(U*(y-.006),U*(y+.003),.192,GOLD,.192,28)
 b.rod(-U*.008,Vector3.ZERO,.173,rope,.173,28)
 for k in 14:
  var p=F.rotated(U,k*TAU/14.)*.184
  var q=p.rotated(U,PI/14.)
  for s in [-1,1]:
   b.rod(p-U*.03,p.rotated(U,s*PI/14.)-U*.449,.005,rope)
  b.egg(p-U*.03,Vector3.ONE*.011,GOLD)
  if k%2==0:
   b.rod(q-U*.367,q-U*.394,.019,RED,.017)
   b.rod(q-U*.394,q-U*.405,.019,GOLD,.017)
 for side in [-1,1]:
  var a=Vector3(.153*side,1.34,.015)-DRUM
  var h=Vector3(.136*side,1.216,-.19)-DRUM
  var low=Vector3(side*.15,-.03,.102)
  b.rod(a,h,.018,BOOT)
  b.rod(h,low,.018,BOOT)
 b.flush(m.body,DRUM)
 m.sticks=[]
 for i in 2:
  var side=i*2-1
  var v=Vector3(-side*.125,-.161,-.139)
  b.rod(-v*.333,v,.013,Color("da8e47"),.01,10)
  b.rod(-v*.31,-v*.217,.014,RED)
  b.egg(v,Vector3.ONE*.013,Color("f5cc8c"))
  m.sticks.append(b.flush(m.body))

func _book(m,dye):
 m.book=Node3D.new()
 m.body.add_child(m.book)
 for s in [-1,1]:
  b.box(Vector3(s*.088,0,0),Vector3(.181,.229,.016),WOOL)
  b.box(Vector3(s*.09,0,-.01),Vector3(.185,.24,.006),dye)
  b.box(Vector3(s*.09,0,-.014),Vector3(.012,.092,.003),GOLD)
  b.box(Vector3(s*.09,.019,-.014),Vector3(.067,.011,.003),GOLD)
  for y in [-.097,.097]:
   b.box(Vector3(s*.09,y,-.014),Vector3(.146,.005,.003),GOLD)
  for k in 8:
   b.box(Vector3(s*.09,.086-.021*k,.009),Vector3(.115,.003,.002),BOOT)
  b.flush(m.book,Vector3.ZERO,-s*.382)

func _reach(m,i,point):
 game.reach_hand(m,i,m.body.to_global(point))
 if i in m.grips:
  m.grips[i].position=point

func _dance(m,j,t:float,phase:float):
 var sway=sin(phase)
 var beat=cos(2.*phase)
 var force=[1.45,.4,.49,1.2,1.,.67,.85][j]
 var stride_mix=clampf(walk_mix,0.,1.) if walk_mix>=0. else (1. if walking else 0.)
 m.root.rotation.y=PI+m.get("turn",0.)+FORM[j][3]*(1.-stride_mix)
 var hip=Vector3(.042*sway*force,.735-force*(.013+.014*beat),.0)
 m.body.rotation=Vector3(-.018-.022*force*beat,.105*force*sway,-.052*force*sway)
 var feet=[]
 for i in 2:
  var side=i*2-1
  var q=fposmod(t+m.off+i*.5,1.)
  var lift=sin(PI*clampf(2.*q-1.,0.,1.))
  var foot=Vector3(side*(.134+.048*lift*force),.061+lift*.084*force,-.084*lift*force)
  if stride_mix>0.:
   # During stance, travel backwards at precisely the party's ground speed.
   var stride=.55/m.root.scale.y
   var z=(q*2.-.5)*stride
   if q>.5:
    var u=q*2.-1.
    z=stride*(.5+u-6.*u*u+4.*u*u*u)
   foot=foot.lerp(Vector3(side*.106,.061+.125*lift,z),stride_mix)
  var offset=m.body.basis*Vector3(side*.104,0,0)
  var dist=Vector2(foot.x-hip.x-offset.x,foot.z-hip.z-offset.z)
  hip.y=minf(hip.y,foot.y+sqrt(maxf(.12,.708*.708-dist.length_squared()))-offset.y)
  feet.append(foot)
 m.body.position=hip-m.body.basis*(U*.79)
 for i in 2:
  game.plant(m,i,m.root.to_global(feet[i]),-m.root.global_basis.z)
 m.phase=t+m.off
 m.gait=stride_mix
 game.finish_clothes(m)
 if m.has_wrap:
  # Account for the forward knee at the hem of the short pavada.
  m.wrap.scale.z=1.04+.08*stride_mix
 Tailor.animate(m,t,.85)
 var glance=sin(.76*t+1.53*j)
 var reading=(.5+.5*cos(1.38*t+j)) if m.has("book") else 0.
 m.head.rotation=Vector3(.051-.049*beat-.309*reading,.23*glance-.074*sway,.057*sin(phase+.31))
 Hair.animate(m,t,.81)
 var blink=maxf(0.,1.-absf(fposmod(t+j*.73,3.17)-1.585)*17.)
 var song=.51+.29*sin(phase*3.+.31*j)+.17*sin(phase*5.)
 Portrait.animate(m,blink,Vector2(-glance,-reading),.95,song,.23+.16*beat)
 if m.has("tuft"):m.tuft.rotation.z=.38*sin(phase*2.-.26)
 match j:
  0:
   var wave=sin(phase*1.5)
   var up=.5+.5*cos(phase*.25)
   _reach(m,0,Vector3(-.482+.128*wave,1.47+.162*up,-.186))
   m.hands[0].global_basis=m.body.global_basis*Basis(Vector3.BACK,wave*.58)*Basis(R,2.92)*Basis(U,PI*.5)
   var pos=Vector3(.441+.044*sway,1.207+.122*cos(phase*2.-.41),-.331)
   _reach(m,1,pos)
   m.bell.position=pos
   m.bell.rotation.x=.69*sin(phase*2.-.8)
   m.grips[1].basis=m.bell.basis
  1:
   _reach(m,0,Vector3(STAR.x,1.106,STAR.z))
   _reach(m,1,Vector3(STAR.x,1.429,STAR.z))
   m.star.rotation.y=.133*sin(phase*.52)
  2:
   for i in 2:
    var side=i*2-1
    var lift=.5-.5*cos(2.*phase+i*PI)
    var stick=m.sticks[i]
    stick.rotation.x=lift*.59
    var tip=Vector3(-side*.125,-.161,-.139)
    stick.position=DRUM+Vector3(side*.065,.013+lift*.146,.02)-stick.basis*tip
    _reach(m,i,stick.position)
    m.grips[i].basis=stick.basis
  4,5:
   m.book.position=Vector3(0,1.176+.031*beat,-.391)
   m.book.rotation.x=-.56+.047*beat
   for i in 2:
    _reach(m,i,m.book.transform*Vector3((i*2-1)*.157,-.069,.064))
  _:
   var open=.5-.5*cos(phase*2.)
   for i in 2:
    var side=i*2-1
    _reach(m,i,Vector3(side*(.001+.276*open),1.201+.084*open+.042*sway,-.377))
    m.hands[i].global_basis=m.body.global_basis*Basis(R,2.3)

func tick(t:float):
 for j in members.size():
  var m=members[j]
  _dance(m,j,t,TAU*(t+m.off))
