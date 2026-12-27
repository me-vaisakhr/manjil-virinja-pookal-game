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

# Stable visitor slots keep the daily timetable and driver identities
# independent of the order in which the player discovers the sites.
const VISITORS=[
 [Prayer.ROSARY,Vector3(-.72,.046,1.41),5,"712b44","b94e52"],
 [Prayer.ROSARY,Vector3(.74,.046,2.56),16,"54768a","fcf3dc"],
 [Prayer.ANJALI,Vector3(-.93,0,7.36),2,"942f44","fcf3dc"],
 [Prayer.ANJALI,Vector3(.92,0,7.51),15,"fff6da","fcf3dc"],
 [Prayer.ANJALI,Vector3(-1.83,0,8.03),8,"23594e","e2ae68"],
 [Prayer.QIYAM,Vector3(-.72,.334,3.1),7,"6a9692","fcf3dc"],
 [Prayer.QIYAM,Vector3(0,.334,3.1),4,"d9e5e6","fcf3dc"],
 [Prayer.QIYAM,Vector3(.72,.334,3.1),3,"b8a28a","fcf3dc"]]

func setup(g,sites):
 seed0=randi()%100000
 host=g
 leaders.resize(sites.size())
 people.resize(VISITORS.size())

func build_next(site,i):
 var k=i%3
 var j=-1
 if leaders[i]:
  for slot in VISITORS.size():
   if VISITORS[slot][0]==k and not people[slot]:
    j=slot
    break
  if j<0:return false
 var state=host.rng.state
 var batch=host.b
 host.b=Craft.new()
 if j<0:
  var leader=_place(site,[Vector3(0,.05,-2.98),Vector3(-1.,.354,1.47),Vector3(0,.336,1.2)][k],k,[15,11,11][k],"fffbea","fcf3dc",true)
  leader.site_id=i
  leader.root.name=["Father","Poojari","Maulavi"][k]+str(i)
  leaders[i]=leader
 else:
  var row=VISITORS[j]
  var m=_place(site,row[1],k,row[2],row[3],row[4])
  people[j]=m
  m.driver=j in [1,3,5]
  if m.driver:
   m.scooter=Fleet.mount(site,"scooter")
   m.scooter.visible=false
 host.b=batch
 host.rng.state=state
 return true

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
  p.hair=Hair.CREW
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
   var desk=Vector3(-.86,.055,-2.52)
   b.box(desk+Y*.03,Vector3(.38,.06,.34),Color("60341e"))
   b.rod(desk,desk+Y*1.04,.074,Color("814829"))
   b.box(desk+Y*1.04,Vector3(.48,.05,.318),Color("60341e"))
   for side in [-1.,1.]:
    var page=desk+Y*1.101+X*side*.097
    var slope=Basis(Z,side*.14)
    b.box(page-Y*.021,Vector3(.202,.018,.274),Color("882a26"),slope)
    b.box(page,Vector3(.19,.031,.264),COTTON,slope)
    for line in 7:b.box(page+Y*.017+Z*(line-3)*.027,Vector3(.144,.002,.005),Color("795244"),slope)
   b.flush(site).name="Lectern"
   var read_at=Vector3(desk.x,.05,-2.96)
   var aisle=Vector3(0,.05,-1.12)
   # Step around the book stand before turning down the aisle. The direct
   # diagonal cuts through its near corner when the priest finishes reading.
   var beside=read_at+X*.43
   var clear=read_at+X*.68+Z*.214
   m.route=[[0.,m.at,0.],[3.,m.at,0.],[4.,m.at,PI/2],[5.,read_at,PI/2],
    [6.,read_at,PI],[11.,read_at,PI],[11.7,read_at,1.5*PI],[12.15,beside,1.48*PI],
    [12.53,clear,1.075*PI],[14.2,aisle,1.03*PI],
    [15.,aisle,PI],[20.,aisle,PI],[21.,aisle,TAU],[23.,m.at,TAU],[24.,m.at,TAU]]
  if prayer==Prayer.ANJALI:
   b.rod(Vector3(0,1.19,-.37),Vector3(0,1.222,-.37),.09,KASAVU,.14,14)
   for j in [-1,0,1]:b.egg(Vector3(.065*j,1.265,-.375),Vector3(.017,.047,.017),Color("ffbc32"))
   m.lamp=b.flush(m.body)
   _supplies(m,site,b)
   var out=atan2(m.at.x-PREP.x,m.at.z-PREP.z)
   var shrine=atan2(PREP.x-OFFER.x,PREP.z-OFFER.z)
   var steps=atan2(OFFER.x-STEPS.x,OFFER.z-STEPS.z)
   m.route=[[0.,m.at,m.face],[.7,m.at,out],[1.9,PREP,out],[2.6,PREP,PI/2],
    [13.,PREP,PI/2],[14.,PREP,shrine],[16.,OFFER,shrine],[17.,OFFER,0.],
    [26.,OFFER,0.],[27.,OFFER,steps],[30.,STEPS,steps],[31.,STEPS,PI],
    [34.5,STEPS,PI],[35.5,STEPS,0.],[38.,m.at,0.],[40.,m.at,m.face]]
 footwear(m,index%2)
 return m

