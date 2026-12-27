extends RefCounted
# Prices are gameplay values. A sale always pays less than a purchase.
const GOODS={
 "thread":["Spool of thread",1],"rod":["Cane fishing rod",6],"paper":["Today’s paper",1],
 "rice":["Rice for kanji",2],"dal":["Toor dal",2],"spice":["Curry spices",1],
 "banana":["Banana for the hens",1],"fruit":["Ripe mango",1],"okra":["Vendakka",1],
 "fish":["Karimeen",6],"chicken":["Live chicken",8],
 "lungi":["Indigo checked lungi",7],"sari":["Ivory kasavu sari",12],"kurta":["Rust cotton kurta",6],
 "sandal":["Leather sandals",4],"chappal":["Rubber chappals",2],"shoes":["Lace-up shoes",7],
 "watch_navy":["Midnight blue",14],"watch_rose":["Rose gold",18],
 "watch":["Leather-strap watch",10],"bracelet":["Gold-tone bangles",5],"band":["Red thread bracelet",1],
 "crop":["Short crop",2],"part":["Side part",2],"shave":["Clean shave",1],
 "branch":["Mango branch",0]
}
const DETAILS={
 "thread":"A spool of strong thread. Take a branch from a mango tree with B, then press E at the river to rig your first line.",
 "rod":"A cane rod with the line already tied. Use it at a clear stretch of river. It replaces a branch rod.",
 "paper":"A copy of today’s newspaper. Press J to unfold it and read the village news.",
 "rice":"One measure for kanji. Cook it at home when the pot is free to restore your energy.",
 "dal":"Split yellow pigeon peas. Cook with vendakka and spices in your kitchen for sambar.",
 "spice":"A small packet of ground spices for vendakka sambar. Add dal and okra at home.",
 "banana":"Take it to the hens and scatter pieces with E, or eat it from the provisions in your bag.",
 "fruit":"A ripe local mango. Eat it for energy or offer one to a squirrel.",
 "okra":"Tender green okra. Combine with dal and spices at home to make sambar.",
 "fish":"Pearl spot from the backwaters. Cook it at home or bring a fish to Manju the cat.",
 "chicken":"One live bird. You can also catch a hen in the village and sell it here.",
 "lungi":"Indigo checks with a pale border. Worn full length with a light shirt. Come back to put it on again for free.",
 "sari":"Ivory cloth with a gold kasavu border and a dark red blouse. Wear it again here for free.",
 "kurta":"A rust cotton kurta with cream trousers. Wear the set again here for free.",
 "sandal":"A pair of leather sandals with straps. Put them back on here for free.",
 "chappal":"Light rubber slip-ons. Return here to put them back on for free.",
 "shoes":"A pair of closed lace-ups. Return here to put them back on for free.",
 "watch_navy":"Silver case, midnight dial and navy leather.",
 "watch_rose":"A rose-gold case with a cream dial and tan leather.",
 "watch":"A brass case on a leather strap. Wear it, then press 7 on foot to check the village time.",
 "bracelet":"A set of gold-tone bangles. These replace your current wrist accessory.",
 "band":"A simple red thread tied at the wrist. It replaces your current wrist accessory.",
 "crop":"A close trim. Your facial hair stays as it is.",
 "part":"A neat side part. Your facial hair stays as it is.",
 "shave":"A clean shave that leaves your hairstyle unchanged.",
 "snack":"A quick bite at the counter. Eat it here to restore up to 42 energy."
}
const PAGES={
 "grocery":["thread","rod","paper","rice","dal","spice"],"produce":["banana","fruit","okra"],
 "market":["fish","chicken","-fish","-chicken"],"textile":["lungi","sari","kurta"],
 "sandals":["sandal","chappal","shoes"],"watches":["watch","watch_navy","watch_rose","bracelet","band"],"barber":["crop","part","shave"]
}
const SELL={"fish":4,"chicken":5}
const STYLES={
 "lungi":{"top":1,"bottom":2,"shirt":Color("f6eedf"),"cloth":Color("303d73"),"trim":Color("b3d2cc"),"tuck":false},
 "sari":{"top":4,"bottom":3,"shirt":Color("77402b"),"cloth":Color("fff4d4"),"trim":Color("d5a83b"),"border":2},
 "kurta":{"top":3,"bottom":4,"shirt":Color("a34929"),"cloth":Color("f8e6c3"),"towel":false},
 "sandal":{"footwear":1},"chappal":{"footwear":0},"shoes":{"footwear":3},
 "watch_navy":{"wrist":4},"watch_rose":{"wrist":5},"watch":{"wrist":1},"bracelet":{"wrist":2},"band":{"wrist":3},
 "crop":{"hair":3},"part":{"hair":0},"shave":{"beard":0}
}
var guided=""
var tracking=null
var tracking_title=""
var retarget=0.

