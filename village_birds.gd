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
  [Vector2(9.,6.),Vector2(17.,17.),Vector2(13.,5.),Vector2(17.,7.),Vector2(7.5,15.2),Vector2(14.8,20.),Vector2(7.,8.4)],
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
   var beak=[INK,GOLD,Color("ba6052"),INK,Color("cdd098")][kind]
   var neck=null
   if crane:
    neck=_crane(u)
   else:
    var head=Vector3(0,.104,-.127)
    b.egg(Vector3.ZERO,Vector3(.081,.094,.192),plumage)
    b.egg(F*.08+U*.066,Vector3(.073,.067,.093),Color("246562") if kind==3 else plumage)
    b.egg(head,Vector3(.063,.063,.077),INK)
    b.rod(head+F*.053,head+F*(.115 if kind==3 else .152),.026,beak,.002)
    for side in [-1,1]:
     var eye=head+X*side*.057+F*.023
     b.egg(eye,Vector3.ONE*(.018 if kind==1 else .012),Color("e03d22") if kind==4 else GOLD,6,3)
     b.egg(eye+X*side*.008,Vector3.ONE*.008,INK,5,3)
     b.egg(X*.062*side-F*.036,Vector3(.034,.072,.153),wing)
     if kind==3:
      for j in 2:b.rod(X*.091*side-F*(.058+j*.043)+U*.04,X*.09*side-F*(.08+j*.043)-U*.036,.009,INK)
    b.rod(-F*.12,-F*(.435 if kind==4 else .283)+U*.024,.047,wing,.028)
   var torso=b.flush(u)
   for side in [-1,1]:
    var toe=X*side*.039-U*(.53 if crane else .15)
    if crane:
     var hock=X*side*.049-U*.25-F*.052
     b.rod(X*side*.049-U*.045,hock,.015,beak,.011)
     b.egg(hock,Vector3(.014,.019,.016),Color("8f4941"))
     b.rod(hock,toe,.011,beak,.008)
     for k in [-1,0,1]:b.rod(toe,toe+F*(.109-.025*abs(k))+X*k*.042,.006,Color("683933"),.002,5)
    else:
     b.rod(X*side*.039,toe,.008,beak,.006,5)
     b.rod(toe,toe+F*.06,.006,beak,.003,4)
   var legs=b.flush(u)
   var wings=[]
   for side in [-1.,1.]:
    if crane:
     _fan(side)
    else:
     var tip=X*side*.32
     b.face(F*.091,tip*.71+F*.05,tip*.84-F*.083,-F*.13,wing)
     for j in 5:
      var a=tip*.65-F*(j*.026-.044)
      var z=tip*(1.-j*.037)-F*(j*.041-.076)
      b.face(a,z,z-F*.03,a-F*.036,WHITE if kind==1 and j<3 else INK)
    var w=b.flush(u,side*X*.05+U*.05)
    w.hide()
    wings.append(w)
   var size=[1.14,.82,1.24,.96,1.06][kind]
   u.scale=Vector3.ONE*size
   var bird={"body":u,"legs":legs,"beat":rng.randf()*TAU,"torso":torso,"kind":kind,"neck":neck,"feet":size*(.53 if crane else .15),"sites":sites[kind],"wings":wings,"wait":rng.randf_range(2.,13.),"flight":0.,"phase":rng.randf()*TAU,"site":i}
   u.position=spot(g,bird)
   u.rotation.y=bird.phase
   flock.append(bird)

# Give each small roadside bird its own bit of wire. The original
# feeding sites remain ground targets, including all wading birds.
func wire_roosts(g):
 var open=g.service_lines.perches.duplicate()
 for r in flock:
  if r.kind not in [0,1,3] or open.is_empty():continue
  var nearest=-1
  var dist=22.*22.
  for i in open.size():
   var d=open[i].point.distance_squared_to(r.body.position)
   if d<dist:
    dist=d
    nearest=i
  if nearest<0:continue
  var span=open.pop_at(nearest)
  r.perch=span.point+U*(r.feet+.01)
  r.sit_yaw=span.yaw+(PI if r.site%2 else 0.)
  r.wire=r.site==1
  if r.wire:
   r.flight=0.
   r.legs.rotation.x=0.
   for wing in r.wings:wing.hide()
   r.body.rotation=Vector3.ZERO
   r.body.position=r.perch
   r.body.rotation.y=r.sit_yaw
   r.wait=19.+r.kind*4.

