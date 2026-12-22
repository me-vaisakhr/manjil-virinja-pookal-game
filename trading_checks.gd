extends RefCounted
static func at(g,id):
 g.dialogue=""
 g.actions=[]
 g.leave_vehicle(g.bazaar.sites[id].point)
 g.update_prompt()
 g.interact()
 g.check(g.active=="Bazaar" and g.dialogue.begins_with(g.bazaar.title(id)) and g.actions.size()>=1,"Walk up and trade at "+g.bazaar.title(id))

static func confirm(g,index):
 var funds=g.cash
 g.choose(index)
 g.check(g.cash==funds and g.actions.size()==2 and g.actions[0].size()==3 and g.dialogue.contains("in pocket"),"Examining stock is free")
 g.choose(0)

static func run(g):
 var t=g.stalls
 g.mins=660.
 g.cash=50
 g.flags={}
 g.fish=0
 g.stock={}
 g.tea=false
 g.day=3
 g.board={}
 g.frozen=false
 g.village_dog.finish()
 g.bazaar.tick(g)
 at(g,"market")
 g.choose(1)
 g.check(g.cash==50 and t.qty(g,"chicken")==0 and g.dialogue.contains("live bird"),"Inspect chicken before purchase")
 g.choose(1)
 g.check(g.cash==50 and t.qty(g,"chicken")==0 and g.actions.size()==4,"Back restores stock list without buying")
 confirm(g,3)
 g.check(g.cash==50 and t.qty(g,"chicken")==0,"No sale without a chicken")
 confirm(g,1)
 confirm(g,0)
 g.check(g.cash==36 and g.fish==1 and g.stock.get("chicken")==1,"Fish and live bird in same bag")
 confirm(g,2)
 confirm(g,3)
 g.check(g.cash==45 and g.fish==0 and t.qty(g,"chicken")==0,"Sales pay once, less than buying")
 g.choose(0)
 g.mins=0.
 g.choose(0)
 g.check(g.cash==45 and g.fish==0,"Close time rechecked at payment")
 g.mins=720.
 at(g,"grocery")
 confirm(g,0)
 confirm(g,2)
 g.check(g.cash==43 and t.qty(g,"thread")==1 and g.paper.count(g)==1,"Spool and readable newspaper")
 g.choose(3)
 g.choose(2)
 g.choose(1)
 g.check(g.actions[0][0].contains("Rice") and t.qty(g,"spice")==0,"Back restores second grocery page")
 confirm(g,1)
 confirm(g,2)
 at(g,"produce")
 confirm(g,0)
 confirm(g,2)
 g.check(t.can_cook(g) and g.flags.get("banana",false),"Cookery and hen provisions share the bag")
 g.stamina=58.
 t.curry(g)
 t.curry(g)
 g.check(g.stamina==100. and not t.can_cook(g) and t.qty(g,"okra")==0,"One meal consumes one set of ingredients")
 at(g,"textile")
 var paid=g.cash-7
 confirm(g,0)
 confirm(g,0)
 g.check(g.cash==paid and g.hero.profile.bottom==2,"Lungi changes player, repeat wear free")
 at(g,"sandals")
 confirm(g,0)
 g.check(g.hero.profile.footwear==1 and g.cash==paid-4,"Leather sandals fitted")
 at(g,"watches")
 confirm(g,0)
 g.check(g.hero.profile.wrist==1 and g.hero.has("watch_minute"),"Wristwatch fitted with working hands")
 preload("res://inspection_checks.gd").run(g)
 preload("res://clock_checks.gd").run(g)
 at(g,"barber")
 var cut=1 if g.hero.profile.hair==3 else 0
 confirm(g,cut)
 g.check(g.hero.profile.hair==(3 if cut==0 else 0),"Barber changes hairstyle")
 var cash=g.cash
 g.cash=0
 at(g,"grocery")
 confirm(g,1)
 g.check(g.cash==0 and t.qty(g,"rod")==0,"Insufficient cash never adds goods")
 g.cash=cash
 confirm(g,1)
 g.check(t.qty(g,"rod")==2 and g.cash==cash-6,"Shop fishing rod upgrade")
 g.dialogue=""
 var path="user://test-bag21.json"
 g.save_game(path)
 g.cash=122
 g.stock={}
 g.load_game(path)
 g.check(g.cash==cash-6 and t.qty(g,"rod")==2 and g.paper.count(g)==1 and g.hero.profile.bottom==2,"Spent cash, look and items survive reload")
 var legacy=JSON.parse_string(FileAccess.get_file_as_string(path))
 legacy.erase("stock")
 for x in [0,81]:
  legacy.cash=x
  var file=FileAccess.open(path,FileAccess.WRITE)
  file.store_string(JSON.stringify(legacy))
  file.close()
  g.load_game(path)
  g.check(g.cash==maxi(50,x),"One time opening balance with legacy cash "+str(x))
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 var bike=g.riding.machines[0]
 var was=bike.art.position
 bike.art.position=g.bazaar.BAY
 bike.fuel=0.
 g.damage.records[bike.kind]={"wear":.62,"side":1.,"rear":false,"fire":0.}
 at(g,"repair")
 g.choose(0)
 g.check(g.damage.loss(bike.kind)==0. and g.cash==75 and bike.fuel==bike.spec.tank,"Garage repairs a damaged scooter in the bay")
 bike.art.position=was
 t.bag(g)
 g.choose(0)
 # The shop directory can include the tea stall ahead of the bazaar.
 var market_row=g.actions.find_custom(func(row):return row[0].begins_with(g.bazaar.title("market")))
 g.choose(market_row)
 g.check(market_row>=0 and g.hud.atlas.pin.distance_to(g.hud.atlas.planar(g.bazaar.sites.market.point))<.001,"Bag provides a mapped fish market")
 t.bag(g)
 g.choose(1)
 g.choose(2)
 g.check(t.tracking==g.fauna.herd[1].root,"Track Lakshmi on the map")
 g.hud.atlas.clear_pin()
 t.tick(g,1.)
 g.check(t.tracking==null,"Manual unpin releases animal tracking")
 g.chatter.stop()
 var w=g.routines.regulars.slice(0,2)
 g.walker=w
 for n in 2:
  var a=w[n]
  a.m.root.position=Vector3(-4.,0.,12.+1.7*n)
  a.m.root.visible=true
  a.merge({"delay":0.,"service":"","meal_stage":"","working":false,"abode":false,"next_chat":0.,"answered":0.},true)
 g.leave_vehicle(Vector3(-3.6,0.,10.))
 g.chatter.cooldown=0.
 g.chatter.wait=0.
 g.chatter.tick(g,.62)
 g.check(g.chatter.pair.size()==2 and w[0].m.get("chat_speaking",false) and w[1].delay>0.,"Passers-by stop and one starts a conversation")
 g.chatter.tick(g,3.)
 g.check(w[1].m.get("chat_speaking",false) and not w[0].m.get("chat_speaking",false),"The listener answers")
 g.chatter.tick(g,3.4)
 g.chatter.tick(g,.7)
 g.check(g.chatter.pair.is_empty() and not w[0].m.has("chat_point") and w[1].delay<=0.,"Pedestrians resume errands without looping")
 g.chatter.talk(g,w[0],"Testing")
 g.choose(0)
 g.check(g.notice.contains("Testing"),"Ask a neighbour about their day")