func restore(data):
 var result={}
 if data is Dictionary:
  for id in data:
   if id not in GOODS or id in ["fish","fruit","banana","rice"]:continue
   var v=data[id]
   if v is float or v is int:
    result[id]=clampi(int(v),0,2 if id=="rod" else (1 if id in STYLES or id=="branch" else 999))
 return result

func qty(g,id):
 if id=="fish":return g.fish
 if id=="fruit":return g.fruit
 if id in ["banana","rice"]:return 1 if g.flags.get(id,false) else 0
 return g.stock.get(id,0)

func change(g,id,n):
 if id=="fish":g.fish+=n
 elif id=="fruit":g.fruit+=n
 elif id in ["banana","rice"]:g.flags[id]=n>0
 else:g.stock[id]=qty(g,id)+n

func prompt(g):
 if g.mode!="foot" or not g.board.is_empty() or g.groves.holding or not g.fauna.handling.is_empty():return false
 var b=g.bazaar
 var id=b.nearby(g.pos)
 if id=="":return false
 g.active="Bazaar"
 g.prompt="Browse "+b.title(id) if b.is_open(id,g.mins) else b.title(id)+"   ·   Closed   "+b.hours(id)
 if id=="repair" and b.is_open(id,g.mins):g.prompt="Request a repair"
 return true

func open(g,id,page=0,receipt="",acquired=""):
 var b=g.bazaar
 if id=="" or b.nearby(g.pos)!=id:return
 if not b.is_open(id,g.mins):
  g.message(b.title(id)+" opens daily   ·   "+b.hours(id))
  return
 if id=="repair":
  workshop(g)
  return
 var items=PAGES[id]
 var opt=[]
 var more=items.size()>4
 var start=page*3
 for offer in items.slice(start,start+(3 if more else 4)):
  var key=offer.trim_prefix("-")
  var buy=key==offer
  var owned=qty(g,key)>0 and id in ["watches","sandals","textile"]
  var price=GOODS[key][1] if buy else SELL[key]
  var desc=GOODS[key][0]+"    "+("Owned" if owned else ("" if buy else "Sell  +")+"₹"+str(price))
  opt.append([desc,examine.bind(g,id,offer,page)])
 if more:opt.append([("Bracelets  →" if page==0 else "←  Watches") if id=="watches" else ("Rice, dal and spices  →" if page==0 else "←  Tackle and newspapers"),open.bind(g,id,1-page)])
 var note="Open "+b.hours(id)
 if id=="market":note="In your bag     %d fish     ·     %d chicken"%[g.fish,qty(g,"chicken")]
 if id=="grocery":note="Tie thread to a mango branch by the river or buy a ready rod." if page==0 else "Cook at home. Try dal, okra and spice together."
 if id=="produce":note="Take a banana to the hens or use okra in a curry."
 if id in ["textile","sandals","watches"]:note="Wear it now. You can put it on again here for free."
 if receipt!="":note=receipt+"   ·   Esc to leave"
 if acquired!="" and qty(g,acquired)>0:
  opt.append(["Inspect purchase in 3D",g.stay,{"inspect":acquired}])
 g.menu("%s    ·    ₹%d\nChoose an item to examine it.\n%s"%[b.title(id),g.cash,note],opt)
 g.speak_time=0.

# Inspection is read-only. Keep the illustration on the action so that
# cancelling, saving or entering another menu cannot leave a stale preview.
func _show(g,key,action,confirm,back,back_title="Back to counter"):
 var label=GOODS[key][0] if key in GOODS else "Meena’s snack"
 var count0=qty(g,key)
 var holding="%d in bag"%count0
 if key=="rod":holding=["No rod","Branch rod","Cane rod"][clampi(count0,0,2)]
 elif key=="snack":holding="Energy %d%%"%roundi(g.stamina)
 elif key in ["crop","part","shave"]:holding="Current style" if g.hero.profile.get(STYLES[key].keys()[0])==STYLES[key].values()[0] else "Barber service"
 elif key in STYLES:holding="Owned" if count0>0 else "Not owned"
 g.menu("%s\n₹%d in pocket   ·   %s\n%s"%[label,g.cash,holding,DETAILS[key]],[[action,confirm,{"item":key}],[back_title,back]])
 g.speak_time=0.

