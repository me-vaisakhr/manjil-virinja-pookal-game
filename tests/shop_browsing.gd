extends SceneTree
# Use a clean HOME and --stream-terrain --phone. Set KADAVU_SHOTS for PNGs.
const SAVE_PATH="user://shop-browser-test.json"
const WATCHES=["watch","watch_navy","watch_rose","bracelet","band"]
const PRICES=[10,14,18,5,1]
var g
var lens
var errors=0
var folder=OS.get_environment("KADAVU_SHOTS")

func _initialize():run.call_deferred()

func check(ok,what):
 if ok:print("PASS ",what)
 else:
  errors+=1
  printerr("FAIL ",what)

func press(code,echo=false):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=code
 e.echo=echo
 g._unhandled_input(e)

func shot(label):
 if folder=="" or DisplayServer.get_name()=="headless":return
 DirAccess.make_dir_recursive_absolute(folder)
 # Wait for the isolated item's viewport, then redraw its texture on the HUD.
 for i in 2:
  g.hud.queue_redraw()
  await process_frame
  await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(folder+"/"+label+".png")==OK,"Saved "+label)

func visit(id):
 g.leave_vehicle(g.bazaar.sites[id].point)
 g.hero.root.position=g.pos
 g.hero.root.rotation.y=g.yaw
 g.update_camera(1.)
 g.bazaar.tick(g)
 g.update_prompt()
 g.update_goal()
 g.left=0.

func preview(k):
 if not lens.active or lens.key!=k or not is_instance_valid(lens.rig):return false
 var boxes=[]
 lens._bounds(lens.rig,Transform3D.IDENTITY,boxes)
 return not boxes.is_empty() and lens.port.own_world_3d and is_finite(lens.cam.size) and lens.cam.size>0.

func reject(reason):
 var funds=g.cash
 var before=g.stock.duplicate(true)
 var look=g.hero.profile.duplicate(true)
 lens.note=""
 press(KEY_ENTER)
 check(lens.active and lens.elapsed<0. and not lens.handover.active and lens.note!="" and g.cash==funds and g.stock==before and g.hero.profile==look,"Rejected "+reason+" without checkout")

func advance(seconds):
 var frames=maxi(1,ceili(seconds*30.))
 for i in frames:lens.tick(g,seconds/frames)

func wallet():
 return [g.cash,g.fish,g.fruit,g.stock.duplicate(true),g.hero.profile.duplicate(true)]

func snapshot(shop):
 var site=g.bazaar.sites[shop]
 return {"shop":shop,"key":lens.key,"actor":g.actor.global_transform,
  "hero":g.hero.root.global_transform,"visible":g.hero.root.visible,
  "keeper":site.keeper.root.global_transform,"staff":site.keeper.root.visible,
  "prop":site.prop.visible,"camera":g.cam.global_transform,"fov":g.cam.fov,"near":g.cam.near,
  "cast_size":g.cast.size(),"funds":g.cash}

func start_trade(price):
 var site=g.bazaar.sites[lens.shop]
 var before=snapshot(lens.shop)
 press(KEY_ENTER)
 check(lens.handover.active and lens.elapsed>=0. and lens.paid==price and g.cash==before.funds-price,
  "One immediate payment for "+lens.shop+" / "+lens.key)
 before.committed=wallet()
 before.duration=lens.handover.duration()
 check(before.duration>0. and is_finite(before.duration),"Timed physical exchange at "+before.shop)
 # Reach the onstage action, including exchanges where the old outfit
 # remains visible until the new one has actually been put on.
 advance(before.duration*.5)
 var wearer=lens.handover.wearer
 check(lens.handover.active and wearer and is_instance_valid(wearer.root) and wearer.root.is_visible_in_tree()
  and site.keeper.root.is_visible_in_tree() and g.cam.global_transform.is_finite()
  and g.actor.global_transform.is_equal_approx(before.actor),"Visible customer and seller at "+before.shop)
 press(KEY_ENTER,true)
 check(lens.handover.active and wallet()==before.committed,"Held confirmation never charges or skips at "+before.shop)
 return before

