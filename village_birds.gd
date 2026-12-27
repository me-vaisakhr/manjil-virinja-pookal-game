extends RefCounted
const Feathers=preload("res://flight_feathers.gd")
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const TYPES=["House crow","Common myna","Little egret","Rock pigeon","Kuyil"]
var plumes=preload("res://perching_birds.gd").new()
var egret=preload("res://egret_art.gd").new()
var flock=[]
var routine=preload("res://bird_routine.gd").new()
var rng=RandomNumberGenerator.new()
var b=preload("res://craft.gd").new()

func setup(g):
 b.anatomical=true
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
   var bird={}
   if kind==2:
    var neck=egret.torso(b,u)
    var torso=b.flush(u)
    var legs=egret.legs(b,u)
    var wings=[]
    for side in [-1.,1.]:
     egret.wing(b,side)
     var w=b.flush(u,side*X*.05+U*.05)
     w.mesh=Feathers.joint(w.mesh,.974,side)
     w.hide()
     wings.append(w)
    bird={"torso":torso,"legs":legs,"neck":neck,"wings":wings}
   else:
    bird=plumes.make(u,kind)
   var size=[1.14,.82,.65,.96,1.06][kind]
   u.scale=Vector3.ONE*size
   bird.merge({"body":u,"beat":rng.randf()*TAU,"kind":kind,"feet":size*(.53 if kind==2 else .15),"sites":sites[kind],"wait":rng.randf_range(2.,13.),"flight":0.,"phase":rng.randf()*TAU,"site":i})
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
   r.legs.scale.y=1.
   for wing in r.wings:wing.hide()
   r.body.rotation=Vector3.ZERO
   r.body.position=r.perch
   r.body.rotation.y=r.sit_yaw
   r.wait=19.+r.kind*4.

func spot(g,r):
 var p=r.sites[r.site]+Vector2(rng.randf_range(-.36,.36),rng.randf_range(-.46,.46))
 return Vector3(p.x,g.surface_height(p.x,p.y)+r.feet-.003,p.y)

func tick(g,dt,player,t):
 routine.begin(g,flock,dt,player,t)
 for r in flock:
  var u=r.body
  var d=player.distance_squared_to(u.position)
  u.visible=g.mins>320. and g.mins<1130. and d<88.*88.
  if not u.visible and r.flight<=0.:continue
  if r.flight<=0.:
   r.wait-=dt
   var appetite=routine.rest(r,d,dt)
   var peck=maxf(0.,sin(t*3.6+r.phase))*appetite
   if r.neck:
    var dip=pow(maxf(0.,cos(t*1.69+r.phase)),6.)*appetite
    r.neck.rotation.y=.34*sin(t*1.23+r.phase)
    egret.pose(r,0.,dip)
   else:
    var dip=0. if r.get("wire",false) else pow(peck,6)
    plumes.pose(r,t,dip,0.)
   if r.kind==2 and r.get("rest",0.)>0.:
    r.rest=maxf(0.,r.rest-dt)
    continue
   if routine.stay(r,d):continue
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
     # claimed by another egret is not a landing site.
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
   r.wire=routine.perch(r,from_wire,d,rng)
   r.torso.rotation.y=0.
   r.start=u.position
   if r.wire:r.finish=r.perch
   else:
    r.site=choice
    r.finish=routine.landing(g,r,spot(g,r))
   var distance=r.start.distance_to(r.finish)
   var speed=[8.2,6.7,7.6,10.2,8.5][r.kind]*rng.randf_range(.89,1.12)
   r.span=maxf(1.24,distance/speed+.58)
   r.flight=r.span
   r.arc=clampf(distance*rng.randf_range(.20,.34),1.1,10.)
   if from_wire or r.wire:r.arc=maxf(r.arc,3.4)
   r.bend=(r.finish-r.start).cross(U).normalized()*minf(distance*.22,6.)*rng.randf_range(-1.,1.)
   routine.depart(r,flock)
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
   _fly_egret(r,k,dt)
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
  plumes.pose(r,t,0.,lift)
  for i in 2:
   var wing=r.wings[i]
   var stroke=.17+(1.-.94*glide)*(.92*flap+.12*sin(2.*r.beat))
   wing.rotation.z=(2*i-1)*stroke
   var open=smoothstep(0.,.08,k)*(1.-smoothstep(.915,1.,k))
   wing.rotation.y=(2*i-1)*lerpf(-1.42,-.06-.19*maxf(0.,cos(r.beat))*(1.-glide),open)
   wing.scale.x=lerpf(.21,1.-.23*maxf(0.,cos(r.beat))*(1.-glide),open)
   Feathers.pose(wing,r.beat,open,glide)
   wing.visible=open>.015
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
func _fly_egret(r,k,dt):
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
 r.neck.rotation.y=0.
 egret.pose(r,flight,0.)
 for j in 2:
  var wing=r.wings[j]
  var side=2.*j-1.
  Feathers.pose(wing,r.beat,open,glide)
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