func examine(g,id,offer,page=0):
 if not PAGES.has(id) or not offer in PAGES[id] or g.bazaar.nearby(g.pos)!=id or not g.bazaar.is_open(id,g.mins):return
 var key=offer.trim_prefix("-")
 var action="Buy one    ·    ₹%d"%GOODS[key][1]
 if offer!=key:action="Sell one    ·    +₹%d"%SELL[key]
 elif id=="barber":action="Choose this style    ·    ₹%d"%GOODS[key][1]
 elif key in STYLES:action="Wear again    ·    Free" if qty(g,key)>0 else "Buy and wear    ·    ₹%d"%GOODS[key][1]
 _show(g,key,action,trade.bind(g,id,offer,page),open.bind(g,id,page))

func meena(g):
 g.menu("Meena’s store\nChoose an item to examine it.",[
  ["Karimeen    ·    Sell  +₹4",local_goods.bind(g,"fish")],
  ["Counter snack    ·    ₹1",local_goods.bind(g,"snack")],
  ["Directions to West Bazaar",locate.bind(g,"market")]])

func local_goods(g,key):
 var outer=key in ["fish","snack"]
 var label={"fish":"Sell one    ·    +₹4","snack":"Buy and eat    ·    ₹1","banana":"Buy one    ·    ₹1","rice":"Buy one    ·    ₹2"}
 _show(g,key,label[key],_local_trade.bind(g,key,g.pos),meena.bind(g) if outer else g.stay,"Back to counter" if outer else "Leave it here")

func _local_trade(g,key,at):
 if g.inspection.active or g.mode!="foot" or g.pos.distance_to(at)>.3 or not g.shops.is_open("STORES",g.mins):return
 var before=g.cash
 if key=="fish":g.sell()
 elif key=="snack":g.snack()
 elif key in ["rice","banana"]:
  if qty(g,key)>0:g.message("Use the one you have first.");return
  if g.cash<GOODS[key][1]:g.message("You need ₹%d."%GOODS[key][1]);return
  g.cash-=GOODS[key][1]
  change(g,key,1)
  g.finished("A banana for the hens. Press E near the flock." if key=="banana" else "One measure of rice. Cook kanji at home.")
 # Existing sale and snack actions can reject an empty bag or pocket.
 var amount=before-g.cash
 if amount!=0:g.inspection.service(g,amount,"meena",key)

func trade(g,id,offer,page=0,from_counter=false):
 if g.mode!="foot" or not PAGES.has(id) or not offer in PAGES[id] or g.bazaar.nearby(g.pos)!=id or not g.bazaar.is_open(id,g.mins):
  return {"error":"Counter unavailable. Return during shop hours."}
 var k=offer.trim_prefix("-")
 var buy=k==offer
 var n=qty(g,k)
 var price=GOODS[k][1] if buy else -SELL[k]
 if k in STYLES and id!="barber" and n>0:price=0
 var fail=""
 if not buy and n<1:fail="Nothing to sell yet"
 elif buy and k=="rod" and n==2:fail="You already have a cane rod"
 elif buy and k in ["rice","banana"] and n>0:fail="Use the one you have first"
 elif buy and n>=(99 if k=="fruit" else 999):fail="Your bag is full"
 elif price>g.cash:fail="You need ₹%d more"%(price-g.cash)
 elif id=="barber" and g.hero.profile.get(STYLES[k].keys()[0])==STYLES[k].values()[0]:fail="You already have that look"
 if fail!="":
  if not from_counter:open(g,id,page,fail)
  return {"error":fail}
 g.cash-=price
 if k in STYLES:
  var p=g.hero.profile.duplicate(true)
  p.merge(STYLES[k],true)
  if from_counter:g.apply_appearance(p,true)
  else:g.apply_appearance(p)
  if id!="barber":g.stock[k]=1
 elif k=="rod":g.stock.rod=2
 else:change(g,k,1 if buy else -1)
 var result=GOODS[k][0]+"   ·   "+("Wearing" if k in STYLES else "%d in bag"%qty(g,k))
 if id=="barber":result="All done   ·   "+GOODS[k][0]
 if not buy:result="Sold one for ₹%d   ·   %d left"%[-price,qty(g,k)]
 g.sound(738,.23,1.38)
 g.save_game()
 if not from_counter:open(g,id,page,result,k if buy and id!="barber" else "")
 return {"price":price,"result":result}

const Garage=preload("res://garage_service.gd")