func restored(before):
 var site=g.bazaar.sites[before.shop]
 check(not lens.handover.active and g.cam.global_transform.is_equal_approx(before.camera)
  and is_equal_approx(g.cam.fov,before.fov) and is_equal_approx(g.cam.near,before.near)
  and g.actor.global_transform.is_equal_approx(before.actor),
  "Return the camera and player to "+before.shop)
 check(g.hero.root.visible==before.visible and g.hero.root.global_transform.is_equal_approx(before.hero)
  and site.keeper.root.visible==before.staff and site.keeper.root.global_transform.is_equal_approx(before.keeper)
  and site.prop.visible==before.prop and g.cast.size()==before.cast_size,
  "Restore player, seller and counter props at "+before.shop)
 check(wallet()==before.committed,"Keep the committed transaction at "+before.shop)

func skip_trade(before):
 press(KEY_ESCAPE)
 check(lens.active and lens.elapsed<0. and lens.shop==before.shop and preview(before.key),
  "Skip checkout and stay with the merchant at "+before.shop)
 restored(before)
 press(KEY_ENTER)
 check(lens.elapsed<0. and not lens.handover.active and wallet()==before.committed,
  "Immediate reconfirmation cannot buy twice at "+before.shop)
 lens.tick(g,.4)

func leave_counter():
 var shop=lens.shop
 press(KEY_ESCAPE)
 check(not lens.active and not lens.handover.active and lens.shop=="" and g.dialogue=="",
  "Leave the counter at "+shop)

func garage(skip):
 # A parked scooter with 18% wear costs ₹2 for service and ₹1 for bodywork.
 var scooter=g.riding.machines[0]
 scooter.art.position=g.bazaar.BAY
 scooter.fuel=0.
 g.damage.records[scooter.kind]={"wear":.18,"side":1.,"rear":false,"fire":0.}
 visit("repair")
 g.interact()
 var index=g.stalls.parked(g).find_custom(func(car):return car[0]==scooter.kind)
 if index<0 or index>=g.actions.size() or not g.dialogue.begins_with("Repair Garage"):
  check(false,"Get a service quote for the scooter in the bay")
  return
 var before=snapshot("repair")
 g.choose(index)
 check(g.damage.loss(scooter.kind)==0. and scooter.fuel==scooter.spec.tank
  and g.cash==before.funds-3 and lens.paid==3,"Charge once, repair and refuel the scooter")
 before.committed=wallet()
 if not lens.active or lens.shop!="repair" or not lens.handover.active:
  check(false,"Begin the physical service exchange")
  return
 var end=lens.handover.duration()
 advance(1.2)
 check(lens.handover.money.is_visible_in_tree(),"Payment to the mechanic")
 press(KEY_ENTER,true)
 if skip:
  press(KEY_ESCAPE)
 else:
  advance(2.)
  check(lens.handover.active and lens.handover.item.is_visible_in_tree()
   and g.cam.is_position_in_frustum(lens.handover.item.global_position),"Mechanic hands back the keys")
  await shot("garage_keys")
  advance(end-3.2+.15)
 check(not lens.active and not lens.handover.active and lens.shop=="" and g.dialogue=="",
  "Leave the garage after "+("skipping the handover" if skip else "the full handover"))
 restored(before)

func meena():
 # Start broke after the garage. A sale at the veranda pays for exactly
 # one snack there and both provisions at the tables inside the shop.
 g.leave_vehicle(g.markers.Market)
 g.hero.root.position=g.pos
 g.fish=0
 g.stamina=38.
 for key in ["fish","snack","rice"]:
  g.stalls._local_trade(g,key,g.pos)
  check(g.cash==0 and not lens.active and not lens.handover.active,"No exchange for rejected "+key)
 g.fish=1
 for row in [["fish",-4,"Market"],["snack",1,"Market"],["banana",1,"Fruit"],["rice",2,"Groceries"]]:
  var key=row[0]
  var outside=row[2]=="Market"
  var point=g.markers.Market if outside else g.interiors[row[2]]+Vector3.BACK
  g.leave_vehicle(point)
  g.hero.root.position=g.pos
  g.update_camera(1.)
  var actor=g.actor.global_transform
  var hero=g.hero.root.global_transform
  var seller=g.cast[5].root.global_transform
  var camera=g.cam.global_transform
  var funds=g.cash
  g.interact()
  if outside:g.choose(0 if key=="fish" else 1)
  g.choose(0)
  if not lens.active or lens.shop!="meena" or not lens.handover.active:
   check(false,"Begin Meena's handover for "+key)
   return
  var h=lens.handover
  check(h.key==key and lens.paid==row[1] and g.cash==funds-row[1],"Meena's payment for "+key)
  advance(1.24 if key=="fish" else 3.29)
  check(is_same(h.keeper,g.cast[5]) and h.keeper.root.is_visible_in_tree() and h.item.is_visible_in_tree()
   and h.item.get_child_count()>0 and g.cam.is_position_in_frustum(h.item.global_position),"Meena exchanges "+key+" in view")
  if key=="snack":await shot("meena_snack")
  if key in ["fish","rice"]:press(KEY_ESCAPE)
  else:advance(h.duration()-lens.elapsed+.1)
  check(not lens.active and not h.active and lens.shop=="" and g.cash==funds-row[1]
   and g.actor.global_transform.is_equal_approx(actor) and g.hero.root.global_transform.is_equal_approx(hero)
   and g.cast[5].root.global_transform.is_equal_approx(seller) and g.cam.global_transform.is_equal_approx(camera),
   "Return to Meena's "+row[2]+" without a second transfer")
 check(g.fish==0 and g.cash==0 and g.stamina==80. and g.stalls.qty(g,"banana")==1 and g.stalls.qty(g,"rice")==1,
  "Meena paid for one fish, served one snack and packed banana and rice")

