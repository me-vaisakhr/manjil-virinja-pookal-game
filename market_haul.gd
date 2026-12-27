extends RefCounted
# Keep the rack coordinates and the empty return inside the yard. Once the
# grain is aboard, the team follows the district roads before unloading.
const Art=preload("res://bullock_cart.gd")
const Hull=preload("res://separation.gd")
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const HALF=Vector2(1.02,2.68)
const VISIT=Vector3(-47.6,0.,5.45)
const WEST=-59.25
const EAST=-46.5
const R=3.
const LEG=EAST-WEST
const CROSS=LEG+PI*R
const SHOP=-47.65-WEST
const STORE=CROSS+EAST+57.
const PARTS=[2,5,8]
const CHANGE=2.92
var art=Art.new()
var cart
var court
var collider
var shelves=[]
var stock=[]
var distance=4.8
var speed=0.
var to_shop=true
var stopped=false
var handled=0
var lift=0.
var deliveries=0
var route=preload("res://cart_route.gd").new()
var journey=-1.
var rest=0.
var next_stop=0
var animation_dt=0.
var animation_metres=0.


static func pose(s:float)->Transform3D:
 s=fposmod(s,2.*CROSS)
 var outward=s<CROSS
 if not outward:s-=CROSS
 var angle=maxf(0.,s-LEG)/R
 var x=minf(LEG,s)+R*sin(angle)
 var pos=Vector3(WEST+x if outward else EAST-x,0.,-.45+(R if outward else -R)*cos(angle))
 return Transform3D(Basis(U,angle+(-PI*.5 if outward else PI*.5)),pos)

static func shelf(i:int)->Vector3:
 return Vector3(1.83,.58,1.205+.452*i)

static func seat(i:int)->Vector3:
 return Vector3(.38,.892,1.205+.452*i)

func build(g):
 route.build(g)
 court=Node3D.new()
 court.name="Grain delivery"
 g.add_child(court)
 cart=art.build(g,court)
 for i in 9:art.sacks[i].visible=i in PARTS
 collider=AnimatableBody3D.new()
 collider.sync_to_physics=false
 collider.collision_mask=0
 court.add_child(collider)
 _box(collider,Vector3(0.,.79,-1.14),Vector3(1.73,1.5,2.69))
 _box(collider,Vector3(0.,.78,1.43),Vector3(1.84,1.44,2.36))
 var b=Craft.new()
 # Passenger bench on the left, clear of the porter's grain sacks.
 b.box(Vector3(-.255,1.269,2.01),Vector3(.575,.066,.381),Color("ad673c"))
 for x in [-.47,-.04]:
  b.box(Vector3(x,1.064,2.01),Vector3(.074,.35,.29),Color("71402a"))
 b.flush(cart)
 for stop in [SHOP,STORE]:
  var rack=StaticBody3D.new()
  court.add_child(rack)
  shelves.append(rack)
  rack.transform=pose(stop)
  _box(rack,Vector3(1.83,.3,1.657),Vector3(.58,.6,1.48))
  for j in 4:
   b.box(Vector3(1.62+.14*j,.55,1.657),Vector3(.135,.06,1.49),Color("a7663c").darkened(.04*j))
  for z in [1.05,2.26]:
   for x in [1.63,2.03]:
    b.box(Vector3(x,.26,z),Vector3(.08,.52,.08),Color("653e2c"))
   b.box(Vector3(1.83,.475,z),Vector3(.567,.084,.083),Color("744634"))
  b.flush(rack)
  for j in 3:
   var sack=MeshInstance3D.new()
   rack.add_child(sack)
   sack.mesh=art.sacks[PARTS[j]].mesh
   sack.position=shelf(j)
   sack.visible=stop==STORE
   stock.append(sack)
 # Two worn tracks with a little unevenness in the width and colour.
 for offset in [-.81,.81]:
  var last
  for i in 173:
   var t=pose(2.*CROSS*i/172.)
   var edge=.048+.016*sin(i*1.9)
   var pair=[t*Vector3(offset-edge,.019,1.52),t*Vector3(offset+edge,.019,1.52)]
   if last:b.face(last[0],last[1],pair[1],pair[0],Color("935737").darkened(.04+.034*sin(i)))
   last=pair
 var marks=b.flush(court)
 marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # A saved walk can resume in the usual spawn footprint.
 if Hull.overlaps(Hull.flat(pose(distance).origin),Vector2.DOWN,HALF,Hull.flat(g.actor.position),Vector2.RIGHT,Vector2(.4,.4)):
  distance=0. if g.actor.position.x>WEST+3.2 else SHOP-.45
 _place()
 set_active(false)

func _box(body,point,size):
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=size
 body.add_child(shape)
 shape.position=point

func set_active(on):
 court.visible=on
 cart.visible=on
 collider.collision_layer=4 if on else 0
 for rack in shelves:rack.collision_layer=4 if on else 0

func _place():
 cart.transform=pose(distance)
 collider.transform=cart.transform

func station()->Vector3:
 return pose(SHOP if to_shop else STORE)*Vector3(1.17,0.,seat(mini(handled,2)).z)

func _blocked(g,advance):
 var t=route.pose(g,journey+advance) if journey>=0. else pose(distance+advance)
 var p=Hull.flat(t.origin)
 var u=Hull.flat(t.basis.x).normalized()
 var old=Hull.flat(cart.position)
 var last=Hull.flat(cart.basis.x).normalized()
 if g.mode!="cart" and Hull.blocks(p,u,HALF,Hull.flat(g.actor.position),Vector2.RIGHT,Vector2(.315,.315),old,last,.12):return true
 for other in g.traffic_brain.neighbours_point(p,10.):
  if other.body==cart or other.body==g.actor:continue
  # Our porter works at the side rail. The market shift coordinates his
  # clearance on departure, while other vehicles must still yield to him.
  if other.body==g.market_beat.people.porter.root:continue
  if Hull.blocks(p,u,HALF,other.p,other.x,other.h,old,last,.09):return true
 return false