func parked(g):
 var options=[]
 if g.jeep.position.distance_to(g.bazaar.BAY)<5.45 and g.jeep.linear_velocity.length()<.3:
  options.append(["jeep","Jeep",g.motor])
 if g.loan.body and not g.loan.active and g.loan.body.position.distance_to(g.bazaar.BAY)<5.45:
  options.append([g.loan.slot,g.loan.label,g.loan.dyn])
 for m in g.riding.machines:
  if m.state=="park" and m.art.position.distance_to(g.bazaar.BAY)<5.45:options.append([m.kind,m.label,m])
 if g.damage.loss("bike")>0. and g.bicycle.position.distance_to(g.bazaar.BAY)<5.45:options.append(["bike","Roadster bicycle",null])
 return options

func workshop(g):
 var options=[]
 for car in parked(g):
  var q=Garage.quote(g,car[0],true)
  var label=("Repair & service " if q.wear else "Service ")+car[1]+"   ·   Rs %d"%q.total
  options.append([label,service.bind(g,car[0],q.total,true)])
 var detail="Park in the bay outside and return to the counter." if options.is_empty() else "Service includes fuel for motor vehicles."
 if options.is_empty():options.append(["Mark the parking bay",pin.bind(g,g.bazaar.BAY,"Garage bay")])
 if Garage.damaged(g):
  detail+=" I can send a mechanic out for Rs 3 extra."
  options.append(["Inspect damage and parts prices",repair_book.bind(g)])
 g.menu("Repair Garage    ·    Rs %d\n%s"%[g.cash,detail],options)

func repair_book(g,page=0):
 if not Garage.at_counter(g):return
 var slots=Garage.damaged(g)
 if slots.is_empty():workshop(g);return
 if page*Garage.PAGE>=slots.size():page=0
 var choices=[]
 for i in range(page*Garage.PAGE,mini(slots.size(),(page+1)*Garage.PAGE)):
  var slot=slots[i]
  var wear=roundi(g.damage.records[slot].wear*100.)
  choices.append(["%s   ·   %d%% damage"%[Garage.label(g,slot),wear],inspect_repair.bind(g,slot,page)])
 if slots.size()>Garage.PAGE:
  choices.append(["More vehicles" if (page+1)*Garage.PAGE<slots.size() else "First vehicles",repair_book.bind(g,page+1)])
 choices.append(["Back to the counter",workshop.bind(g)])
 g.menu("Mechanic   ·   Repair register\nChoose a vehicle for a free estimate.",choices)

func inspect_repair(g,slot,page):
 if not Garage.at_counter(g) or slot not in Garage.damaged(g):return
 var bay=parked(g).any(func(c):return c[0]==slot)
 var q=Garage.quote(g,slot,bay)
 var title=Garage.label(g,slot)+"   ·   %d%% damage"%q.wear
 var pay="Repair in bay" if bay else "Send the mechanic"
 var note="Engine disabled. " if q.wear>=96 and slot!="bike" else ""
 g.menu(title+"\n"+note+q.text+"\nIn pocket   ·   Rs %d"%g.cash,[
  ["%s   ·   Rs %d"%[pay,q.total],service.bind(g,slot,q.total,bay)],
  ["Back to the register",repair_book.bind(g,page)]])

func service(g,slot,quoted=-1,in_bay=true):
 if not Garage.at_counter(g):return
 var bay=parked(g).any(func(c):return c[0]==slot)
 if bay!=in_bay or (not bay and slot not in Garage.damaged(g)):
  g.message("Bring the vehicle back or request a new estimate.")
  return
 var q=Garage.quote(g,slot,bay)
 if quoted>=0 and quoted!=q.total:
  g.message("The work needed has changed. Ask for a new estimate.")
  return
 if g.cash<q.total:g.message("You need Rs %d more."%(q.total-g.cash));return
 Garage.service(g,slot)
 g.cash-=q.total
 g.finished(Garage.label(g,slot)+" serviced   ·   Rs %d paid"%q.total)
 if g.bazaar.nearby(g.pos)=="repair":g.inspection.service(g,q.total)

func bag(g):
 var rod=["No rod","Branch rod","Cane rod"][clampi(qty(g,"rod"),0,2)]
 var choices=[["Find a shop",directory.bind(g)],["Find animals",animals.bind(g)],["Food and provisions",food.bind(g)],["Find fishing and supplies",tackle.bind(g)]]
 if not g.inspection.available(g).is_empty():choices.append(["Inspect items in 3D",g.stay,{"inspect":""}])
 g.menu("Your bag    ·    ₹%d\n%d fish    ·    %d chicken    ·    %s    ·    %d paper\n%d spool    ·    %d branch    ·    %d mango"%[g.cash,g.fish,qty(g,"chicken"),rod,qty(g,"paper"),qty(g,"thread"),qty(g,"branch"),g.fruit],
  choices)
 g.speak_time=0.

