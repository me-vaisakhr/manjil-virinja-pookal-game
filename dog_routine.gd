extends RefCounted

# The dog keeps his old wandering circuit and companion controls in free
# time. Only take over the destination for a specific need or encounter.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const LAST_MEAL="yard_dog_last_meal"
const FOOD=Vector3(1.49,0.,.59)
const YARD=Vector3(-8.12,0.,-3.63)
var den=YARD
var kennel
var rice
var hunger=0.
var fatigue=0.
var last_minute=-1.
var rest=false
var at_home=false
var sheltering=false
var eating=0.
var visit=0.
var next_visit=0.
var reason="free"

func setup(g):
 if not "raining" in g or is_instance_valid(kennel):return
 den.y=g.surface_height(den.x,den.z)
 _shelter(g)

func _minute(g):return g.day*1440.+g.mins

# An actual player handoff and a completed bowl visit share the stamp.
# The existing 'fed' flag is companionship, not a permanent full stomach.
func fed(g):
 g.flags[LAST_MEAL]=_minute(g)
 hunger=0.
 eating=0.
 if is_instance_valid(rice):rice.hide()

func tick(g,dog,dt,where,playing,friend,holding,nearby):
 if not is_instance_valid(kennel):return null
 var now=_minute(g)
 var minutes=0. if last_minute<0. else clampf(now-last_minute,0.,720.)
 last_minute=now
 var since=now-float(g.flags.get(LAST_MEAL,(g.day-1.)*1440.+1120.))
 hunger=clampf(since/510.,0.,1.)
 var moving=dog.state in ["run","follow"]
 if dog.state in ["lie","sleep"]:
  fatigue=maxf(0.,fatigue-dt*.033-minutes*.009)
 else:
  fatigue=minf(1.,fatigue+minutes*.00125+dt*(.0037 if moving else .00077))
 if fatigue>.92:rest=true
 elif fatigue<.22:rest=false
 var night=g.mins>=1230. or g.mins<330.
 var meal=(g.mins>=365. and g.mins<510.) or (g.mins>=1020. and g.mins<1180.)
 var offered=meal and hunger>=.72
 rice.visible=offered
 var here=dog.rig.root.position
 reason="free"
 if holding or g.nervous>0.:
  eating=0.
  return null
 # Once under cover stay put through short breaks in the rain.
 if g.raining:sheltering=true
 elif sheltering and (not "weather_amount" in g or g.weather_amount<.16):sheltering=false
 if night or sheltering or (rest and not nearby):
  reason="night" if night else ("rain" if sheltering else "rest")
  eating=0.
  return _home(here,night or rest)
 # Get through the open end of the hut before returning to a walk or run.
 if at_home:
  if here.x<den.x+1.27 and absf(here.z-den.z)<.97:
   reason="wake"
   return _go(here,den+X*1.68,1.08)
  at_home=false
 if nearby or (friend and playing and where.distance_squared_to(here)<784.):
  eating=0.
  return null
 # Ask for the player's fish. Only the explicit feed action consumes it.
 if hunger>.76 and playing and g.get("fish") and here.distance_squared_to(where)<30.25 and absf(here.y-where.y)<.45 and _safe(g,where):
  reason="ask"
  eating=0.
  return _go(here,where+where.direction_to(here)*1.06,1.78)
 if offered:
  reason="bowl"
  var dish=den+FOOD
  var target=dish+X*.46
  if _gap(here,target)>.157:
   eating=0.
   return _approach(here,target)
  eating+=dt
  rice.scale=Vector3.ONE*maxf(.02,1.-smoothstep(1.,3.8,eating))
  if eating>=3.8:
   fed(g)
   return _look("sit",dish)
  return _look("sniff",dish)
 eating=0.
 rice.scale=Vector3.ONE
 if (g.mins<610. or g.mins>=940.) and dog.clock>=next_visit:
  var pup=_puppy(g,here)
  if pup:
   reason="puppy"
   var p=pup.root.position
   if _gap(p,here)>1.26:
    return _go(here,p+p.direction_to(here)*1.02,1.64)
   visit+=dt
   if visit>4.:
    next_visit=dog.clock+95.
    visit=0.
   return _look("greet" if visit<1.9 else "sit",p)
 visit=0.
 return null

func _puppy(g,here):
 if not g.get("fauna"):return null
 for r in g.fauna.herd:
  if not r.get("pup",false) or r.nap>.28 or r.alarm>.1 or not r.root.visible:continue
  var p=r.root.position
  if here.distance_squared_to(p)<23. and absf(p.y-here.y)<.36 and _safe(g,p):return r
 return null

func _safe(g,p):
 return g.road_distance(p.x,p.z)>3.2 and g.river_depth(p.x,p.z)<.05

func _gap(p,q):
 return Vector2(p.x-q.x,p.z-q.z).length()

func _look(pose,at):
 return {"state":pose,"pace":0.,"dest":at,"look":true,"focus":at}

func _go(here,target,speed):
 var pace=minf(speed,.37+1.6*_gap(here,target))
 return {"state":"run" if pace>2.45 else "walk","pace":pace,"dest":target}

