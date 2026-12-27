extends RefCounted
# Pond heron, black kite and the rice-field insect community.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SKY=Color("fffdf0")
const DARK=Color("332b24")
const GOLD=Color("ce9135")
var c=Craft.new()
var pond=preload("res://pond_heron.gd").new()
var village=preload("res://village_birds.gd").new()
var hunters=[]
var kites=[]
var lights=[]
var lifted=0
var landings=0
var midday=false

func build(g):
 village.setup(g)
 # Preserve the world generation sequence used by subsequent village actors.
 for i in 11:
  var p=Vector3(g.rr(6,18),.37,g.rr(14,21))
  if i>7:p=Vector3(17.68+g.rr(-.4,1.6),.38,g.rr(4,9))
  var yaw=g.rr(0.,TAU)
  if i in [6,7,8]:p=Vector3(10.+i-5.,.37,50.3+(i-6)*3.5)
  _pond(g,p,yaw,i)
 for j in 2:_kite(g,j)
 for i in 14:_dragon(g,i)
 var material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.albedo_color=Color("eaff85")
 c.egg(Vector3.ZERO,Vector3.ONE*.019,SKY,5,3)
 var source=c.flush(g)
 source.material_override=material
 for j in 38:
  var glow=source if j==0 else source.duplicate()
  if j!=0:g.add_child(glow)
  var p=Vector3(7.3+11.4*fposmod(j*.618,1.),.57+1.21*fposmod(j*.721,1.),3.7+j*.46)
  if j%3==0:p=Vector3(-8.25+sin(j)*1.8,1.1+cos(j*5.)*.66,16.+j*.29)
  glow.position=p
  glow.cast_shadow=0
  glow.visibility_range_end=28.
  glow.hide()
  lights.append([glow,p,j*2.491])

func _wings(root,raptor):
 var out=[]
 for s in [-1,1]:
  var col=Color("6c4c35") if raptor else SKY
  var tips=Color("332725") if raptor else Color("ecebe1")
  var span=.84 if raptor else .435
  var elbow=X*s*span*.55-Z*.075
  c.face(-Z*.073,elbow,elbow+Z*.19,Z*.13,col)
  for j in 6:
   var u=j/5.
   var a=elbow+Z*u*.135
   var b=X*s*span*(1.-.24*u)+Z*(-.088+.234*u)
   c.face(a-Z*.026,b-Z*.012,b+Z*.018,a+Z*.044,tips.lightened(u*.09))
  out.append(c.flush(root,Vector3(.058*s,.029,0)))
 return out

func _pond(g,p,yaw,i):
 var body=Node3D.new()
 g.add_child(body)
 p.y=g.surface_height(p.x,p.z)+.284
 body.position=p
 body.rotation.y=yaw
 var bird=pond.make(body)
 bird.merge({"nest":p,"flight":0.,"angle":i*1.27,"trip":0,"span":0.,"start":p,"target":p,"id":i})
 g.egret_flock.append(bird)

func _kite(g,j):
 var body=Node3D.new()
 g.add_child(body)
 c.egg(Vector3.ZERO,Vector3(.099,.087,.241),Color("483023"))
 c.egg(-Z*.211,Vector3(.071,.073,.095),Color("94684e"))
 c.rod(-Z*.271,-Z*.322-U*.037,.028,DARK,.003)
 for s in [-1,1]:c.face(Z*.16,Z*.156+X*.053*s,Z*.406+X*.119*s,Z*.329,DARK)
 c.flush(body)
 kites.append({"body":body,"wings":_wings(body,true),"angle":j*PI,"orbit":Vector3(16.+j*54.,17.+j*5.,16.-j*74.)})