# Resolve both bones in the torso frame, then orient each palm separately.
# This keeps the wrists together across the different shoulder widths.
func _reach(m,i:int,wrist:Vector3,palm:Basis,amount=1.):
 var shoulder:Vector3=m.arms[i].position
 var pole=Vector3((2*i-1)*.38,-1.,-.32)
 var joint:Vector3=host.limb_joint(shoulder,wrist,pole,.284,.23)
 var upper=Basis(Quaternion(-Y,(joint-shoulder).normalized()))
 var lower=Basis(Quaternion(-Y,(wrist-joint).normalized()))
 if amount<1.:
  m.arms[i].basis=m.arms[i].basis.slerp(upper,amount)
  m.fore[i].basis=m.fore[i].basis.slerp(upper.transposed()*lower,amount)
  m.hands[i].basis=m.hands[i].basis.slerp(lower.transposed()*palm,amount)
  return
 m.arms[i].basis=upper
 m.fore[i].basis=upper.transposed()*lower
 m.hands[i].basis=lower.transposed()*palm

func _pose(m,t:float,amount=1.,arrival=0.):
 m.praying=true
 m.stride=0.
 host.pose(m,.016,0.,0)
 m.root.rotation.y=m.face
 if m.has("beads"):m.beads.visible=amount>.93
 var breath=sin(t*.72*m.cadence+m.stitch_phase)
 var pause=smoothstep(.14,.91,sin(t*.39+m.phase))
 if m.get("personal",false):pause=smoothstep(.5,3.6,t)*(1.-smoothstep(7.,10.,t))
 var lift=0.
 var lean=.015
 var pitch=.33
 var blink=smoothstep(.992,.999,sin(t*1.34+m.phase))
 if m.prayer==Prayer.ANJALI:
  lift=maxf(pause,arrival)
  lean=.025+.11*lift+.145*arrival
  pitch=.085+.205*lift
  blink=maxf(blink,smoothstep(.52,.83,lift))
 elif m.prayer==Prayer.ROSARY:
  lean=.035+.185*arrival
  pitch=.16+.132*pause+.105*arrival
  blink=maxf(blink,arrival)
  blink=maxf(blink,smoothstep(.28,.62,pause))
 # Turn about the hip line. Counter-rotate the pelvis and legs, so the
 # sole and hem remain level throughout the bow and the quiet breaths.
 if m.prayer==Prayer.QIYAM:
  lean+=.26*smoothstep(.54,.91,sin(t*.72))*(1.-arrival)
 if m.get("leading",false) and m.prayer==Prayer.ROSARY:
  m.root.rotation.y=PI
 var torso=Basis(X,(-lean+.005*breath)*amount)
 m.body.basis=torso
 m.body.position=Y*.771-torso*(Y*.79)
 m.hips.basis=torso.transposed()
 m.head.rotation=Vector3((-pitch+.013*breath)*amount,0.,0.)
 for i in 2:
  m.legs[i].basis=torso.transposed()
  m.knees[i].basis=Basis.IDENTITY
  var side=2.*i-1.
  if m.prayer==Prayer.QIYAM:
   # The right palm rests on the left wrist below the chest.
   var front=[.195,.175,.207,.231,.194][m.profile.build]
   var wrist=Vector3(-.065 if i==0 else .01,1.086+.01*i+.002*breath,-front-.063*i)
   var palm=Basis(-side*Z,side*X,-Y)
   if arrival>0.:
    # Raise both palms on entering standing prayer, then fold them.
    # Keep the forearms clear of the face and within this worshipper's row.
    wrist=wrist.lerp(Vector3(.21*side,1.507,-.245),arrival)
    wrist.z-=.115*sin(PI*arrival)
    palm=palm.slerp(Basis(side*Z,-Y,side*X),arrival)
    preload("res://hand_form.gd").flex(m.hands[i],.77*arrival,0.)
   _reach(m,i,wrist,palm,amount)
  else:
   var height=(1.138 if m.prayer==Prayer.ROSARY else 1.20)+lift*.187+.004*breath
   var depth=-.282-.036*lift
   if m.has("lamp") and m.lamp.visible:
    height=1.18+.066*sin(t*2.)
    depth=-.36
    m.lamp.position=Vector3(.097*cos(t*2.),height-1.18,0.)
   var palm=Basis(X,PI-(.78 if m.prayer==Prayer.ROSARY else .28-.26*lift))
   var half=.028
   if m.prayer==Prayer.ANJALI and not m.get("leader",false) and not m.get("personal",false):
    # Use the actual hand width to bring both palms together.
    half=.168*m.hands[i].mesh.get_aabb().size.y
    palm=Basis(X,PI-.27+.16*lift)*Basis(Y,-.182*side)*Basis(Z,-.053*side)
    preload("res://hand_form.gd").flex(m.hands[i],.93*amount,0.)
   _reach(m,i,Vector3(side*half+(m.lamp.position.x if m.has("lamp") and m.lamp.visible else 0.),height,depth),palm,amount)
   if i==0 and m.has("beads"):
    m.beads.transform=Transform3D(torso.transposed(),Vector3(0,height+.039,depth-.052))
 host.finish_clothes(m)
 Tailor.animate(m,t*.72,0.)
 Hair.animate(m,t,0.)
 Portrait.animate(m,blink*amount,Vector2(0,-.63*amount),.035,0.,0.)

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
 var cap=b.flush(head,-Z*.0095)
 cap.name="PrayerCap"
 Portrait.fit(head,cap)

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
 var veil=b.flush(head)
 veil.name="HeadCovering"
 Portrait.fit(head,veil)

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

