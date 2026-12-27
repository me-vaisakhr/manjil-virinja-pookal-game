extends SceneTree
func _initialize():run.call_deferred()
func fail(what):
 printerr("FAIL ",what)
 quit(1)
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.test=true
 g.mode="foot"
 g.mins=650.
 g.actor.position=Vector3(-45.,0.,5.)
 var b=g.traffic_brain
 b.roster(g,g.actor.position,.05)
 var market=g.market_beat
 market.tick(g,.05)
 var h=market.haul
 h.to_shop=false
 h.distance=h.STORE
 h._place()
 h.depart()
 h.journey=30.
 h.cart.transform=h.route.pose(g,h.journey)
 h.collider.transform=h.cart.transform
 var start=h.cart.to_global(Vector3(-1.8,0.,1.5))
 g.actor.position=start
 g.pos=start
 if g.stream_terrain:await g.survey.stream(g)
 var cash=g.cash
 await physics_frame
 if not market.prompt(g) or market._target(g)!="driver":fail("driver access");return
 market.use(g)
 if g.actions.size()!=2 or not g.actions[0][0].contains("lift"):fail("lift missing");return
 g.choose(0)
 if g.mode!="cart" or g.cash!=cash:fail("lift boarding");return
 var l=market.lift
 for j in 120:
  b.observe(g,g.actor.position,true)
  market.tick(g,.05)
  if j>30 and g.hero.root.position.distance_to(h.cart.to_global(l.SEAT))>.005:fail("passenger lost seat");return
 l.goal(g)
 if h.journey<32. or not g.objective.contains("East bank"):fail("no progress "+str(h.journey));return
 print("Riding ",g.objective," @ ",g.hero.root.position," d=",h.journey)
 market.use(g)
 for j in 150:
  b.observe(g,g.actor.position,true)
  market.tick(g,.05)
  if g.mode=="foot":break
 if g.mode!="foot" or g.actor.position.distance_to(start)<1. or g.road_distance(g.pos.x,g.pos.z)<3.1:
  fail("unsafe dismount "+str(g.actor.position)+" "+g.mode);return
 print("PASS cart lift + dismount ",g.actor.position)
 quit()