func spot(g,r):
 var p=r.sites[r.site]+Vector2(rng.randf_range(-.36,.36),rng.randf_range(-.46,.46))
 return Vector3(p.x,g.surface_height(p.x,p.y)+r.feet-.003,p.y)

func tick(g,dt,player,t):
 for r in flock:
  var u=r.body
  var d=player.distance_squared_to(u.position)
  u.visible=g.mins>320. and g.mins<1130. and d<88.*88.
  if not u.visible and r.flight<=0.:continue
  if r.flight<=0.:
   r.wait-=dt
   var peck=maxf(0.,sin(t*3.6+r.phase))
   if r.neck:
    var dip=pow(maxf(0.,cos(t*1.69+r.phase)),6.)
    r.neck.rotation=Vector3(-.08-1.95*dip,.34*sin(t*1.23+r.phase),0.)
    r.neck.get_child(0).rotation.x=1.18*dip
    r.torso.rotation.x=-.19*dip
   elif r.get("wire",false):
    r.torso.rotation.x=.045*sin(t*2.2+r.phase)
    r.torso.rotation.y=.27*sin(t*1.12+r.phase)
   else:r.torso.rotation.x=-.51*pow(peck,6)
   if r.kind==2 and r.get("rest",0.)>0.:
    r.rest=maxf(0.,r.rest-dt)
    continue
   if r.wait>0. and d>10.:continue
   # Prefer an unoccupied landing clear of the approaching player.
   var best=-INF
   var choice=r.site
   for offset in range(1,r.sites.size()):
    var index=(r.site+offset)%r.sites.size()
    var point=r.sites[index]
    var score=rng.randf_range(0.,5.)
    if point.distance_squared_to(Vector2(player.x,player.z))<24.:score-=20.
    if point.distance_squared_to(Vector2(u.position.x,u.position.z))<25.:score-=4.
    for other in flock:
     if other.kind==r.kind and other.site==index:score-=2.
    if r.kind==2:
     # Enough runway for a real launch and flare. A paddy already
     # claimed by another crane is not a landing site.
     var distance2=point.distance_squared_to(Vector2(u.position.x,u.position.z))
     score+=minf(distance2,168.)*.075
     for other in flock:
      if other==r or other.kind!=2:continue
      var target=other.finish if other.flight>0. else other.body.position
      if point.distance_squared_to(Vector2(target.x,target.z))<3.6:score-=24.
    if score>best:
     choice=index
     best=score
   var from_wire=r.get("wire",false)
   r.wire=r.has("perch") and not from_wire and (d<10. or rng.randf()<.56)
   r.torso.rotation.y=0.
   r.start=u.position
   if r.wire:r.finish=r.perch
   else:
    r.site=choice
    r.finish=spot(g,r)
   var distance=r.start.distance_to(r.finish)
   var speed=[8.2,6.7,7.6,10.2,8.5][r.kind]*rng.randf_range(.89,1.12)
   r.span=maxf(1.24,distance/speed+.58)
   r.flight=r.span
   r.arc=clampf(distance*rng.randf_range(.20,.34),1.1,10.)
   if from_wire or r.wire:r.arc=maxf(r.arc,3.4)
   r.bend=(r.finish-r.start).cross(U).normalized()*minf(distance*.22,6.)*rng.randf_range(-1.,1.)
   r.torso.rotation.x=0.
   if r.kind==2:
    r.span=1.06+distance/5.65
    r.flight=r.span
    r.arc=clampf(distance*.153,.66,2.62)
    r.beat=1.20
    r.launch=u.rotation.y
    r.bend*=.6
   else:
    for w in r.wings:w.show()
  r.flight=maxf(0.,r.flight-dt)
  var k=1.-r.flight/r.span
  if r.kind==2:
   _fly_crane(r,k,dt)
   continue
  # Accelerate out of the hop, then flare and brake on final approach.
  var progress=k-.105*sin(TAU*k)
  var arch=sin(PI*progress)
  var delta=r.finish-r.start
  var aim=delta+r.bend*PI*cos(PI*progress)
  var lift=smoothstep(0.,.14,k)*(1.-smoothstep(.79,1.,k))
  var glide=smoothstep(.22,.37,k)*(1.-smoothstep(.63,.82,k))*smoothstep(1.6,3.8,r.span)
  var hz=[4.3,6.3,2.5,6.9,4.9][r.kind]
  r.beat+=TAU*hz*dt*(1.17-.29*lift+.06*sin(4.*k+r.phase))
  var flap=sin(r.beat)
  var flight_height=r.arc*arch*(1.12+.27*cos(PI*progress))
  u.position=r.start.lerp(r.finish,progress)+r.bend*arch+U*(flight_height-.035*lift*(1.-glide)*flap)
  var yaw=atan2(-aim.x,-aim.z)
  if r.get("wire",false):yaw=lerp_angle(yaw,r.sit_yaw,smoothstep(.75,.95,k))
  u.rotation.y=lerp_angle(u.rotation.y,yaw,1.-exp(-dt*13.))
  u.rotation.z=clampf(aim.cross(r.bend).y/maxf(1.,delta.length_squared())*2.4,-.52,.52)*arch
  u.rotation.x=.32*cos(PI*progress)*lift+.31*smoothstep(.82,.94,k)*(1.-smoothstep(.94,1.,k))
  r.legs.rotation.x=-1.46*lift
  if r.neck:
   r.neck.rotation=Vector3(-1.28*lift,0.,0.)
   r.neck.get_child(0).rotation.x=1.27*lift
  for i in 2:
   var wing=r.wings[i]
   var stroke=.17+(1.-.94*glide)*(.92*flap+.12*sin(2.*r.beat))
   wing.rotation.z=(2*i-1)*stroke
   wing.rotation.y=(2*i-1)*(.09+.24*maxf(0.,cos(r.beat))*(1.-glide))
   wing.scale.x=1.-.23*maxf(0.,cos(r.beat))*(1.-glide)
  if r.flight<=0.:
   for w in r.wings:w.hide()
   u.position=r.finish
   u.rotation.x=0.
   u.rotation.z=0.
   r.wait=rng.randf_range(8.,28.)
   if r.get("wire",false):
    u.rotation.y=r.sit_yaw
    r.wait+=9.