# The prayer pose counter-rotates the pelvis and animates the eyelids
# independently of the normal walk cycle. Release them before leaving.
func _ordinary_pose(m,dt,speed=0.):
 m.hips.basis=Basis.IDENTITY
 m.head.basis=Basis.IDENTITY
 if m.get("praying",false):
  m.praying=false
  Portrait.animate(m,0.,Vector2.ZERO,.035,0.,0.)
 if speed==0.:m.stride=0.
 host.pose(m,dt,speed,0)

func walk(m,from,to,u,dt,minutes=0.):
 m.root.position=from.lerp(to,u)
 var delta=to-from
 # Rise at the entrance steps, then keep both soles at floor height.
 # Only the approach between the shoe rack and the prayer area changes level.
 if from.y!=to.y:
  var z=m.root.position.z
  if m.prayer==Prayer.QIYAM:
   m.root.position.y=.324-.108*(smoothstep(4.99,5.25,z)+smoothstep(5.4,5.68,z)+smoothstep(5.8,6.06,z))
   m.root.position.y+=(maxf(from.y,to.y)-.324)*(1.-smoothstep(3.4,3.55,z))
  elif m.prayer==Prayer.ANJALI:
   m.root.position.y=.354*(1.-smoothstep(4.56,5.16,z))
 m.root.rotation.y=atan2(-delta.x,-delta.z)
 var speed=delta.length()*host.atmosphere.STEP/minutes if minutes>0. else 1.36
 _ordinary_pose(m,dt,speed)
 host.finish_clothes(m)
 if m.has("beads"):m.beads.visible=false