# The tea shop bench, palm and pole block a direct return from the main
# yard. Walk round their street side and turn down the free strip between
# the pole and the next bench. Use steer_animal for every step.
func _approach(here,target):
 var speed=3.62 if sheltering else 2.3
 if here.x> -5.57 and absf(here.z-den.z)>.19:
  return _go(here,Vector3(-3.93,den.y,den.z),speed)
 if here.x<den.x-1. or (here.x<den.x+1. and absf(here.z-den.z)>.81):
  var side=1. if here.z>=den.z else -1.
  if absf(here.z-den.z)<1.38:return _go(here,Vector3(here.x,den.y,den.z+side*1.6),speed)
  return _go(here,den+Vector3(1.79,0.,side*1.52),speed)
 if here.x>den.x+1. and absf(here.z-den.z)>.26 and absf(target.z-den.z)<.26:
  return _go(here,den+X*1.83,speed)
 return _go(here,target,speed)

func _home(here,sleeping):
 var gap=_gap(here,den)
 if gap>.28:at_home=false
 if gap<.17:at_home=true
 if at_home:return _look("sleep" if sleeping else "lie",den+X*3.)
 return _approach(here,den)

func roof(cover):
 if is_instance_valid(kennel):
  cover.add_box(kennel.global_transform,U*.57,Vector3(1.09,.60,.95))

func _block(parent,point,size):
 var piece=CollisionShape3D.new()
 piece.shape=BoxShape3D.new()
 piece.shape.size=size
 piece.position=point
 parent.add_child(piece)

func _shelter(g):
 # One static mesh for the kennel, mat and bowl. Geometry uses +X as the
 # doorway, looking down the side lane at the tea shop.
 var b=Craft.new()
 var wood=Color("793f29")
 var bamboo=Color("c09051")
 var trim=Color("26615b")
 var clay=Color("bb5d38")
 var straw=Color("c79a56")
 var shell=StaticBody3D.new()
 shell.collision_layer=2
 shell.position=den
 g.add_child(shell)
 _block(shell,Vector3(-.94,.50,0),Vector3(.08,1.,1.65))
 _block(shell,Vector3(0,1.08,0),Vector3(2.08,.10,1.82))
 for s in [-1.,1.]:
  _block(shell,Vector3(-.04,.50,.81*s),Vector3(1.89,1.,.08))
  for x in [-.94,.85]:
   var foot=Vector3(x,0,.81*s)
   b.box(foot+U*.49,Vector3(.094,1.09,.094),wood)
   b.box(foot+U*.089,Vector3(.127,.205,.127),trim)
   b.box(foot+U*.951,Vector3(.136,.099,.136),trim)
  for i in 12:
   var h=.07+i*.074
   var tint=bamboo.darkened(.08*((i+1)%3))
   b.rod(Vector3(-.91,h,.811*s),Vector3(.84,h,.811*s),.034,tint,.033,6)
   for x in [-.61,-.09,.43]:
    var knot=Vector3(x+.057*(i%2),h,.811*s)
    b.rod(knot,knot+X*.022,.036,wood,.036,6)
  b.box(Vector3(-.06,1.,.8*s),Vector3(2.07,.105,.117),wood)
  b.rod(Vector3(.86,.8,.81*s),Vector3(.86,1.,.55*s),.035,trim)
  # Terracotta half-rounds over a dark soffit, with a capped ridge.
  var a=U*1.41
  var edge=Vector3(0.,1.017,.98*s)
  b.box(a.lerp(edge,.5),Vector3(2.19,.072,1.06),wood,Basis(X,s*.381))
  for i in 16:
   var line=X*(-1.024+.137*i)+U*.052
   b.rod(a+line,edge+line,.073,clay.darkened(.046*(i%4)),.071,8)
  b.rod(a+X*1.079,edge+X*1.079,.046,trim,.043,6)
 b.rod(Vector3(-1.16,1.499,0),Vector3(1.16,1.499,0),.079,clay)
 for i in 11:
  b.box(Vector3(-.94,.061+i*.089,0),Vector3(.066,.085,1.62),wood.lightened(.033*(i%3)))
 b.box(U*.002,Vector3(1.73,.014,1.41),straw)
 for i in 29:
  var tint=trim if i in [1,3,25,27] else straw.darkened(.07*(i%2))
  b.box(Vector3(0,.01,(i-14)*.047),Vector3(1.72,.005,.041),tint)
 for s in [-1.,1.]:
  b.box(Vector3(.822*s,.014,0.),Vector3(.044,.005,1.4),trim)
 var bowl=Color("828f92")
 b.rod(FOOD,FOOD+U*.076,.114,bowl,.163,20)
 b.rod(FOOD+U*.076,FOOD+U*.079,.149,bowl.darkened(.58),.148,20)
 b.ring(FOOD+U*.078,X,Z,.16,.013,Color("d1d8d5"),20)
 kennel=b.flush(g,den)
 kennel.name="TeaYardKennel"
 kennel.visibility_range_end=65.
 b.egg(U*.006,Vector3(.141,.048,.141),Color("e5d3a3"),13,5)
 for i in 9:
  var p=Vector3(.09*sin(i*2.4),.038,.09*cos(i*2.4))
  b.egg(p,Vector3(.029,.018,.025),Color("b89061") if i%3==0 else Color("efe3c2"),5,3)
 rice=b.flush(g,den+FOOD+U*.08)
 rice.visibility_range_end=25.
 rice.hide()