func _dragon(g,i):
 var home=Vector3(6.18+fposmod(i*2.359,12.),.64+.32*fposmod(i*.896,1.),(4.+i*1.44) if i<10 else 49.+(i-10)*2.1)
 var reed=home-Vector3(.037,home.y,0)
 c.rod(reed,home,.009,Color("878335"),.003,5)
 c.flush(g).visibility_range_end=29.
 var root=Node3D.new()
 g.add_child(root)
 root.position=home
 var tint=[Color("de5126"),Color("24a1c2"),Color("d09d2c")][i%3]
 c.rod(-Z*.012,Z*.062,.0054,tint,.0029,6)
 c.egg(Vector3.ZERO,Vector3(.008,.008,.017),tint,6,4)
 for s in [-1,1]:c.egg(Vector3(s*.005,.004,-.015),Vector3.ONE*.0056,Color("25372f"),6,3)
 var mesh=c.flush(root)
 mesh.visibility_range_end=20.
 var wings=[]
 var wing_mat=StandardMaterial3D.new()
 wing_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 wing_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 wing_mat.albedo_color=Color(.82,.953,.94,.48)
 for j in [-1,1]:
  for side in [-1,1]:
   var at=X*side*.053+Z*j*.011
   c.face(-Z*.004,at-Z*.006,at+Z*.005,Z*.005,SKY)
   var part=c.flush(root,Vector3(0,.006,.006*j))
   part.material_override=wing_mat
   part.visibility_range_end=20.
   part.cast_shadow=0
   wings.append(part)
 hunters.append({"body":root,"home":home,"from":home,"to":home,"clock":.32+i*.39,"legs":0,"span":.4,"wings":wings,"id":i,"phase":"rest"})

func _flush(b,g,away):
 var u=b.body
 var i=b.id
 var seed=i*1.21+b.trip*.91
 var far=Vector3(13.+sin(seed)*3.1,.37,53.+cos(seed)*3.1)
 var bank=Vector3(9.6+sin(seed)*2.55,.37,17.45+cos(seed)*2.67)
 if b.trip%3==1:bank=Vector3(17.61+sin(seed)*1.33,.38,6.+cos(seed)*1.91)
 var dest=bank if u.position.z>34. else far
 if dest.distance_to(away)<5.:dest=bank if dest==far else far
 dest.y=g.surface_height(dest.x,dest.z)+.284
 b.start=u.position
 b.target=dest
 b.span=maxf(2.4,b.start.distance_to(dest)/6.8)
 b.flight=.0001
 b.trip+=1
 g.birds_fled+=1
 lifted+=1
 for wing in b.wings:wing.show()

func _bird(b,g,dt,p,t):
 var u=b.body
 var dist=u.position.distance_squared_to(p)
 if dist>105.*105. and b.flight<=0.:u.hide();return
 u.visible=midday
 if not midday and b.flight<=0.:return
 if b.flight<=0.:
  var alert=dist<pow(4.4+minf(5.,absf(g.player_vehicle_speed)*.38),2.) or u.position.distance_squared_to(g.yard_dog.position)<12.25
  if not alert and g.fauna.herd.size()>2:alert=u.position.distance_squared_to(g.fauna.herd[2].root.position)<10.
  if alert:_flush(b,g,p)
  else:
   var phase=fposmod(t+b.angle,4.72)
   # Pause and stalk. A fast strike and slower recoil, with a still body.
   var peck=smoothstep(2.22,2.4,phase)*(1.-smoothstep(2.45,2.92,phase))
   pond.pose(b,peck,0.,.48*sin(t*.9+b.angle)*(1.-peck))
   return
 b.flight=minf(1.,b.flight+dt/b.span)
 var f=b.flight
 var d=b.target-b.start
 var side=U.cross(d).normalized()*sin(b.angle+1.)*2.4
 f-=.075*sin(TAU*f)
 var curl=sin(PI*f)
 u.position=b.start.lerp(b.target,f)+side*curl+U*(5.8*curl+.43*sin(PI*2.*f))
 var aim=d+side*PI*cos(f*PI)
 u.rotation.y=lerp_angle(u.rotation.y,atan2(-aim.x,-aim.z),1.-exp(-dt*10.))
 var lift=smoothstep(0.,.12,f)*(1.-smoothstep(.83,1.,f))
 u.rotation.z=.29*sin(b.angle+1.)*curl
 u.rotation.x=.22*cos(PI*f)+.37*smoothstep(.86,.98,f)
 pond.pose(b,0.,lift,0.)
 pond.flap(b,t,f)
 if f>=1.:
  for wing in b.wings:wing.hide()
  u.rotation.x=0.
  u.rotation.z=0.
  pond.pose(b,0.,0.,0.)
  u.position=b.target
  b.nest=b.target
  b.flight=0.
  landings+=1