# Work in the mandapam, clear of the two doors and the centre aisle.
const PREP=Vector3(-1.24,.354,2.44)
const OFFER=Vector3(-.15,.354,.69)
const STEPS=Vector3(-.92,.354,4.03)
const TRAY=Vector3(-.065,1.065,-.321)
const BLOOMS=[Color("ffb316"),Color("fff4cb"),Color("d93238"),Color("fff4cb"),Color("ff931e")]

func _flower(b,p,c):
 for j in 6:
  b.egg(p+Z.rotated(Y,j*TAU/6.)*.022,Vector3(.019,.016,.019),c,6,3)
 b.egg(p+Y*.014,Vector3(.017,.013,.017),KASAVU,6,3)

const DISH=Vector3(.04,1.229,.224)

func _offering(i):
 return DISH+Vector3((i-2)*.071,.036,.049*sin(i*PI*.5))

func _supplies(m,site,b):
 b.rod(DISH-Y*.875,DISH-Y*.802,.133,KASAVU,.059,14)
 b.rod(DISH-Y*.802,DISH-Y*.058,.041,Color("ac6b26"),.029,12)
 b.rod(DISH-Y*.058,DISH,.048,KASAVU,.201,18)
 b.ring(DISH,X,Z,.201,.009,KASAVU)
 var table=PREP+Vector3(-.414,0,-.197)
 for dx in [-.12,.12]:
  for dz in [-.19,.19]:
   b.rod(table+Vector3(dx,0,dz),table+Vector3(dx,.847,dz),.032,Color("603423"))
 b.box(table+Y*.85,Vector3(.346,.054,.494),Color("894726"))
 var bowl=table+Y*.88
 b.rod(bowl,bowl+Y*.09,.091,Color("b97423"),.159,16)
 b.ring(bowl+Y*.09,X,Z,.157,.009,KASAVU)
 for j in 15:
  _flower(b,bowl+Y*(.104 if j<10 else .129)+X.rotated(Y,j*TAU/10.)*(.115 if j<10 else .052),BLOOMS[j%5])
 b.flush(site).name="FlowerBasket"
 b.rod(-Y*.016,Y*.008,.137,Color("c58528"),.168,20)
 b.ring(Y*.008,X,Z,.167,.008,KASAVU)
 m.tray=b.flush(m.body,TRAY)
 m.flowers=[]
 for j in 5:
  _flower(b,Vector3.ZERO,BLOOMS[j])
  m.flowers.append(b.flush(site))
 m.basket=bowl+Y*.155

# Start and finish each round at the service position. Derive progress
# from village time so leaving and streaming back in requires no replay.
func _pooja(m,now,t,dt):
 var start=302. if now<690. else 1022.
 var end=688. if now<690. else 1198.
 for h in Courts.TEMPLE_HOURS:
  if now>=h+Courts.PUJA_MINUTES:start=maxf(start,h+Courts.PUJA_MINUTES)
  elif h>now:end=minf(end,h)
 var duration=(end-start)/maxf(1.,roundf((end-start)/10.))
 var u=fposmod(now-start,duration)*40./duration
 _follow_route(m,u,40.*host.atmosphere.STEP/duration,dt)
 var pick=clampf((u-3.)/2.,0.,5.)
 var give=clampf((u-17.)/1.5,0.,5.)
 var blessing=smoothstep(30.,31.,u)*(1.-smoothstep(33.5,34.5,u))
 var bow=sin(PI*smoothstep(24.5,26.,u))
 m.head.rotation.x=-.33*smoothstep(2.,3.,u)*(1.-smoothstep(13.,14.,u))-.37*bow-.13*blessing
 m.head.rotation.y=.08*sin(t*1.7)
 m.tray.visible=true
 _reach(m,0,TRAY+Vector3(-.031,-.04,.052),Basis(X,PI*.5))
 var wrist=Vector3(.22,.927,-.221)
 var palm=Basis(X,.78)
 var site=m.root.get_parent()
 for i in 5:
  var flower=m.flowers[i]
  var slot=TRAY+Y*.034+X.rotated(Y,i*TAU/5.)*.089
  var plate=site.to_local(m.body.to_global(slot))
  var altar=_offering(i)
  var placing=u>=17.
  var amount=clampf((give if placing else pick)-i,0.,1.)
  var progress=smoothstep(.16,.75,amount)
  var from=plate if placing else m.basket
  var to=altar if placing else plate
  flower.visible=u>=3. and (placing or pick>i)
  flower.position=from.lerp(to,progress)+Y*.136*sin(PI*progress)
  if amount>0. and amount<1.:
   var reach=smoothstep(0.,.16,amount)*(1.-smoothstep(.75,1.,amount))
   var target=m.body.to_local(site.to_global(flower.position))+Vector3(0,.047,.046)
   wrist=wrist.lerp(target,reach)
   palm=Basis(X,.78+.31*reach)
 if blessing>0.:
  wrist=wrist.lerp(Vector3(.246,1.381,-.326),blessing)
  palm=Basis(X,lerpf(.78,PI-.16,blessing))
 _reach(m,1,wrist,palm)
 host.finish_clothes(m)
 Portrait.animate(m,smoothstep(.99,1.,sin(t*1.8)),Vector2(0,m.head.rotation.x),.012,0.,0.)