# Flap through the push-off, streamline the neck and trail both legs.
# A brief crouch and turn set the heading before forward acceleration.
func _fly_crane(r,k,dt):
 var u=r.body
 var seconds=k*r.span
 var prep=smoothstep(0.,.245,seconds)
 var remaining=r.flight
 var travel=clampf((seconds-.21)/(r.span-.36),0.,1.)
 var progress=travel-.112*sin(TAU*travel)
 var path=r.finish-r.start
 var arc=sin(PI*progress)
 var heading=path+r.bend*PI*cos(PI*progress)
 var flight=smoothstep(0.,.46,seconds-.21)*(1.-smoothstep(.0,.59,.76-remaining))
 var bank=clampf(heading.cross(r.bend).y/maxf(1.,path.length_squared())*1.7,-.28,.28)
 var open=smoothstep(.05,.32,seconds)*smoothstep(.0,.29,remaining)
 var glide=smoothstep(.24,.44,travel)*(1.-smoothstep(.58,.78,travel))
 var compress=.071*sin(PI*prep)+.043*sin(PI*clampf((.26-remaining)/.26,0.,1.))
 r.beat+=dt*TAU*(2.42-.58*flight+.24*(1.-prep))
 var flap=sin(r.beat)
 var upward=r.arc*arc*(1.+.12*cos(PI*progress))
 u.position=r.start.lerp(r.finish,progress)+r.bend*arc+U*(upward-compress-.026*flap*flight*(1.-glide))
 u.rotation.y=lerp_angle(r.launch,atan2(-heading.x,-heading.z),prep)
 u.rotation.z=bank*arc
 u.rotation.x=.17*cos(PI*progress)*flight+.19*smoothstep(.80,.91,travel)*(1.-smoothstep(.91,1.,travel))
 r.legs.scale.y=1.-compress/r.feet
 r.legs.rotation.x=-1.49*flight
 r.neck.rotation=Vector3(-.08-1.40*flight-.30*sin(PI*prep),0.,0.)
 r.neck.get_child(0).rotation.x=-r.neck.rotation.x-u.rotation.x-.056
 for j in 2:
  var wing=r.wings[j]
  var side=2.*j-1.
  wing.visible=open>.01
  var recover=maxf(0.,cos(r.beat))
  var stroke=.11+(1.-.92*glide)*(.78*flap+.104*sin(2.*r.beat))
  wing.rotation.z=side*lerpf(.32,stroke,open)
  wing.rotation.y=side*lerpf(-1.43,-.048-.24*recover*(1.-glide),open)
  wing.rotation.x=.12*cos(r.beat-.54)*(1.-glide)
  wing.scale.x=lerpf(.26,1.-.125*recover*(1.-glide),open)
 if remaining<=0.:
  u.position=r.finish
  u.rotation.x=0.
  u.rotation.z=0.
  r.legs.rotation.x=0.
  r.legs.scale.y=1.
  r.wait=rng.randf_range(9.,22.)
  r.rest=1.3