func run():
 root.disable_3d=true
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await process_frame
 g.test=true
 g.arrival.cancel(g)
 g.day=1
 g.mins=940.
 g.update_sky()
 await physics_frame
 root.disable_3d=false
 g.cash=55
 g.fish=0
 g.stock={}
 g.board={}
 g.frozen=false
 g.yaw=PI
 g.pitch=.04
 lens=g.inspection
 visit("watches")
 if folder!="" and g.stream_terrain:await g.survey.stream(g)
 await shot("counter")
 g.interact()
 check(lens.active and lens.shop=="watches" and lens.key=="watch","Walking to the watch seller opens the stock")
 if not lens.active:
  quit(1)
  return
 var look=g.hero.profile.duplicate(true)
 for i in WATCHES.size():
  press(KEY_1+i)
  var item=g.stalls.GOODS[WATCHES[i]]
  check(preview(WATCHES[i]) and item[0]!="" and item[1]==PRICES[i],"3D preview and price for "+WATCHES[i])
 press(KEY_1)
 press(KEY_E)
 check(lens.key=="watch_navy","Next item")
 press(KEY_Q)
 check(lens.key=="watch","Previous item")
 press(KEY_2)
 var angle=lens.angle
 press(KEY_RIGHT)
 press(KEY_EQUAL)
 check(lens.angle.y>angle.y and lens.zoom>1. and lens.cam.size<lens.full_size,"Rotate and enlarge before buying")
 press(KEY_R)
 check(lens.angle==angle and lens.zoom==1.,"Reset the display")
 check(g.cash==55 and g.stock.is_empty() and g.hero.profile==look,"No charge or appearance changes while browsing")
 await shot("browse")
 var navy=start_trade(14)
 check(lens.elapsed>=0. and lens.paid==14 and g.cash==41 and g.stalls.qty(g,"watch_navy")==1 and g.hero.profile.wrist==4 and g.glance.worn(g),"Buy and wear midnight blue for ₹14")
 await shot("handover")
 advance(4.70-lens.elapsed)
 var exchange=lens.handover
 check(exchange.active and exchange.item.is_visible_in_tree()
  and exchange.item.has_node("Keepsake_watch_navy") and g.cam.is_position_in_frustum(exchange.item.global_position)
  and exchange.previous.root.is_visible_in_tree() and not g.hero.root.visible,"Lift the selected navy watch before it appears on the wrist")
 await shot("watch_fitting")
 advance(5.74-lens.elapsed)
 var dial=g.hero.fore[1].get_node("WristDial")
 check(exchange.active and exchange.item.is_visible_in_tree() and not exchange.previous.root.visible
  and is_same(exchange.wearer,g.hero) and not dial.visible and not exchange.item.get_node("Keepsake_watch_navy/Leather").visible
  and dial.global_position.distance_to(exchange.item.global_position)<.008 and g.cam.is_position_in_frustum(dial.global_position),
  "Show the selected face and wrapped strap on the wrist, with the dial in view")
 await shot("watch_worn")
 advance(navy.duration+2.03-lens.elapsed)
 check(lens.active and not lens.handover.active and lens.elapsed>=0. and lens.paid==14,
  "Show the receipt after the physical handover")
 await shot("transaction")
 advance(lens.SHOW-2.03+.5)
 check(lens.active and lens.elapsed<0. and preview("watch_navy") and g.cash==41,"Return to the same item after checkout")
 restored(navy)
 check(dial.visible,"Restore the working wrist clock after the macro shot")
 press(KEY_3)
 await shot("rose")
 var rose=start_trade(18)
 check(lens.elapsed>=0. and g.cash==23 and g.hero.profile.wrist==5 and g.glance.worn(g),"Rose gold costs ₹18 and has working hands")
 skip_trade(rose)
 press(KEY_2)
 press(KEY_ENTER)
 check(lens.paid==0 and g.cash==23 and g.stalls.qty(g,"watch_navy")==1 and g.hero.profile.wrist==4,"Re-equip owned watch for free")
 if lens.elapsed>=0.:press(KEY_ESCAPE)
 lens.tick(g,.4)
 press(KEY_1)
 g.cash=0
 reject("insufficient cash")
 g.cash=23
 g.mins=0.
 reject("after hours")
 g.mins=940.
 g.mode="bike"
 reject("while riding")
 g.mode="foot"
 var at=g.pos
 g.pos=g.bazaar.sites.sandals.point
 g.actor.position=g.pos
 reject("at another counter")
 g.pos=at
 g.actor.position=at
 leave_counter()
 for id in ["grocery","produce","textile","sandals"]:
  visit(id)
  g.interact()
  var offers=g.stalls.PAGES[id]
  var complete=lens.active and lens.shop==id
  for index in offers.size():
   if not complete:break
   press(KEY_1+index)
   complete=preview(offers[index])
  check(complete and g.cash==23,"Browse all stock at "+id)
  if lens.active:press(KEY_ESCAPE)
 visit("barber")
 g.interact()
 var prior=g.hero.profile.duplicate(true)
 press(KEY_2)
 check(lens.active and lens.shop=="barber" and preview("part") and g.hero.profile==prior and g.cash==23,"Preview a haircut without changing appearance")
 await shot("barber")
 press(KEY_ESCAPE)
 visit("market")
 g.interact()
 check(lens.active and lens.shop=="market" and preview("fish"),"Browse fish at the market")
 var fish=start_trade(6)
 check(g.fish==1 and g.cash==17,"Pay ₹6 for one fish")
 skip_trade(fish)
 check(g.fish==1 and g.cash==17 and lens.elapsed<0.,"Repeated confirmation cannot charge twice")
 press(KEY_3)
 var sale=start_trade(-4)
 check(g.fish==0 and g.cash==21 and lens.paid==-4,"Sell the fish back for ₹4")
 await shot("sale")
 skip_trade(sale)
 leave_counter()
 g.save_game(SAVE_PATH)
 g.stock={}
 g.cash=0
 var changed=g.hero.profile.duplicate(true)
 changed.wrist=0
 g.apply_appearance(changed)
 g.load_game(SAVE_PATH)
 check(g.cash==21 and g.stalls.qty(g,"watch_navy")==1 and g.stalls.qty(g,"watch_rose")==1 and g.hero.profile.wrist==4 and g.glance.worn(g),"Wallet, purchases and equipped watch survive reload")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
 # Cover the other five counters with actual purchases, not just previews.
 var cut="part" if g.hero.profile.hair==3 else "crop"
 for row in [["grocery","thread",1],["produce","fruit",1],["textile","lungi",7],["sandals","sandal",4],["barber",cut,2]]:
  var id=row[0]
  var item=row[1]
  visit(id)
  g.interact()
  if not lens.active or lens.shop!=id:
   check(false,"Open "+id)
   break
  press(KEY_1+g.stalls.PAGES[id].find(item))
  var qty=g.stalls.qty(g,item)
  var trade=start_trade(row[2])
  var acquired=g.stalls.qty(g,item)==qty+1 if id!="barber" else g.hero.profile.hair==g.stalls.STYLES[item].hair
  check(lens.key==item and acquired,"Receive "+item+" at payment")
  skip_trade(trade)
  leave_counter()
 check(g.cash==6,"Each sale and purchase entered the wallet exactly once")
 await garage(false)
 await garage(true)
 check(g.cash==0,"Two ₹3 repairs use exactly the remaining ₹6")
 await meena()
 print("Shop browser checks ",errors," failures.")
 quit(1 if errors else 0)
