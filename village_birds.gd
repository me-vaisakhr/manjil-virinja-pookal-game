extends RefCounted
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const INK=Color("18202a")
const GOLD=Color("ffb725")
const WHITE=Color("faf4de")
const TYPES=["House crow","Common myna","Crane","Rock pigeon","Kuyil"]
var flock=[]
var rng=RandomNumberGenerator.new()
var b=preload("res://craft.gd").new()

func setup(g):
 rng.seed=87315
 # Open strips beside the shops, south bund, jetty and school.
 var sites=[
  [Vector2(-4.1,4.),Vector2(-5.,11.),Vector2(4.,-4.),Vector2(-45.,5.)],
  [Vector2(-4.,2.3),Vector2(7.,11.6),Vector2(15.,12.),Vector2(-4.,16.)],
  [Vector2(9.,6.),Vector2(17.,17.),Vector2(13.,5.),Vector2(17.,7.)],
  [Vector2(-5.4,6.),Vector2(-5.,20.),Vector2(-5.,-33.),Vector2(-48.,5.4)],
  [Vector2(-4.9,15.),Vector2(6.,-3.),Vector2(19.,24.),Vector2(15.,-4.)]]
 for kind in TYPES.size():
  for i in 4:
   var u=Node3D.new()
   g.add_child(u)
   u.name=TYPES[kind]
   var crane=kind==2
   var wing=[INK,Color("392e27"),WHITE,Color("637280"),Color("172337")][kind]
   var plumage=[Color("565560"),Color("865337"),WHITE,Color("91a0ae"),Color("202d45")][kind]
   var head=Vector3(0,.104,-.127) if not crane else Vector3(0,.43,-.235)
   var neck=Vector3(0,.22,-.086)
   var beak=[INK,GOLD,Color("ce6423"),INK,Color("cdd098")][kind]
   b.egg(Vector3.ZERO,Vector3(.081,.094,.192),plumage)
   if crane:
    b.rod(F*.12,neck,.05,WHITE,.032)
    b.rod(neck,head,.032,WHITE,.031)
   else:b.egg(F*.08+U*.066,Vector3(.073,.067,.093),Color("246562") if kind==3 else plumage)
   b.egg(head,Vector3(.063,.063,.077),INK if not crane else Color("ecdecd"))
   b.rod(head+F*.053,head+F*(.244 if crane else (.115 if kind==3 else .152)),.026,beak,.002)
   for side in [-1,1]:
    var eye=head+X*side*.057+F*.023
    b.egg(eye,Vector3.ONE*(.018 if kind==1 else .012),Color("e03d22") if kind==4 else GOLD,6,3)
    b.egg(eye+X*side*.008,Vector3.ONE*.008,INK,5,3)
    var toe=X*side*.039-U*(.43 if crane else .15)
    b.rod(X*side*.039,toe,.008,beak,.006,5)
    b.rod(toe,toe+F*.06,.006,beak,.003,4)
    b.egg(X*.062*side-F*.036,Vector3(.034,.072,.153),wing)
    if kind==3:
     for j in 2:b.rod(X*.091*side-F*(.058+j*.043)+U*.04,X*.09*side-F*(.08+j*.043)-U*.036,.009,INK)
   b.rod(-F*.12,-F*(.435 if kind==4 else .283)+U*.024,.047,wing,.028)
   var torso=b.flush(u)
   var wings=[]
   for side in [-1.,1.]:
    var tip=X*side*(.56 if crane else .32)
    b.face(F*.091,tip*.71+F*.05,tip*.84-F*.083,-F*.13,wing)
    for j in 5:
     var a=tip*.65-F*(j*.026-.044)
     var z=tip*(1.-j*.037)-F*(j*.041-.076)
     b.face(a,z,z-F*.03,a-F*.036,WHITE if kind==1 and j<3 else INK)
    var w=b.flush(u,side*X*.05+U*.05)
    w.hide()
    wings.append(w)
   var size=[1.14,.82,1.34,.96,1.06][kind]
   u.scale=Vector3.ONE*size
   var bird={"body":u,"torso":torso,"kind":kind,"feet":size*(.43 if crane else .15),"sites":sites[kind],"wings":wings,"wait":rng.randf_range(2.,13.),"flight":0.,"phase":rng.randf()*TAU,"site":i}
   u.position=spot(g,bird)
   u.rotation.y=bird.phase
   flock.append(bird)

func spot(g,r):
 var p=r.sites[r.site]+Vector2(rng.randf_range(-.36,.36),rng.randf_range(-.46,.46))
 return Vector3(p.x,maxf(.026,g.surface_height(p.x,p.y))+r.feet,p.y)

func tick(g,dt,player,t):
 for r in flock:
  var u=r.body
  var d=player.distance_squared_to(u.position)
  u.visible=g.mins>320. and g.mins<1130. and d<88.*88.
  if not u.visible and r.flight<=0.:continue
  if r.flight<=0.:
   r.wait-=dt
   var peck=maxf(0.,sin(t*3.6+r.phase))
   r.torso.rotation.x=-.51*pow(peck,6)
   if r.wait>0. and d>10.:continue
   r.site=(r.site+rng.randi_range(1,3))%4
   r.start=u.position
   r.finish=spot(g,r)
   r.span=clampf(r.start.distance_to(r.finish)/7.,1.45,10.)
   r.flight=r.span
   r.arc=minf(9.,2.4+r.span*1.5)
   r.torso.rotation.x=0.
   for w in r.wings:w.show()
  r.flight=maxf(0.,r.flight-dt)
  var k=1.-r.flight/r.span
  var aim=r.finish-r.start
  var curl=aim.cross(U).normalized()*sin(r.phase)*r.span
  u.position=r.start.lerp(r.finish,k)+(curl+U*r.arc)*sin(PI*k)
  aim+=curl*PI*cos(PI*k)
  u.rotation.y=atan2(-aim.x,-aim.z)
  u.rotation.x=.29*cos(PI*k)
  for i in 2:r.wings[i].rotation.z=(2*i-1)*(.23+.91*sin(t*(15. if r.kind==2 else 31.)+r.phase))
  if r.flight<=0.:
   for w in r.wings:w.hide()
   u.rotation.x=0.
   r.wait=rng.randf_range(8.,28.)