func food(g):
 var opt=[]
 var lines=[]
 for k in ["rice","banana","dal","spice","okra","fruit"]:
  var count0=qty(g,k)
  if count0>0:lines.append("%d %s"%[count0,{"rice":"rice","banana":"banana","fruit":"mango"}.get(k,k)])
 if g.fruit>0:opt.append(["Eat a mango",eat.bind(g,"fruit")])
 if qty(g,"banana")>0:opt.append(["Eat the banana",eat.bind(g,"banana")])
 opt.append(["Mark the home kitchen",pin.bind(g,g.new_markers.Kitchen,"Kitchen")])
 opt.append(["Back to bag",bag.bind(g)])
 var info="   ·   ".join(lines) if not lines.is_empty() else "No provisions yet."
 g.menu("Provisions\n"+info+"\nCook dal, spices and okra together at home.",opt)

func eat(g,k):
 if k not in ["fruit","banana"] or qty(g,k)<1:return
 change(g,k,-1)
 g.stamina=minf(100.,g.stamina+18.)
 g.hand_anim=1.
 g.finished("A little more energy for the road.")

func can_cook(g):
 return qty(g,"dal")>0 and qty(g,"spice")>0 and qty(g,"okra")>0

func curry(g):
 if not can_cook(g):return
 for k in ["dal","spice","okra"]:change(g,k,-1)
 g.stir_time=5.
 g.stamina=100.
 g.finished("Vendakka sambar   ·   Energy restored")

func directory(g,page=0):
 var rows=[]
 if page==0:rows.append(g.cafe.stall.directory_row(g))
 for id in ["grocery","produce","market","textile","sandals","watches","barber","repair"].slice(3*page,3*page+3):
  var b=g.bazaar
  rows.append([b.title(id)+"    ·    "+b.hours(id),locate.bind(g,id)])
 rows.append([["More shops   →","Barber and repairs   →","←   First shops"][page],directory.bind(g,(page+1)%3)])
 g.menu("West Bazaar\nWest of Kadavu Junction. Choose a counter to mark it on your map.",rows)

func locate(g,id):
 pin(g,g.bazaar.sites[id].point,g.bazaar.title(id))

func animals(g,second=false):
 var rows=[]
 if not second:rows.append(["Village dog",pin.bind(g,g.yard_dog,"Dog")])
 for r in g.fauna.herd:
  if second and r.get("pup",false):rows.append([r.title+"   ·   "+r.stage,pin.bind(g,r.root,r.title)])
  if r.kind in (["Cow","Cat"] if not second else ["Ox","Squirrel"]):
   rows.append([r.title+("   ·   "+r.get("stage",r.kind) if r.kind!="Squirrel" else ""),pin.bind(g,r.root,r.title)])
 if second:
  for h in g.fowl:
   if h.body.visible:
    rows.append(["Village hens",pin.bind(g,h.body,"Hen yard")])
    break
 rows.append(["←   Dog, cat and cow" if second else "Kuttu, ox, squirrel and hens   →",animals.bind(g,not second)])
 g.menu("Village animals\nChoose one to track it on the map. Approach slowly on foot.",rows)

func tackle(g):
 var tree=g.groves.orchards[0]
 for t in g.groves.orchards:
  if t.center.distance_to(g.pos)<tree.center.distance_to(g.pos):tree=t
 g.menu("Fishing\nB at a mango tree. Buy thread and walk to the river. E ties the line and casts. Mani’s loan rod works on either bank.",
 [["Nearest mango tree",pin.bind(g,tree.center,"Mango tree")],["Buy thread or a rod",locate.bind(g,"grocery")],["Mani’s jetty",pin.bind(g,g.markers.Fishing,"Fishing")],["Fish and chicken market",locate.bind(g,"market")]])

func pin(g,dest,label):
 var a=g.hud.atlas
 tracking=dest if dest is Node3D else null
 tracking_title=label
 guided=label
 var p=dest.global_position if tracking else dest
 a.choose(a.planar(p),label)
 g.message(label+"   ·   Follow the green arrow above. M opens the map.",3.)

func tick(g,dt):
 if not tracking:return
 retarget-=dt
 if retarget>0.:return
 retarget=.48
 var a=g.hud.atlas
 if a.pin_name!=tracking_title or not is_instance_valid(tracking):
  tracking=null
  return
 if not tracking.visible:
  tracking=null
  a.clear_pin()
  return
 var p=a.planar(tracking.global_position)
 if p.distance_to(a.pin)>.6:a.choose(p,tracking_title)
