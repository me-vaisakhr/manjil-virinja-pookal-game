extends SceneTree
# Drive the regular traffic and the market in the same clock, taking a
# loaded cart from the west stand around the village back to the porter.
const Hull=preload("res://separation.gd")
func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.test=true
 g.mins=615.
 g.road_life.rng.seed=291
 g.actor.position=Vector3(-9.,.49,-61.)
 var b=g.traffic_brain
 b.reuse_in_test=true
 var dt=1./15.
 b.roster(g,g.actor.position,dt)
 var market=g.market_beat
 market.tick(g,dt)
 var h=market.haul
 h.to_shop=false
 h.distance=h.STORE
 h._place()
 h.depart()
 var last=0.
 var hold=0.
 var peak=0.
 var stops={}
 for tick in 700*15:
  g.move_bus(dt,true)
  g.traffic_tick(dt,g.actor.position,false,false)
  g.game_time+=dt
  market.tick(g,dt)
  if tick==15 and not h.art.on_road:printerr("FAIL missing road contacts");quit(1);return
  var d=h.journey
  if h.rest>0.:stops[h.next_stop]=true
  if tick%450==0:print("t=",tick*dt," d=",d," pos=",h.cart.position," speed=",h.speed)
  if d<0.:
   print("RETURNED to bazaar in ",snappedf(tick*dt,.1)," s, length ",h.route.length," m, pauses ",stops.size()," longest wait ",peak)
   quit(int(stops.size()!=3 or h.cart.position.distance_to(h.pose(0.).origin)>.01))
   return
  if d>last+.45:
   last=d
   hold=0.
  else:hold+=dt
  peak=maxf(peak,hold)
  var p=Hull.flat(h.cart.position)
  var x=Hull.flat(h.cart.basis.x).normalized()
  for other in b.neighbours_point(p,10.):
   if other.body==h.cart:continue
   var depth=Hull.depth(p,x,h.HALF,other.p,other.x,other.h)
   if hold>24. or depth>.008:print("Ahead ",other.role," @ ",other.p," speed=",other.speed," depth=",depth," player ",other.controlled)
   if depth>.008:printerr("FAIL overlap at ",tick*dt," ",h.cart.position);quit(1);return
  if hold>24.:printerr("FAIL cart blocked at ",h.cart.position," d=",d," t=",tick*dt);quit(1);return
 printerr("FAIL no return to market")
 quit(1)