func _follow_route(m,u,rate,dt):
 var route=m.route
 var j=1
 while j<route.size()-1 and u>route[j][0]:j+=1
 var a=route[j-1]
 var b=route[j]
 var phase=(u-a[0])/(b[0]-a[0])
 var speed=a[1].distance_to(b[1])*rate/(b[0]-a[0])
 m.root.position=a[1].lerp(b[1],phase)
 m.root.rotation.y=lerp_angle(a[2],b[2],smoothstep(0.,1.,phase))
 _ordinary_pose(m,dt,speed)
 return speed

func _parish(m,now,t,dt):
 # Complete whole rounds between arrival and departure, including on clock skips.
 var duration=896./149.
 var u=fposmod(now-302.,duration)*24./duration
 var speed=_follow_route(m,u,24.*host.atmosphere.STEP/duration,dt)
 if speed==0.:
  # Plant both soles even if the previous sample was mid-stride.
  m.stride=0.
  m.body.transform=Transform3D.IDENTITY
  for i in 2:
   m.legs[i].basis=Basis.IDENTITY
   m.knees[i].basis=Basis.IDENTITY
  if u<3. or u>=23. or (u>=15. and u<20.):
   var heading=m.root.rotation.y
   _pose(m,t)
   m.root.rotation.y=heading
   if u<3.:m.head.rotation.x-=.36*sin(PI*u/3.)
   elif m.leading and u>=15. and u<20.:
    m.beads.hide()
    var lift=sin(PI*(u-15.)/5.)
    _reach(m,1,Vector3(.16+.11*lift,1.12+.31*lift,-.31),Basis(X,2.7))
   return
  if u>=6. and u<11.:
   m.head.rotation=Vector3(-.49,.12*sin((u-6.)*2.),0.)
   for i in 2:
    var sweep=.09*sin((u-6.)*2.) if i==1 else 0.
    _reach(m,i,Vector3((2*i-1)*.153+sweep,1.16,-.351),Basis(X,PI/2))
 host.finish_clothes(m)

