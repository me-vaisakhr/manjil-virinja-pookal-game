extends SceneTree
const Cart=preload("res://bullock_cart.gd")
class Village extends "res://cast.gd":
 func surface_height(_x,_z):return .0

var failures=0
func check(ok,reason):
 if ok:return
 failures+=1
 if failures<8:printerr("FAIL ",reason)

func _initialize():run.call_deferred()

func run():
 var g=Village.new()
 root.add_child(g)
 var state=g.rng.state
 var team=Cart.new()
 var cart=team.build(g,g)
 check(state==g.rng.state and g.cast.is_empty(),"does not modify the free roaming NPCs or world RNG")
 check(team.driver.wrap.visible and team.driver.profile.folded,"seated and tucked")
 check(team.oxen.size()==2 and team.wheels.size()==2,"paired yoke")
 check(team.cargo.visible,"sacks loaded")
 check(team.sacks.size()==9,"nine individual sacks")
 for sack in team.sacks:
  check(sack.get_parent()==team.cargo and absf(sack.get_aabb().position.y)<.001,"liftable by the bottom")
 var stride=0.
 var last={}
 var drift=0.
 var height=0.
 var angle=0.
 var low=10.
 var distance=0.
 var gap=0.
 for i in 240:
  var speed=1.27 if i<180 else .0
  var dt=1./60.
  stride+=speed*dt
  cart.position=-Vector3.BACK*stride
  team.animate(dt,speed,i<180)
  angle=maxf(angle,absf(angle_difference(team.wheels[0].rotation.x,-stride/Cart.RADIUS)))
  for ox in team.oxen:
   var grounded=0
   for leg in ox.legs:
    var p=leg.foot.to_global(Vector3.DOWN*.1)
    var key=leg.foot.get_instance_id()
    low=minf(low,p.y)
    height=maxf(height,p.y)
    if p.y<.0001:
     grounded+=1
     if last.has(key):drift=maxf(drift,last[key].distance_to(p))
     last[key]=p
    else:last.erase(key)
   check(grounded>=2,"fewer than two planted feet on one ox")
  for side in 2:
   var segments=team.reins[side]
   for j in 3:
    gap=maxf(gap,segments[j].to_global(Vector3.BACK).distance_to(segments[j+1].global_position))
   distance=maxf(distance,segments[0].global_position.distance_to(team.driver.hands[side].to_global(Vector3.DOWN*.052)))
 check(angle<.0001,"wheel slip")
 check(low>-.001 and height>.09 and height<.14,"hoof lift")
 check(drift<.001,"sliding hooves")
 check(gap<.0001 and distance<.0001,"rein disconnected")
 check(not team.cargo.visible,"sacks unloaded")
 # A 90 degree bend at walking speed. Check the two paths on a slope.
 cart.rotation.x=.06
 var turn=0.
 var inner=0.
 var outer=0.
 for j in 181:
  var a=team.wheels[0].rotation.x
  var b=team.wheels[1].rotation.x
  if j>0:turn+=PI/360.
  cart.rotation.y=turn
  cart.position=Vector3(5.*cos(turn),0.,-5.*sin(turn))
  team.animate(1./30.,PI*5./12.,true)
  inner-=angle_difference(a,team.wheels[0].rotation.x)*Cart.RADIUS
  outer-=angle_difference(b,team.wheels[1].rotation.x)*Cart.RADIUS
 check(absf(outer-inner-.814*PI)<.001,"outer wheel takes the longer path")
 print("Bullock cart errors ",failures," drift ",drift," lift ",height," rein gap ",gap," wheel error ",angle)
 quit(int(failures>0))