# Long-legged crane. Separate neck and skull pivots keep the bill level
# while the neck reaches forward and the legs trail in flight.
func _crane(u):
 var silver=Color("ccd1ce")
 var slate=Color("7e898e")
 var hood=Color("af3730")
 var bone=Color("bcc7ae")
 var joint=Vector3(0,.038,-.177)
 var neck=Node3D.new()
 neck.position=joint
 u.add_child(neck)
 var crown=Vector3(0,.565,-.107)
 b.egg(Vector3.ZERO,Vector3(.047,.047,.075),hood,12,8)
 b.egg(U*.029,Vector3(.043,.023,.061),silver)
 b.rod(F*.043,F*.196-U*.007,.019,bone,.002,9)
 b.rod(F*.055-U*.013,F*.183-U*.009,.009,Color("697667"),.001,6)
 for side in [-1.,1.]:
  var eye=X*side*.042+U*.007+F*.019
  b.egg(eye,Vector3(.006,.01,.011),Color("f7b73d"),8,4)
  b.egg(eye+X*side*.005,Vector3.ONE*.005,INK,7,4)
 b.flush(neck,crown)
 var a=Vector3.ZERO
 var radius=.063
 for j in 14:
  var t=(j+1)/14.
  var z=-.107*t-.036*sin(TAU*t)-.031*sin(PI*t)
  var end=Vector3(0,t*.565,z)
  var next=.027+.036*pow(1.-t,3.)
  b.rod(a,end,radius,hood if j>=10 else (WHITE if j>=8 else silver),next,9)
  a=end
  radius=next
 b.flush(neck)
 b.egg(Vector3.ZERO,Vector3(.116,.127,.263),silver,13,8)
 b.egg(F*.095-U*.026,Vector3(.109,.123,.142),Color("e3e3d9"))
 for s in [-1.,1.]:
  b.egg(X*s*.09-F*.048,Vector3(.057,.11,.21),Color("a6b0b3"),12,7)
  for j in 7:
   var root=X*s*(.095+.024*sin(PI*j/6.))+U*(.094-.021*j)-F*.038
   var end=X*s*.055-F*(.324+.038*sin(j*.68))-U*(.043+.015*j)
   b.face(root,end,end-U*.024,root-U*.032,slate.lerp(silver,j*.104))
   b.rod(root,root.lerp(end,.71),.007,silver,.001,4)
 return neck

func _fan(s):
 var out=X*s
 var elbow=out*.39+F*.159
 var wrist=out*.63+F*.134
 b.face(F*.157,elbow,elbow-F*.33,-F*.24,Color("d4d8d4"))
 b.face(elbow,wrist,wrist-F*.235,elbow-F*.33,Color("aebbbf"))
 for j in 11:
  var t=j/10.
  var base=elbow.lerp(wrist,1.-t)-F*.083
  var end=out*(.966-.43*t*t)+F*(.087-.335*t)-U*.058
  b.face(base,end,end-F*.039-out*.036,base-F*.089,INK.lightened(.09*t))
 for j in 9:
  var p=out*(j*.053)-F*.03
  b.face(p,p-F*.24+out*.092,p-F*.256+out*.032,p-out*.043,Color("778389").lightened(.13*sin(j*1.9)))
