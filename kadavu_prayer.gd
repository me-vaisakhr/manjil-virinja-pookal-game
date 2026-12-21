extends RefCounted

# Each building owns its figures. The altar, sanctum and mihrab are in
# local -Z, so the site transform also sets the prayer direction.
const Identity=preload("res://identity.gd")
const Craft=preload("res://craft.gd")
const Portrait=preload("res://portrait.gd")
const Tailor=preload("res://tailor.gd")
const Hair=preload("res://hair14.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const COTTON=Color("fcf3dc")
const KASAVU=Color("dfa842")
enum Prayer { ROSARY, ANJALI, QIYAM }

var host
var people=[]
var leaders=[]
const Courts=preload("res://courts.gd")
const Fleet=preload("res://fleet.gd")
const Rider=preload("res://rider.gd")
var seed0=0

func setup(g,sites):
 var church=sites[0]
 var temple=sites[1]
 var mosque=sites[2]
 seed0=randi()%100000
 host=g
 var state=g.rng.state
 var batch=g.b
 g.b=Craft.new()
 # Quiet personal prayer in the nave, clear of the centre aisle.
 _place(church,Vector3(-.72,.046,1.41),Prayer.ROSARY,5,"712b44","b94e52")
 _place(church,Vector3(.74,.046,2.56),Prayer.ROSARY,16,"54768a")
 # Darshan from either side of the lamp, outside the inner enclosure.
 _place(temple,Vector3(-.93,0,7.36),Prayer.ANJALI,2,"942f44")
 _place(temple,Vector3(.92,0,7.51),Prayer.ANJALI,15,"fff6da")
 _place(temple,Vector3(-1.83,0,8.03),Prayer.ANJALI,8,"23594e","e2ae68")
 _place(mosque,Vector3(-.72,.334,3.1),Prayer.QIYAM,7,"6a9692")
 _place(mosque,Vector3(0,.334,3.1),Prayer.QIYAM,4,"d9e5e6")
 _place(mosque,Vector3(.72,.334,3.1),Prayer.QIYAM,3,"b8a28a")
 for i in sites.size():
  var k=i%3
  var leader=_place(sites[i],[Vector3(0,.05,-2.98),Vector3(-1.,.354,1.47),Vector3(0,.336,1.2)][k],k,[15,11,11][k],"fffbea","fcf3dc",true)
  leader.site_id=i
  leader.root.name=["Father","Poojari","Maulavi"][k]+str(i)
  leaders.append(leader)
 for j in people.size():
  var m=people[j]
  m.driver=j in [1,3,5]
  if m.driver:
   m.scooter=Fleet.mount(m.root.get_parent(),"scooter")
   m.scooter.visible=false
 g.b=batch
 g.rng.state=state


func _place(site:Node3D,at:Vector3,prayer:Prayer,index:int,shirt:String,cloth="fcf3dc",leader=false):
 var p=Identity.preset(index)
 p.footwear=2
 p.top=4 if p.female else 5
 p.bottom=3 if p.female else 1
 p.pattern=0
 p.shirt=Color(shirt)
 p.cloth=Color(cloth)
 p.trim=KASAVU
 p.border=2 if p.female else 1
 p.wrist=2 if p.female else 0
 p.tuck=false
 p.towel=false
 p.chain=p.female
 p.bindi=p.female and prayer==Prayer.ANJALI
 p.flower=p.bindi
 p.expression=0
 if prayer==Prayer.QIYAM:
  p.hair=3
  p.beard=6 if index==11 else 5
  p.top=3
  p.border=1
  p.trim=p.shirt.darkened(.14)
 elif prayer==Prayer.ANJALI and not p.female:
  p.top=8 if leader else 0
  p.court_shirt=not leader
  p.towel=leader
  p.towel_color=COTTON
 elif prayer==Prayer.ROSARY and p.female:
  p.hair=5
 Identity.derive(p)
 var m=host.person(Vector3.ZERO,p.shirt,p.cloth,0,p.female,0.,p)
 # These are site actors, outside the roaming NPC and dialogue lists.
 host.cast.pop_back()
 m.root.reparent(site,false)
 m.root.name="Worshipper%d"%index
 m.root.position=at
 m.prayer=prayer
 m.phase=index*2.4
 if prayer==Prayer.ANJALI:
  m.root.rotation.y=atan2(at.x,at.z+3.32)
 elif prayer==Prayer.ROSARY:
  m.root.rotation.y=atan2(at.x,at.z+6.)
  m.beads=_rosary(m.body)
  if p.female:_veil(m.head)
 else:
  _cap(m.head)
 m.at=at
 m.leader=leader
 m.face=m.root.rotation.y
 if leader:
  var b=Craft.new()
  if prayer==Prayer.ROSARY:
   b.box(Vector3(0,1.35,-.099),Vector3(.055,.039,.029),Color("faf9ee"))
   b.rod(Vector3(-.09,1.36,-.1),Vector3(0,1.113,-.211),.005,KASAVU)
   b.rod(Vector3(.09,1.36,-.1),Vector3(0,1.113,-.211),.005,KASAVU)
   b.box(Vector3(0,1.08,-.214),Vector3(.011,.09,.012),KASAVU)
   b.box(Vector3(0,1.094,-.214),Vector3(.052,.012,.012),KASAVU)
   b.flush(m.body)
  if prayer==Prayer.ANJALI:
   b.rod(Vector3(0,1.19,-.37),Vector3(0,1.222,-.37),.09,KASAVU,.14,14)
   for j in [-1,0,1]:b.egg(Vector3(.065*j,1.265,-.375),Vector3(.017,.047,.017),Color("ffbc32"))
   m.lamp=b.flush(m.body)
 else:people.append(m)
 footwear(m,index%2)
 return m

# Resolve both bones in the torso frame, then orient each palm separately.
# This keeps the wrists together across the different shoulder widths.
func _reach(m,i:int,wrist:Vector3,palm:Basis):
 var shoulder:Vector3=m.arms[i].position
 var pole=Vector3((2*i-1)*.38,-1.,-.32)
 var joint:Vector3=host.limb_joint(shoulder,wrist,pole,.284,.23)
 var upper=Basis(Quaternion(-Y,(joint-shoulder).normalized()))
 var lower=Basis(Quaternion(-Y,(wrist-joint).normalized()))
 m.arms[i].basis=upper
 m.fore[i].basis=upper.transposed()*lower
 m.hands[i].basis=lower.transposed()*palm

func _pose(m,t:float):
 host.pose(m,.016,0.,0)
 m.root.rotation.y=m.face
 if m.has("beads"):m.beads.visible=true
 var breath=sin(t*.72*m.cadence+m.stitch_phase)
 var pause=smoothstep(.14,.91,sin(t*.39+m.phase))
 if m.get("personal",false):pause=smoothstep(.5,3.6,t)*(1.-smoothstep(7.,10.,t))
 var lift=0.
 var lean=.015
 var pitch=.33
 var blink=smoothstep(.992,.999,sin(t*1.34+m.phase))
 if m.prayer==Prayer.ANJALI:
  lift=pause
  lean=.025+.11*lift
  pitch=.085+.205*lift
  blink=maxf(blink,smoothstep(.52,.83,lift))
 elif m.prayer==Prayer.ROSARY:
  lean=.035
  pitch=.16+.132*pause
  blink=maxf(blink,smoothstep(.28,.62,pause))
 # Turn about the hip line. Counter-rotate the pelvis and legs, so the
 # sole and hem remain level throughout the bow and the quiet breaths.
 if m.prayer==Prayer.QIYAM:
  lean+=.26*smoothstep(.54,.91,sin(t*.72))
 if m.get("leading",false) and m.prayer==Prayer.ROSARY:
  m.root.rotation.y=PI
 var torso=Basis(X,-lean+.005*breath)
 m.body.basis=torso
 m.body.position=Y*.771-torso*(Y*.79)
 m.hips.basis=torso.transposed()
 m.head.rotation.x=-pitch+.013*breath
 for i in 2:
  m.legs[i].basis=torso.transposed()
  var side=2.*i-1.
  if m.prayer==Prayer.QIYAM:
   # The right palm rests on the left wrist below the chest.
   var front=[.195,.175,.207,.231,.194][m.profile.build]
   var wrist=Vector3(-.065 if i==0 else .01,1.086+.01*i+.002*breath,-front-.063*i)
   _reach(m,i,wrist,Basis(-side*Z,side*X,-Y))
  else:
   var height=(1.138 if m.prayer==Prayer.ROSARY else 1.20)+lift*.187+.004*breath
   var depth=-.282-.036*lift
   if m.has("lamp") and m.lamp.visible:
    height=1.18+.066*sin(t*2.)
    depth=-.36
    m.lamp.position=Vector3(.097*cos(t*2.),height-1.18,0.)
   var palm=Basis(X,PI-(.78 if m.prayer==Prayer.ROSARY else .28-.26*lift))
   _reach(m,i,Vector3(side*.028+(m.lamp.position.x if m.has("lamp") and m.lamp.visible else 0.),height,depth),palm)
   if i==0 and m.has("beads"):
    m.beads.transform=Transform3D(torso.transposed(),Vector3(0,height+.039,depth-.052))
 Tailor.animate(m,t*.72,0.)
 Hair.animate(m,t,0.)
 Portrait.animate(m,blink,Vector2(0,-.63),.035,0.,0.)

# Off-white prayer cap with a narrow woven band on the short-cropped head.
func _cap(head:Node3D):
 var b=Craft.new()
 var stitch=Color("d8c7a0")
 var profile=[[.217,.128],[.223,.133],[.229,.133],[.243,.133],[.247,.133],[.289,.122],[.323,.09],[.342,.048],[.346,0.]]
 for j in range(1,profile.size()):
  var dye=stitch if j in [2,4] else COTTON
  var bottom=profile[j-1]
  var top=profile[j]
  for i in 32:
   var a=i*TAU/32.
   var u=Vector3(sin(a),0,-cos(a)*1.19)
   var v=Vector3(sin(a+TAU/32.),0,-cos(a+TAU/32.)*1.19)
   b.face(Y*bottom[0]+u*bottom[1],Y*top[0]+u*top[1],Y*top[0]+v*top[1],Y*bottom[0]+v*bottom[1],dye)
 b.flush(head,-Z*.0095).name="PrayerCap"

# An ivory head covering falls behind the bun, edged in fine gold.
func _veil(head:Node3D):
 var b=Craft.new()
 var last=[]
 for row in [[.356,.001,.001,0.],[.342,.076,.096,0.],[.305,.117,.136,.43],[.247,.143,.166,.75],[.19,.155,.176,.95],[.119,.163,.222,1.09],[.03,.173,.238,1.1],[-.07,.201,.245,1.17],[-.157,.241,.25,1.24]]:
  var ring=[]
  for i in 41:
   var a=lerpf(row[3],TAU-row[3],i/40.)
   var drape=1.+.034*sin(a*13.)*smoothstep(.0,.21,.19-row[0])
   var p=Vector3(sin(a)*row[1]*drape,row[0],-cos(a)*row[2]*drape)
   ring.append(p)
   if not last.is_empty() and i>0:
    b.face(p,ring[i-1],last[i-1],last[i],COTTON)
   if not last.is_empty() and i in [0,40] and row[3]>0.:
    b.rod(last[i],p,.003,KASAVU,-1.,5)
  last=ring
 b.flush(head).name="HeadCovering"

func _rosary(body:Node3D):
 var b=Craft.new()
 var wood=Color("64321e")
 # Split the loop at its midpoint between the hands. Each half has
 # two decades and half of the middle one, separated by larger beads.
 for side in [-1,1]:
  var prev=Vector3.ZERO
  for i in range(1,29):
   var u=(i-.5)/27.5
   var point=Vector3(side*.023*pow(maxf(0.,sin(PI*u)),.63),-.239*u,0)
   b.rod(prev,point,.0013,KASAVU,-1.,4)
   if i<28:
    var large=i in [6,17]
    b.egg(point,Vector3.ONE*(.005 if large else .0034),KASAVU if large else wood,6,4)
   prev=point
 b.egg(-Y*.239,Vector3(.008,.01,.004),KASAVU,8,5)
 b.rod(-Y*.239,-Y*.31,.0015,KASAVU,-1.,5)
 for i in 5:
  var large=i in [0,4]
  b.egg(-Y*(.256+i*.011),Vector3.ONE*(.005 if large else .0034),KASAVU if large else wood,6,4)
 b.box(-Y*.336,Vector3(.007,.054,.005),KASAVU)
 b.box(-Y*.325,Vector3(.032,.007,.006),KASAVU)
 return b.flush(body)

# The shoes are separate meshes. Leave the same pair at the threshold.
func footwear(m,style):
 m.shoes=[]
 for j in 2:
  var b=Craft.new()
  var dye=Color("562e1f") if style else Color("28252a")
  b.egg(Vector3(0,-.06,-.05),Vector3(.081,.018,.153),dye)
  b.egg(Vector3(0,-.015,-.09),Vector3(.078,.043 if style else .061,.048 if style else .11),dye.lightened(.08))
  m.shoes.append(b.flush(m.feet[j]))

func shoes(m,off,spot):
 for j in 2:
  var shoe=m.shoes[j]
  var parent=m.root.get_parent() if off else m.feet[j]
  if shoe.get_parent()!=parent:shoe.reparent(parent,false)
  shoe.position=spot+Vector3(.154*j,.084,0.) if off else Vector3.ZERO
  shoe.visible=m.root.visible

func walk(m,from,to,u,dt):
 m.root.position=from.lerp(to,u)
 var delta=to-from
 m.root.rotation.y=atan2(-delta.x,-delta.z)
 host.pose(m,dt,1.36,0)
 host.finish_clothes(m)
 if m.has("beads"):m.beads.visible=false

func duty(m,t,dt):
 var k=m.prayer
 var now=host.mins
 var shift=[[300,1200],[300,690] if now<855 else [1020,1200],[285,1275]][k]
 var lead=Courts.service(k,now,host.day)
 m.leading=lead
 var away=minf(now-shift[0],shift[1]-now)
 # The parish house and the priest's quarters are off the side path.
 m.root.visible=away>=-4.
 if m.has("lamp"):m.lamp.visible=lead
 var door=Vector3(-.42 if k!=1 else -1.,0.,6.45)
 shoes(m,away>=0.,Vector3(-2.86,0,6.68))
 if not m.root.visible:return
 var home=Vector3(-8.52,0.,13. if m.site_id==0 else 17.)
 if away<0.:
  if now<shift[0]:walk(m,home,door,(away+4.)/4.,dt)
  else:walk(m,door,home,-away/4.,dt)
 elif away<2.:
  if now<shift[0]+2.:walk(m,door,m.at,away/2.,dt)
  else:walk(m,m.at,door,1.-away/2.,dt)
 else:
  m.root.position=m.at
  if lead:_pose(m,t)
  else:
   m.root.rotation.y=0.
   host.pose(m,dt,0.,0)
   if m.has("beads"):m.beads.visible=false
   # Read at the lectern or tend the lamps between services.
   var hand=Vector3(.17,1.04+.12*sin(t*.7),-.32)
   _reach(m,1,hand,Basis(X,-.9))
   m.head.rotation.x=-.28

func visit(m,site,i,j,t,dt):
 var k=m.prayer
 var now=host.mins
 var offset=fposmod(seed0*.243+j*13.17+i*2.13,18.)
 var slot=floori((now+offset)/18.)
 var start=slot*18.-offset
 var draw=posmod(hash(Vector4i(seed0+host.day,i,j,slot)),100)
 var service=Courts.service(k,start+7.,host.day)
 var span=11.+draw%5
 var u=now-start
 var enabled=draw<(94 if service else 47) and Courts.opened(k,start) and Courts.opened(k,start+span) and u<span
 if m.root.get_parent()!=site:
  m.root.reparent(site,false)
  if m.driver:m.scooter.reparent(site,false)
 m.root.visible=enabled
 if m.driver:m.scooter.visible=enabled
 var left=minf(u,span-u)
 var inbound=u<span*.5
 var lane=signf(m.at.x)*.64
 var gate=Vector3(lane,0,6.48)
 var rack=Vector3(1.86+(j%3)*.48,0,6.52)
 shoes(m,left>=3.4,rack)
 if not enabled:return
 if k==Prayer.ANJALI and (m.has('kuri') or not inbound):
  sandalwood(m).visible=not inbound and left<4.78
 var path=Vector3(lane*4.,0.,23.)
 if i==0:path.x=-3.46
 if m.driver:
  var scooter=m.scooter
  var drive=clampf(left/1.24,0.,1.)
  scooter.position=Vector3(4.12,.008,lerpf(24.,12.,drive))
  scooter.rotation.y=PI
  path=scooter.position+Vector3(-.525,0,.15)
  # Trace a half circle out of the parking bay before rejoining the approach.
  var distance=12.*drive
  var steer=0.
  if not inbound and drive<1.:
   var radius=1.42
   var arc=PI*radius
   var travel=(1.-drive)*(12.+arc)
   var turn=minf(PI,travel/radius)
   scooter.position.x+=radius*(1.-cos(turn))
   scooter.position.z=12.-radius*sin(turn)+maxf(0.,travel-arc)
   scooter.rotation.y=PI-turn
   distance=12.+travel
   if travel<arc:steer=-.52
  for key in ["FrontWheel","RearWheel"]:scooter.get_node(key).rotation.x=distance*3.25
  if left<1.59:
   var mount=1.-smoothstep(1.24,1.59,left)
   Rider.place(host,m,scooter,"scooter",mount,2.3 if drive<1. else 0.,steer,0.,dt,1.,drive)
   if m.has("beads"):m.beads.visible=false
   return
 var begin=1.59 if m.driver else 0.
 if left<3.22:
  var amount=(left-begin)/(3.22-begin)
  if i==0:
   var edge=Vector3(3.46 if m.driver else -3.46,0.,7.)
   if amount<.76:walk(m,path,edge,amount/.76,dt)
   else:walk(m,edge,gate,(amount-.76)/.24,dt)
   if not inbound:m.root.rotation.y+=PI
  elif inbound:walk(m,path,gate,amount,dt)
  else:walk(m,gate,path,1.-amount,dt)
 elif left<3.58:
  m.root.position=gate
  host.pose(m,dt,0.,0)
  m.body.rotation.x=-.56*sin(PI*(left-3.22)/.36)
 elif left<4.78:
  var amount=(left-3.58)/1.2
  if inbound:walk(m,gate,m.at,amount,dt)
  else:walk(m,m.at,gate,1.-amount,dt)
 else:
  m.root.position=m.at
  _pose(m,t)

func tick(t,sites,dt):
 var eye=host.cam.global_position
 var nearest=[null,null,null]
 for i in sites.size():
  var site=sites[i]
  var m=leaders[i]
  if eye.distance_squared_to(site.global_position)>72.*72.:
   m.root.visible=false
   for shoe in m.shoes:shoe.visible=false
   continue
  nearest[i%3]=i
  duty(m,t,dt)
 for j in people.size():
  var m=people[j]
  var i=nearest[m.prayer]
  if i==null:
   m.root.visible=false
   if m.driver:m.scooter.visible=false
   for shoe in m.shoes:shoe.visible=false
  else:visit(m,sites[i],i,j,t,dt)

# Follow the forehead contour and inherit the portrait's individual proportions.
func sandalwood(m):
 if m.has("kuri") and is_instance_valid(m.kuri):return m.kuri
 var face=m.head.get_node("Portrait")
 var b=Craft.new()
 for i in range(-6,7):
  var x=i*.0038
  var height=.0064-.00057*absf(i)
  b.egg(Portrait._front(m.profile,x,.194+.0006*sin(i*2.),.0022),Vector3(.004,height,.0024),Color("f5d080"),10,6)
 m.kuri=b.flush(face)
 m.kuri.name="ChandanaKuri"
 return m.kuri
