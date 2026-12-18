extends RefCounted
const DT=.05
var g
var c
func key(code):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 g._unhandled_input(e)
func watch(seconds):
 for j in roundi(seconds/DT):frame()
func frame():
 g.game_time+=DT
 g.hero.root.position=g.actor.position
 g.hero.root.visible=true
 g.pose(g.hero,DT,0.)
 g.pose(g.cast[1],DT,0.)
 if c.locked():c.pose(g,DT)
 g.finish_clothes(g.hero)
 g.tea_service.tick(g,DT)
 g.waiter.tick(g,DT)
 c.tick(g,DT)
 g.chaya.camera(g,DT)
 c.camera(g,DT)
func until(phase,limit=43.):
 for j in int(limit/DT):
  if c.phase==phase:return true
  frame()
 print("Order timeout ",phase," player ",c.phase," waiter ",g.waiter.state," serving ",c.course.get("stage","")," time ",c.elapsed)
 return false
func seat():
 g.leave_vehicle(c.table.approach)
 g.update_prompt()
 key(KEY_E)
 return until("ask",13.) and c.menu.active and g.waiter.state=="asking"
func select(id):
 for i in c.menu.rows.size():
  if c.menu.rows[i].id==id:
   key(KEY_1+i)
   return
func run(game):
 g=game
 c=g.cafe
 g.help=false
 g.frozen=false
 g.show_map=false
 g.dialogue=""
 g.wardrobe=null
 g.playback.opened=false
 g.mode="foot"
 g.board={}
 g.hailed=null
 g.passengers.chosen=null
 g.day=40
 g.mins=395.
 g.stamina=10.
 g.cash=0
 g.jobs={}
 g.flags={}
 for w in g.routines.regulars:w.service=""
 g.tea_service.customer=null
 g.cast[1].root.show()
 g.shops.tick(g)
 g.chaya.cancel(g)
 g.waiter.reset(g)
 c.sync_stock(g)
 g.check(c.available(g,"idli") and c.available(g,"dosa") and not c.available(g,"meals") and not c.available(g,"pazhampori"),"Breakfast opening and cutoff")
 g.check(seat(),"Rajan walks to the player’s bench, then asks for the order")
 if c.phase!="ask":return
 select("dosa")
 g.check(c.menu.active and g.cash==0,"Unpaid dosa stays on the slate")
 select("chaya")
 g.check(until("served") and c.customer.model.visible and c.customer.model.position.distance_to(c.table.plate)<.018,"Complimentary chaya is served in front of the seated player")
 if c.phase!="served":return
 watch(6.)
 g.check(c.phase=="served" and c.customer.model.visible and g.stamina==10. and not c.diner.active,"The customer must take their tea even after six seconds")
 key(KEY_E)
 watch(3.)
 g.check(c.diner.active and c.diner.fraction>0. and c.diner.fraction<1. and g.stamina==10.,"Drinking lowers the level in the served glass")
 g.check(until("more") and g.cash==0 and g.stamina==28. and c.price(g,"chaya")==1,"Three sips complete the free tea exactly once")
 g.cash=8
 key(KEY_E)
 g.check(until("ask",14.) and c.menu.active,"Rajan returns to the same table for a second order")
 select("idli")
 var arrived=until("served")
 g.check(arrived and g.cash==8 and c.customer.id=="idli","Second order arrives, no advance charge")
 if not arrived:return
 key(KEY_E)
 g.check(until("more") and g.cash==6 and g.stamina==70.,"Two idlis with sambar consumed, one payment")
 key(KEY_ESCAPE)
 watch(1.2)
 g.check(not c.locked() and g.hero.root.visible and g.hero.hands[1].visible,"Stand up with free hands in a clear aisle")
 g.mins=660.
 g.check(c.available(g,"meals") and not c.available(g,"idli"),"11 AM switches to rice meals")
 g.mins=900.
 g.check(c.available(g,"pazhampori") and not c.available(g,"meals"),"3 PM brings fresh pazhampori")
 g.leave_vehicle(g.markers.Rajan)
 g.update_prompt()
 g.interact()
 g.choose(2)
 watch(.75)
 g.check(g.chaya.active and c.locked(),"Watch Rajan starts a real counter order")
 key(KEY_E)
 g.check(until("served") and g.cash==6 and not c.seated,"Skipping the pour still serves a glass")
 key(KEY_E)
 g.check(until("more") and g.cash==5,"Counter drink charged once after drinking")
 key(KEY_ESCAPE)
 watch(.35)
 var good=true
 for d in g.cafe_layout.displays:
  g.leave_vehicle(d.approach)
  g.update_prompt()
  if g.active!="Display" or c.target.id!=d.id:
   print("MISSED DISPLAY ",d.id," ",d.inside," saw ",g.active)
   good=false
   continue
  g.interact()
  key(KEY_1)
  if not until("served",4.):good=false
  key(KEY_ESCAPE)
  watch(.11)
  if c.locked() or g.cash!=5 or c.stock[d.id]!=6:good=false
 g.check(good,"All eight displays are selectable and cancellation keeps cash and stock")
 g.leave_vehicle(g.cafe_layout.displays[0].approach)
 g.update_prompt()
 g.interact()
 key(KEY_1)
 var served=until("served",4.)
 key(KEY_E)
 g.check(served and until("more") and g.cash==4 and c.stock.biscuit==5 and g.flags.cafe_stock.biscuit==5,"A biscuit leaves the display and changes the saved count")
 key(KEY_E)
 watch(.35)
 g.check(not c.locked() and g.actor.position.distance_to(g.cafe_layout.displays[0].approach)<.2,"Finish at the display without moving to the counter")
 g.leave_vehicle(g.bicycle.position)
 g.update_prompt()
 g.check(g.active=="Bicycle","Nearby hanging bananas do not block the bicycle")
 g.mins=1199.
 g.leave_vehicle(g.markers.Rajan)
 c.watch(g)
 watch(.4)
 g.mins=1200.
 watch(.1)
 g.check(not c.locked() and not g.chaya.busy and g.cash==4,"Closing stops an unfinished order without a charge")
 g.day+=1
 g.mins=300.
 c.sync_stock(g)
 g.check(c.stock.biscuit==6 and c.price(g,"chaya")==0,"Rajan refills the jars at dawn")
