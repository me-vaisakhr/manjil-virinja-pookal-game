extends SceneTree
# Exercise the exported scene, including Godot input, collisions and table service.
func _initialize():go.call_deferred()
func go():
 var g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.safe=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.day=2
 g.mins=965.
 g.cash=50
 g.stamina=18.
 g.mode="foot"
 g.flags={}
 g.jobs={}
 g.help=false
 g.show_map=false
 g.frozen=false
 g.dialogue=""
 g.wardrobe=null
 g.playback.opened=false
 g.board={}
 g.hailed=null
 g.passengers.chosen=null
 for w in g.routines.regulars:w.service=""
 g.tea_service.customer=null
 g.cast[1].root.show()
 g.shops.tick(g)
 g.chaya.cancel(g)
 g.waiter.reset(g)
 var c=g.cafe
 var steps=load("res://cafe_checks.gd").new()
 steps.g=g
 steps.c=c
 c.sync_stock(g)
 await physics_frame
 var q=g.cafe_layout
 var survey=load("res://shop_layout_checks.gd")
 survey.run(g)
 for s in q.seats:
  for start in [s.side,s.approach]:
   g.leave_vehicle(start)
   g.update_prompt()
   g.update_goal()
   if g.active!="Tea table":print("Approach ",s.index," ",g.active," ",g.prompt," ",g.objective)
   g.check(g.active=="Tea table" and c.nearest_seat(g)==s,"Nearest bench from approach or end, seat %d"%s.index)
  steps.key(KEY_E)
  if not c.locked():
   g.check(false,"Bench accepted the interaction")
   break
  g.check(steps.until("ask",18.) and c.table==s and c.menu.active,"Takes order at seat %d"%s.index)
  if not c.menu.active:break
  c.menu.close("puttu" if s.index==4 else "water")
  if not steps.until("served"):
   g.check(false,"Waiter stopped at "+str(q.shell.to_local(g.cast[1].root.position)))
   break
  g.check(c.customer.model.position.distance_to(s.plate)<.024 and c.customer.seat==s.index,"Correct tray for seat %d"%s.index)
  steps.key(KEY_E)
  g.check(steps.until("more"),"Eat at seat %d"%s.index)
  steps.key(KEY_ESCAPE)
  steps.watch(1.25)
  g.check(not c.locked() and g.actor.position.distance_to(s.approach)<.1,"Leave via clear aisle %d"%s.index)
  for i in 240:
   if g.waiter.state=="idle":break
   steps.frame()
  await process_frame
 g.check(g.cash==47,"Only puttu is charged")
 # Check busy service queues the request, without reserving a diner’s seat.
 g.hunger.guest={"reserved":true}
 g.hunger.aisle_busy=true
 g.leave_vehicle(q.seats[1].approach)
 g.update_prompt()
 g.check(c.nearest_seat(g).get("desk",-1)!=1,"No collision with a visiting diner")
 g.leave_vehicle(q.seats[0].side)
 g.update_prompt()
 steps.key(KEY_E)
 steps.watch(1.9)
 g.check(c.seated and c.phase=="waiting","Sit while a diner is passing")
 g.hunger.guest={}
 g.hunger.aisle_busy=false
 g.check(steps.until("ask",15.),"Rajan takes the queued order when the aisle clears")
 c.menu.close()
 steps.key(KEY_ESCAPE)
 steps.watch(9.)
 var stall=c.stall
 var wallet=g.cash
 g.stalls.directory(g)
 g.check(g.actions[0][0].contains(stall.NAME),"Find the tea stall from the first shop directory page")
 g.choose(0)
 g.check(g.hud.atlas.pin_name==stall.NAME,"Stall has its own route pin")
 g.hud.atlas.clear_pin()
 for seat in stall.seats:
  g.leave_vehicle(seat.approach)
  g.update_prompt()
  g.check(g.active=="Bazaar tea","A free bench at West Bazaar")
  steps.key(KEY_E)
  g.check(steps.until("ask",5.) and c.menu.active and c.menu.title==stall.NAME and c.table==seat,"Both ends have counter service")
  g.check(not c.owns_kettle(),"Balan’s orders leave Rajan’s kettle free")
  if not c.menu.active:break
  steps.select("kattan" if seat.index==0 else "chaya")
  g.check(steps.until("served",3.) and c.customer.model.global_position.distance_to(seat.plate)<.005,"The shopkeeper sets down the glass")
  steps.key(KEY_E)
  g.check(steps.until("more",12.),"The seated customer finishes drinking")
  steps.key(KEY_E)
  g.check(c.menu.active and c.menu.title==stall.NAME,"Order again at the same shop")
  c.menu.close("pazhampori")
  steps.watch(.85)
  steps.key(KEY_ESCAPE)
  steps.watch(1.2)
  g.check(not c.locked() and g.actor.position.distance_to(seat.approach)<.1,"Exit the stall without charging for a cancelled snack")
 g.check(g.cash==wallet-2 and c.price(g,"chaya")==0,"Two paid glasses, Rajan’s complimentary tea still available")
 g.mins=1210.
 g.update_prompt()
 steps.frame()
 g.check(g.active=="Closed" and stall.shutter.visible and not stall.keeper.root.visible,"Bazaar stall closes at night")
 quit(1 if g.failures else 0)