func _animate(g,dt):
 animation_dt+=dt
 animation_metres+=dt*speed
 if animation_dt<.16 and cart.position.distance_squared_to(g.actor.position)>38.*38.:return
 art.on_road=journey>=0.
 art.animate(animation_dt,animation_metres/animation_dt,true)
 animation_dt=0.
 animation_metres=0.

func roll(g,dt):
 if dt<=0.:return
 if stopped or rest>0. or (cart.has_meta("brake_until") and g.game_time<cart.get_meta("brake_until")):
  rest=maxf(0.,rest-dt)
  speed=0.
  _animate(g,dt)
  return
 var outside=journey>=0.
 var until=(SHOP if to_shop else STORE)
 var corner=fposmod(distance,CROSS)>LEG
 if outside:
  until=route.stops[next_stop][0] if next_stop<route.stops.size() else route.length
  corner=route.turning(journey)
 var left=maxf(0.,until-(journey if outside else distance))
 var cruising=1.01 if corner else (1.62 if outside else 1.42)
 var target=minf(cruising,sqrt(2.9*left))
 # Ask for the same crossing priority as motor traffic. Keep checking
 # the swept footprint independently, even once the queue releases us.
 var brain=g.traffic_brain
 var me=brain.by_body.get(cart)
 if outside and me and me.p.distance_squared_to(Vector2(0.,-11.))<625.:
  var request={"body":cart,"near":brain.neighbours(me,34.)}
  var gap=brain.yield_distance(g,request,me,-Hull.flat(cart.basis.z).normalized(),36.)
  if gap<2.:target=minf(target,sqrt(3.1*maxf(0.,gap)))
 var step=move_toward(speed,target,dt*1.65)
 var braking=_blocked(g,minf(left,.14+step*.41))
 if braking:step=maxf(0.,speed-3.2*dt)
 var travel=minf(left,step*dt)
 if braking and travel>0. and _blocked(g,travel):travel=0.
 speed=travel/dt
 if outside:
  journey+=travel
  cart.transform=route.pose(g,journey)
  collider.transform=cart.transform
 else:
  distance+=travel
  _place()
 if me:
  me.set_pose(cart.global_transform)
  me.speed=speed
 _animate(g,dt)
 if left-travel>.00001:return
 speed=0.
 if not outside:
  stopped=true
 elif next_stop<route.stops.size():
  rest=2.6
  next_stop+=1
 else:
  journey=-1.
  distance=0.
  _place()

# Lift one sack clear of the side rail, turn on the spot, lower and release.
# The porter and the load use one continuous clock and a common grip target.
func transfer(g,people,dt):
 lift=minf(CHANGE,lift+dt)
 var phase=lift/CHANGE
 var t=phase if to_shop else 1.-phase
 var turn=smoothstep(.34,.68,t)
 var pick=smoothstep(.12,.3,t)
 var put=smoothstep(.69,.9,t)
 var m=people.porter
 m.root.rotation.y=rotate_toward(m.root.rotation.y,cart.rotation.y+lerpf(PI*.5,-PI*.5,turn),dt*5.6)
 people.play(g,m,dt,0.,"",lift)
 m.holding_cup=true
 var grip=smoothstep(0.,.12,t)-smoothstep(.9,1.,t)
 var reach=grip*(1.-smoothstep(.25,.34,t)+smoothstep(.68,.79,t))
 var soles=[m.feet[0].global_transform,m.feet[1].global_transform]
 var hip=m.body.transform*m.hips.position
 # Bend about the pelvis. Step through the half-turn instead of rotating
 # both soles on the ground or pitching them forward along with the body.
 m.body.rotation.x=-reach*(.43+.16*put)
 m.body.position=hip+Vector3(0.,-.02-.12*put,-.094+.112*put)*reach-m.body.basis*m.hips.position
 for j in 2:
  var step=sin(PI*clampf(turn*2.-j,0.,1.))
  var foot=soles[j]
  g.plant(m,j,foot.origin+U*.089*step,-foot.basis.z)
 m.head.rotation.x=-.17*grip
 var object=art.sacks[PARTS[handled]]
 var carry=m.root.to_global(Vector3(0.,1.378,-.44))
 var a=cart.to_global(seat(handled))
 var b=cart.to_global(shelf(handled))
 var pos=a.lerp(carry,smoothstep(.25,.34,t)).lerp(b,smoothstep(.68,.77,t))
 pos.y=lerpf(lerpf(a.y,carry.y,pick),b.y,put)
 object.visible=true
 stock[handled+3*int(not to_shop)].hide()
 object.global_position=pos
 for i in 2:
  var at=pos+m.root.global_basis*Vector3((2*i-1)*.19,.187+.11*(1.-pick),.08)
  g.grasp(m,i,at,grip)
 if lift<CHANGE:return
 object.position=seat(handled)
 object.visible=not to_shop
 stock[handled+3*int(not to_shop)].visible=to_shop
 lift=0.
 handled+=1
 if handled==3 and to_shop:deliveries+=1

func depart():
 if not to_shop:
  journey=0.
  next_stop=0
  rest=0.
 to_shop=not to_shop
 stopped=false
 handled=0
 # Buyers take away the last batch and the stand restocks between runs.
 for i in 3:
  if not to_shop:stock[i+3].show()
  else:stock[i].hide()