func _hunt(h,p,t,dt,rain):
 var u=h.body
 var close=h.home.distance_squared_to(p)<20.*20.
 u.visible=close and midday
 if not u.visible:return
 var alert=p.distance_squared_to(u.position)<1.17 and h.phase=="rest"
 h.clock-=dt
 var phase=h.id*1.57+h.legs*2.39
 if h.clock<=0. or alert:
  if h.phase=="dart":
   u.position=h.to
   h.phase="rest" if h.to==h.home else "hover"
   h.clock=2.2+sin(phase) if h.phase=="rest" else .6+.38*sin(phase)
  else:
   h.from=u.position
   h.legs+=1
   h.to=h.home+Vector3(sin(phase)*1.23,.33+.31*sin(phase*1.1),cos(phase)*1.45)
   if (h.legs%4==0 or rain>.56) and not alert:h.to=h.home
   if alert:h.to=u.position+(u.position-p).normalized()*.8+U*.7
   h.span=clampf(u.position.distance_to(h.to)/3.6,.23,.73)
   h.clock=h.span
   h.phase="dart"
 if h.phase=="dart":
  var d=h.to-h.from
  u.position=h.from.lerp(h.to,smoothstep(0.,1.,1.-h.clock/h.span))
  if d.length_squared()>.00001:u.rotation.y=lerp_angle(u.rotation.y,atan2(-d.x,-d.z),1.-exp(-dt*23.))
 elif h.phase=="hover":u.position=h.to+U*.018*sin(16.*t+h.id)
 for j in 4:
  var angle=t*117.+floori(j*.5)*1.15+h.id
  var side=1. if j%2 else -1.
  h.wings[j].rotation.z=side*(.65*sin(angle) if h.phase!="rest" else .047)
  h.wings[j].rotation.x=.22*cos(angle) if h.phase!="rest" else 0.

func tick(g,dt,p,t):
 village.tick(g,dt,p,t)
 midday=g.mins>337. and g.mins<1129.
 for b in g.egret_flock:_bird(b,g,dt,p,t)
 for k in kites:
  var u=k.body
  u.visible=midday and g.weather_amount<.84
  if not u.visible:continue
  # Drift with the thermal while circling. Face the tangent to the flight.
  var a=t*.27+k.angle+.26*sin(t*.19+k.angle)
  var drift=Vector3(13.*sin(.073*t+k.angle),3.*sin(.115*t+k.angle),9.*cos(.087*t))
  var next=k.orbit+drift+Vector3(21.*cos(a),sin(a*1.7)*2.,24.*sin(a))
  var travel=next-u.position
  u.position=next
  if travel.length_squared()>.000001:
   u.rotation=Vector3(clampf(travel.normalized().y,-.30,.30),atan2(-travel.x,-travel.z),.31+.09*sin(a))
  var flap=maxf(0.,sin(.88*t+k.angle)-.71)
  for j in 2:k.wings[j].rotation.z=(2*j-1)*(.12+flap*1.41*sin(t*16.3))
 for h in hunters:_hunt(h,p,t,dt,g.weather_amount)
 var dusk=g.mins>=1106. or g.mins<331.
 for a in lights:
  var wave=sin(t*3.1+a[2])*.5+.5
  a[0].visible=dusk and wave>.72 and p.distance_squared_to(a[1])<28.*28.
  if not a[0].visible:continue
  a[0].position=a[1]+Vector3(.44*sin(t+a[2]),.24*sin(1.3*t+a[2]),.54*cos(t*.61+a[2]))
  a[0].scale=Vector3.ONE*(.18+smoothstep(.71,1.,wave))