func duty(m,t,dt):
 var k=m.prayer
 var now=host.mins
 var shift=[[300,1200],[300,690] if now<855 else [1020,1200],[285,1275]][k]
 var lead=Courts.service(k,now,host.day)
 m.leading=lead
 var away=minf(now-shift[0],shift[1]-now)
 # The parish house and the priest's quarters are off the side path.
 m.root.visible=away>=-4.
 if k==Prayer.ANJALI:
  m.lamp.visible=lead
  if not lead and away>=2.:
   shoes(m,true,Vector3(-2.86,0,6.68))
   _pooja(m,now,t,dt)
   return
  m.tray.hide()
  for i in m.flowers.size():
   m.flowers[i].visible=lead
   if lead:m.flowers[i].position=_offering(i)
 var door=Vector3(-.42 if k!=1 else -1.,0.,6.45)
 shoes(m,away>=0.,Vector3(-2.86,0,6.68))
 if not m.root.visible:return
 if k==Prayer.ROSARY:
  m.beads.hide()
  if away>=2.:
   _parish(m,now,t,dt)
   return
 if away<0.:
  var path=[door]+Courts.staff_lane(host.holy_sites.plots[m.site_id])
  if now<shift[0]:path.reverse()
  var distance=0.
  for j in range(1,path.size()):distance+=path[j-1].distance_to(path[j])
  var remaining=distance*(1.+away/4. if now<shift[0] else -away/4.)
  for j in range(1,path.size()):
   var length0=path[j-1].distance_to(path[j])
   if remaining<=length0 or j==path.size()-1:
    walk(m,path[j-1],path[j],minf(remaining/length0,1.),dt)
    break
   remaining-=length0
 elif away<2.:
  if now<shift[0]+2.:walk(m,door,m.at,away/2.,dt,2.)
  else:walk(m,m.at,door,1.-away/2.,dt,2.)
 else:
  m.root.position=m.at
  if lead:_pose(m,t)
  else:
   m.root.rotation.y=0.
   _ordinary_pose(m,dt)
   if m.has("beads"):m.beads.visible=false
   # Read at the lectern or tend the lamps between services.
   var hand=Vector3(.17,1.04+.12*sin(t*.7),-.32)
   _reach(m,1,hand,Basis(X,-.9))
   m.head.rotation.x=-.28
   host.finish_clothes(m)

# Time since both feet reached the mark, in village minutes. Deriving
# the one-off arrival from the trip also survives time skips and reloads.
func _settle(m,t,elapsed,inbound):
 var amount=smoothstep(0.,.24,elapsed)
 var entry=0.
 if inbound:
  if m.prayer==Prayer.QIYAM:entry=1.-smoothstep(.25,.52,elapsed)
  else:entry=smoothstep(.115,.31,elapsed)-smoothstep(.43,.69,elapsed)
 _pose(m,t,amount,entry)
 if m.prayer!=Prayer.ROSARY:m.root.rotation.y=lerp_angle(0. if inbound else PI,m.face,amount)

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
 # Stop outside the prayer rows, with a separate pair of sandals beside each lane.
 if k==Prayer.ANJALI:
  gate=Vector3(m.at.x,0.,9.55)
  rack=gate+Vector3(signf(m.at.x)*.42-.077,0.,0.)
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
  elif inbound:walk(m,path,gate,amount,dt,3.22-begin)
  else:walk(m,gate,path,1.-amount,dt,3.22-begin)
 elif left<3.58:
  m.root.position=gate
  if k!=Prayer.ROSARY:
   var heading=atan2(path.x-gate.x,path.z-gate.z)
   m.root.rotation.y=lerp_angle(heading+(0. if inbound else PI),0. if inbound else PI,smoothstep(3.22,3.58,left))
  _ordinary_pose(m,dt)
  m.body.rotation.x=-.56*sin(PI*(left-3.22)/.36)
  host.finish_clothes(m)
 elif k!=Prayer.ROSARY:
  var duration=gate.distance_to(m.at)*host.atmosphere.STEP/1.22
  var progress=clampf((left-3.58)/duration,0.,1.)
  if progress<1.:
   if inbound:walk(m,gate,m.at,progress,dt,duration)
   else:walk(m,m.at,gate,1.-progress,dt,duration)
  else:
   m.root.position=m.at
   # Begin the gesture as soon as the feet settle. The same transition
   # runs backwards to lower the hands before the walk out.
   _settle(m,t,left-3.58-duration,inbound)
 elif left<4.78:
  var amount=(left-3.58)/1.2
  if inbound:walk(m,gate,m.at,amount,dt)
  else:walk(m,m.at,gate,1.-amount,dt)
 else:
  m.root.position=m.at
  _settle(m,t,left-4.78,inbound)

func tick(t,sites,dt):
 var eye=host.cam.global_position
 var nearest=[null,null,null]
 for i in sites.size():
  var site=sites[i]
  var m=leaders[i]
  if not m:continue
  if eye.distance_squared_to(site.global_position)>72.*72.:
   m.root.visible=false
   for shoe in m.shoes:shoe.visible=false
   if m.has("flowers"):
    for flower in m.flowers:flower.hide()
   continue
  nearest[i%3]=i
  duty(m,t,dt)
 for j in people.size():
  var m=people[j]
  if not m:continue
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
