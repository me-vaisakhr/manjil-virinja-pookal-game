extends RefCounted
# Exposure is measured in play seconds. The recovery deadline uses village
# time, so sleeping and travel advance it even if the player saves mid-cold.
const DOOR=Vector3(-74.,0.,-17.2)
const SOAK=52.
const Pose=preload("res://social_pose.gd")
const Rain=preload("res://rain_reaction.gd")
var wet=0.
var until=0.
var immune=0.
var delay=0.
var sneeze=0.
var nurse

const Finish=preload("res://building_finish.gd")
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const JADE=Color("246353")
const SEA=Color("528e76")
const CREAM=Color("fff0cd")
const TEAK=Color("723e25")
const WALNUT=Color("462922")
const BRASS=Color("eac17b")
var lamp:OmniLight3D

func _inscription(g,n,p,title,width,tint,ml=false):
 var label=g.text3(n,p,title,.003,0.,tint)
 if ml:
  label.font=preload("res://fonts/board.tres")
  label.language="ml"
 label.outline_size=1
 label.pixel_size=width/maxf(1.,label.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x if ml else title.length()*28.)
 label.visibility_range_end=65.

func _jar(b,p,h,r,tint,stripe):
 var glass=b.vertices.size()
 b.rod(p,p+U*h*.74,r,tint,r,10)
 b.rod(p+U*h*.74,p+U*h*.85,r,tint,r*.54,10)
 b.rod(p+U*h*.85,p+U*h*.94,r*.53,tint,r*.53,10)
 Finish.mark(b,glass,Finish.IRON,0.,false)
 b.rod(p+U*h*.94,p+U*h*1.05,r*.64,BRASS if h>.2 else CREAM,r*.64,10)
 b.rod(p+U*h*.17,p+U*h*.63,r+.0016,CREAM,r+.0016,10)
 b.rod(p+U*h*.46,p+U*h*.55,r+.0025,stripe,r+.0025,10)

func _cabinet(b,stock,x):
 # Recessed apothecary shelves, shallow enough to reach from the counter.
 Finish.board(b,Vector3(x,1.69,1.48),Vector3(1.84,1.56,.09),WALNUT)
 for j in [-1.,1.]:
  Finish.board(b,Vector3(x+.9*j,1.69,1.64),Vector3(.068,1.56,.34),TEAK)
 for i in 5:
  var y=.966+i*.36
  Finish.board(b,Vector3(x,y,1.66),Vector3(1.84,.05,.35),TEAK)
  b.box(Vector3(x,y+.012,1.839),Vector3(1.82,.009,.01),BRASS)
  if i==4:break
  for j in 10:
   var k=j+3*i+int(x>0.)*7
   var p=Vector3(x+(j-4.5)*.169,y+.025,1.671+.016*cos(k))
   var band=[JADE,Color("994334"),Color("254978"),Color("cf872f")][(i+int(j/4.))%4]
   if (j>=6)==(i%2==0):
    var h=.154+.033*(int(j/2.)%3)
    _jar(stock,p,h,.049+.006*(i%2),[Color("8b411d"),Color("336657"),Color("493222")][(int(k/3.)+i)%3],band)
   else:
    var h=.231-.023*(int(k/2.)%4)
    stock.box(p+U*h*.5,Vector3(.134,h,.141),CREAM.lerp(BRASS,.1*(k%3)))
    stock.box(p+Vector3(0.,h*.74,.072),Vector3(.134,.049,.006),band)
    stock.box(p+Vector3(0.,h*.31,.072),Vector3(.083,.011,.007),WALNUT)
    stock.box(p+Vector3(0.,h*.17,.072),Vector3(.058,.007,.006),band)
 for j in [-1.,0.,1.]:
  var pos=Vector3(x+j*.596,.806,1.765)
  Finish.board(b,pos,Vector3(.573,.234,.124),TEAK)
  b.box(pos+Vector3(0.,0.,.075),Vector3(.142,.065,.033),BRASS)
  b.box(pos+Vector3(0.,.005,.094),Vector3(.098,.014,.01),WALNUT)

func setup(g):
 var n=Node3D.new()
 n.name="Kadavu Hospital"
 g.add_child(n)
 var floor_y=g.height_at(-74.,-21.)
 n.position=Vector3(-74.,floor_y,-21.)
 var b=Craft.new()
 var stock=Craft.new()
 var start=b.vertices.size()
 b.box(Vector3(0.,.005,0.),Vector3(6.94,.28,5.96),Color("9c583e"))
 Finish.mark(b,start,Finish.PLINTH)
 Finish.wash(b,Vector3(0.,1.59,-.67),Vector3(6.54,2.94,4.18),CREAM)
 Finish.wash(b,Vector3(0.,.47,-.67),Vector3(6.58,.82,4.22),SEA)
 Finish.board(b,Vector3(0.,2.94,0.),Vector3(7.06,.17,6.07),WALNUT)
 for i in range(-7,8):Finish.board(b,Vector3(i*.475,2.86,2.36),Vector3(.083,.17,2.01),TEAK)
 preload("res://tiled_roof.gd").hip(b,Vector3(0.,3.04,0.),3.91,3.46,1.23,1.39,Color("ae4e2d"))
 Finish.board(b,Vector3(0.,2.82,2.74),Vector3(6.92,.19,.24),TEAK)
 # Raised enamel sign with moulded lettering on both language lines.
 Finish.board(b,Vector3(0.,2.924,3.54),Vector3(5.58,.802,.131),WALNUT)
 b.box(Vector3(0.,2.924,3.614),Vector3(5.51,.738,.033),JADE)
 for s in [-1.,1.]:
  b.box(Vector3(0.,2.924+s*.335,3.634),Vector3(5.428,.017,.009),BRASS)
  b.box(Vector3(s*2.701,2.924,3.634),Vector3(.017,.68,.009),BRASS)
  Finish.board(b,Vector3(s*2.27,2.855,3.159),Vector3(.148,.17,.71),TEAK)
  var cross0=Vector3(s*2.28,2.924,3.644)
  b.box(cross0,Vector3(.398,.121,.021),CREAM)
  b.box(cross0,Vector3(.121,.398,.024),CREAM)
  var col=s*3.03
  Finish.wash(b,Vector3(col,1.47,2.74),Vector3(.224,2.81,.23),CREAM)
  for trim in [[.235,.42,.31],[.621,.337,.52],[.909,.392,.075],[2.607,.322,.106],[2.709,.411,.11]]:
   Finish.board(b,Vector3(col,trim[0],2.74),Vector3(trim[1],trim[2],trim[1]),JADE)
  Finish.board(b,Vector3(col-s*.357,2.447,2.74),Vector3(.11,1.051,.156),TEAK,Basis(Vector3.BACK,s*.84))
  _cabinet(b,stock,s*1.815)
  var light0=Vector3(s*1.59,2.465,2.30)
  b.rod(light0,light0+U*.422,.012,WALNUT)
  b.rod(light0,light0+U*.113,.175,JADE,.042,16)
  b.egg(light0-U*.042,Vector3(.065,.084,.065),Color("fff8ce"))
 _inscription(g,n,Vector3(0.,3.052,3.651),"കടവ് ആശുപത്രി",3.06,CREAM,true)
 _inscription(g,n,Vector3(0.,2.756,3.651),"KADAVU  HOSPITAL",2.31,CREAM)
 # A ventilated door behind the nurse. Keep the existing service point.
 Finish.board(b,Vector3(0.,1.304,1.446),Vector3(1.63,2.39,.115),TEAK)
 for s in [-1.,1.]:
  Finish.board(b,Vector3(s*.384,1.278,1.52),Vector3(.70,2.19,.06),JADE)
  for j in 10:Finish.board(b,Vector3(s*.384,1.578+.077*j,1.569),Vector3(.62,.07,.039),SEA,Basis(Vector3.RIGHT,.33))
  Finish.board(b,Vector3(s*2.403,.502,2.68),Vector3(1.07,.727,.253),SEA)
  Finish.board(b,Vector3(s*2.403,.905,2.68),Vector3(1.115,.085,.30),TEAK)
 Finish.board(b,Vector3(0.,.573,2.686),Vector3(3.86,.857,.441),JADE)
 Finish.board(b,Vector3(0.,1.039,2.682),Vector3(3.996,.101,.59),TEAK)
 for i in range(-9,10):Finish.board(b,Vector3(.2*i,.57,2.919),Vector3(.187,.743,.032),SEA)
 Finish.board(b,Vector3(0.,.593,2.964),Vector3(2.02,.427,.059),WALNUT)
 b.box(Vector3(0.,.593,3.),Vector3(1.957,.386,.025),JADE)
 _inscription(g,n,Vector3(0.,.593,3.022),"DISPENSARY",1.468,CREAM)
 for i in 4:_jar(stock,Vector3(.805+i*.176,1.091,2.72),.184+.035*(i%3),.059,Color("70351a"),JADE)
 for j in 3:
  stock.box(Vector3(-1.42,1.13+.079*j,2.68),Vector3(.363,.075,.268),CREAM)
  stock.box(Vector3(-1.42,1.13+.079*j,2.68),Vector3(.048,.077,.272),JADE)
 stock.box(Vector3(-.604,1.113,2.646),Vector3(.43,.047,.368),Color("8f3e25"))
 stock.box(Vector3(-.604,1.144,2.646),Vector3(.409,.023,.347),CREAM)
 for j in 8:stock.box(Vector3(-.615,1.157,2.514+.037*j),Vector3(.32,.002,.004),Color("7c8179"))
 stock.rod(Vector3(-.694,1.169,2.508),Vector3(-.527,1.169,2.777),.009,JADE)
 var shell=b.flush(n)
 shell.material_override=g.architecture
 shell.visibility_range_end=175.
 var display=stock.flush(n)
 display.material_override=g.architecture
 display.visibility_range_end=38.
 lamp=OmniLight3D.new()
 lamp.position=Vector3(0.,2.37,2.936)
 lamp.light_color=Color("ffe2b3")
 lamp.omni_range=4.4
 lamp.light_energy=1.54
 n.add_child(lamp)
 g.solid(-74.,-21.,6.94,5.88,3.2,floor_y)
 var seed_state=g.rng.state
 var p=preload("res://identity.gd").preset(2)
 p.shirt=Color("f1ead5")
 p.cloth=Color("fff6e8")
 p.trim=JADE
 nurse=g.person(n.position+Vector3(0.,.146,2.17),p.shirt,p.cloth,0,true,PI,p)
 g.rng.state=seed_state

func snapshot():
 return {"wet":wet,"until":until,"immune":immune,"delay":delay}

func restore(d):
 if not d is Dictionary:return
 for k in ["wet","until","immune","delay"]:
  if typeof(d.get(k)) in [TYPE_FLOAT,TYPE_INT]:set(k,clampf(d[k],0.,SOAK if k=="wet" else 100000000.))

func exposed(g):
 if not g.raining or g.mode not in ["foot","bike","boat","moto","ferry","cart","fish","sit"]:return false
 if g.in_house or g.swimming.wet or g.umbrellas.covered(g.hero) or not g.board.is_empty():return false
 return not Rain.sheltered(g.rain_cover,g.hero.head.global_position+Vector3.UP*.16)

func tick(g,dt):
 var now=g.day*1440.+g.mins
 if nurse:nurse.root.visible=g.pos.distance_squared_to(DOOR)<50.*50.
 if lamp:lamp.visible=g.pos.distance_squared_to(DOOR)<34.*34.
 if until>0. and until<=now:
  until=0.
  sneeze=0.
  wet=0.
  g.message("Your cold has cleared.")
 if until<=0.:
  if immune>now:return
  if exposed(g):wet=minf(SOAK,wet+dt*g.weather_amount)
  else:wet=maxf(0.,wet-dt*.8)
  if wet>=SOAK:
   wet=0.
   until=now+2880.
   delay=3.
   g.message("Drenched! You have a cold. Visit Kadavu Hospital for medicine.",5.)
  return
 sneeze=maxf(0.,sneeze-dt)
 delay-=dt
 if delay<=0. and g.mode=="foot" and not g.school.playing and not g.swimming.wet and g.dialogue=="" and g.board.is_empty() and g.left<=0. and not g.incidents.people.active(g.actor):
  delay=37.+fposmod(now,23.)
  sneeze=1.23
  g.message("Achoo!",1.35)

func pose(g,m):
 if sneeze<=0. or not Pose.available(m):return
 var t=1.23-sneeze
 var flinch=Pose._beat(t,.31,.47,.54,1.1)
 var breath=Pose._beat(t,.01,.24,.25,.44)
 var hand=Pose._beat(t,.04,.33,.78,1.2)
 Pose._lean(m,m.nuance,Vector3(.05*breath-.205*flinch,0.,.045*flinch))
 Pose._tip(m.nuance,m.head,Vector3(.12*breath-.26*flinch,-.13*hand,0.))
 Pose._hand(g,m,m.nuance,1,Vector3(.086,1.412,-.185),Vector3(-.73,.58,.02),Vector3.BACK,hand,.23)

func prompt(g):
 if g.mode!="foot" or not g.board.is_empty() or g.pos.distance_squared_to(DOOR)>2.25*2.25 or g.pos.z< -18.2:return false
 g.active="Hospital"
 g.prompt="Get cold medicine" if until>0. else "Hospital dispensary"
 return true

func use(g):
 if not prompt(g):return
 if until<=0.:g.message("No medicine needed today. The dispensary is open all day.");return
 g.menu("Kadavu Hospital   ·   Dispensary\nA cold after the rain. Medicine is free.",[["Take medicine",treat.bind(g)],["Leave",g.stay]])

func treat(g):
 if until<=0. or not prompt(g):return
 until=0.
 delay=0.
 sneeze=0.
 wet=0.
 immune=g.day*1440.+g.mins+720.
 g.message("Feeling better. The sneezing has stopped.")
