extends RefCounted
# A single cook owns the kettle and the tray. A customer keeps their place
# while waiting, but a second order can start as soon as the tray is down.
const Dining=preload("res://dining.gd")
const Food=preload("res://refreshments.gd")
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const COUNTER=-1
const SHELF=-2
const STOCK=["biscuit","murukku","unda","banana"]
# Short name, description, price in rupees, energy, opening and closing minute.
const ITEMS={
 "chaya":["Chaya","Pulled milk tea  ·  150 ml",1,18,300,1200],
 "kattan":["Kattan chaya","Black tea  ·  150 ml",1,12,300,1200],
 "puttu":["Puttu & kadala","Rice puttu, coconut and black chickpea curry",3,56,300,1200],
 "dosa":["Dosa & chammanthi","Crisp roast dosa with coconut chutney",2,45,300,1200],
 "appam":["Appam & stew","Lacy appam with coconut vegetable stew",3,48,300,1200],
 "idli":["Idli & sambar","Two steamed idlis with hot sambar",2,42,300,1200],
 "meals":["Rice meals","Rice, sambar, thoran and pickle",3,65,660,900],
 "pazhampori":["Pazhampori","Ripe banana in a crisp batter",1,26,900,1200],
 "banana":["Banana","A ripe banana from the bunch",1,23,300,1200],
 "biscuit":["Biscuit","A crisp biscuit from the tin",1,11,300,1200],
 "murukku":["Murukku","Crunchy rice flour spirals",1,16,300,1200],
 "unda":["Ari unda","Roasted rice, coconut and jaggery",1,20,300,1200],
 "water":["Water","A glass of well water",0,5,300,1200]
}
var menu=preload("res://tea_menu.gd").new()
var food=Food.new()
var diner=Dining.new()
var visitor=Dining.new()
var headline=""
var hint=""
var phase=""
var course={}
var customer={}
var guest={}
var target={}
var stock={}
var today=-1
var seated=false
var elapsed=0.
var pending=""
var exit_pos=Vector3.ZERO
var entrance=[]
var table={}
var stall=preload("res://tea_stall.gd").new()
var gaze=Vector3.ZERO
var lens=Vector3.ZERO
var camera_start=true
var booster=null
var stool=0.
var speed_up=false
var pickup=preload("res://display_pick.gd").new()
var chosen_shelf={}
var inspect={}


func setup(g):
 table=g.cafe_layout.seats[0]
 if "bazaar" in g and not g.bazaar.sites.is_empty():
  stall.setup(g)
  var local=stall.shell.to_local(g.actor.position)
  if absf(local.x)<1.51 and local.z> -1.52 and local.z<2.47:
   g.actor.position=stall.point
   g.pos=g.actor.position
 sync_stock(g)
 # Saves from the old floor plan may put the capsule in a new bench.
 if g.room_for(g.actor.position)=="CHAYA":
  g.actor.position=g.cafe_layout.center+g.cafe_layout.rot*Vector3(2.65,.37,.56)
  g.pos=g.actor.position

func radio_position(g):
 return g.cafe_layout.center+g.cafe_layout.rot*Vector3(-2.287,1.832,1.065)

func watch(g):
 if not g.shops.is_open("CHAYA",g.mins):return
 pending="chaya"
 _counter(g)

func locked():return phase!=""
func owns_kettle():return not course.is_empty() or (locked() and not at_stall())
func npc_busy(m):return not guest.is_empty() and guest.m.root==m.root
func sync_stock(g):
 if today==g.day:return
 today=g.day
 var stored=g.flags.get("cafe_stock",{})
 if not stored is Dictionary or stored.get("day",-1)!=today:stored={}
 stock={"day":today}
 for id in STOCK:stock[id]=clampi(int(stored.get(id,6)),0,6)
 g.flags.cafe_stock=stock
 _refresh(g)
func _refresh(g):
 for d in g.cafe_layout.displays:food.set_stock(d.node,stock[d.id])
func sell(g,id):
 if id in STOCK:
  stock[id]=maxi(0,stock[id]-1)
  _refresh(g)
func available(g,id):
 if not ITEMS.has(id):return false
 return on_slate(g,id) and stock.get(id,1)>0
func on_slate(g,id):
 var info=ITEMS[id]
 if id in ["idli","appam"] and g.mins>=660. and g.mins<900.:return false
 return g.mins>=info[4] and g.mins<info[5]
func price(g,id):
 return 0 if id=="chaya" and int(g.flags.get("first_glass",-1))!=g.day else ITEMS[id][2]
func _row(g,id):
 var value=price(g,id)
 var r={"id":id,"label":ITEMS[id][0],"detail":ITEMS[id][1],"price":value,"enabled":available(g,id) and value<=g.cash}
 if id=="chaya" and value==0:r.free_label="On us"
 if id in STOCK:r.stock=stock[id]
 return r
func _title(g):
 if g.mins<660.:return "Breakfast   ·   5 – 11 AM"
 if g.mins<900.:return "Lunch   ·   11 AM – 3 PM"
 return "Evening tea   ·   3 – 8 PM"

func _enter(s):
 phase=s
 elapsed=0.
 speed_up=false
func _table_ready(g):
 return course.is_empty() and not g.chaya.busy and g.waiter.state=="idle" and not g.hunger.aisle_busy

func at_stall():
 return seated and table.get("stall",false)

func _stall_menu(g):
 _enter("ask")
 var rows=[]
 for id in stall.MENU:
  if not on_slate(g,id):continue
  var row=_row(g,id)
  row.erase("free_label")
  row.price=ITEMS[id][2]
  row.enabled=g.cash>=row.price
  rows.append(row)
 menu.open(g,rows,stall.NAME,"West Bazaar   ·   5 AM – 8 PM",_stall_order.bind(g))

func _stall_order(id,g):
 if id=="":
  _enter("more")
  return
 if id not in stall.MENU or not on_slate(g,id) or g.cash<ITEMS[id][2]:
  _leave(g)
  return
 var model=food.make(g,id)
 model.global_transform=Transform3D(Basis(U,table.yaw),table.plate-stall.shell.global_basis.z*.33)
 customer={"m":g.hero,"seat":table.index,"id":id,"model":model,"cost":ITEMS[id][2]}
 _enter("pour_stall")

func open_menu(g):
 sync_stock(g)
 var rows=[]
 for id in ITEMS:
  if on_slate(g,id):
   rows.append(_row(g,id))
 menu.open(g,rows,"Rajan’s chayakada",_title(g),_select.bind(g))

func _select(id,g):
 if id=="":
  if seated:
   if g.waiter.state=="asking" and not course.is_empty() and not course.get("npc",false):
    g.waiter.go_back(g)
    course={}
   _enter("more")
  else:
   inspect={}
   if locked():_enter("more")
  return
 if not available(g,id) or price(g,id)>g.cash:
  g.message("That order is unavailable.")
  if locked():_leave(g)
  return
 pending=id
 if not inspect.is_empty() and id==inspect.id:
  _take_display(g,inspect)
  inspect={}
  return
 inspect={}
 if seated and g.waiter.state=="asking" and not course.is_empty() and not course.get("npc",false):
  course.id=id
  _start_prep(g)
 else:
  if not seated:
   if is_instance_valid(booster):booster.queue_free()
   _counter(g)
  _enter("waiting")

func _menu_for_stock(g,d):
 inspect=d
 var r=_row(g,d.id)
 var all={"id":"slate","label":"Today’s menu","detail":"Order at the table" if d.inside else "Order at the counter","price":-1,"enabled":true}
 var title="Hanging bananas" if d.id=="banana" else "Snack jar"
 var label="A hand of ripe bananas" if d.id=="banana" else "Fresh from the jar"
 menu.open(g,[r,all],title,label,_display_choice.bind(g))

func _display_choice(id,g):
 if id=="slate":
  var inside=inspect.inside
  inspect={}
  if inside:
   g.message("Sit on either side of a free table to order.")
  else:open_menu(g)
  return
 _select(id,g)

func _rel(g):
 return g.cafe_layout.rot.transposed()*(g.actor.position-g.cafe_layout.center)

func prompt(g):
 if locked():return true
 if g.mode!="foot" or not g.board.is_empty():return false
 if stall.prompt(g):return true
 var q=_rel(g)
 if absf(q.x)>4.65 or q.z>5.52 or q.z< -3.:return false
 var inside=g.room_for(g.actor.position)=="CHAYA"
 if not inside and q.z<3.50:return false
 if not g.shops.is_open("CHAYA",g.mins):return false
 var nearest=.88 if inside else minf(.74,g.actor.position.distance_to(g.bicycle.position))
 target={}
 for d in g.cafe_layout.displays:
  if d.inside!=inside:continue
  var delta=d.approach-g.actor.position
  delta.y=0.
  var distance=delta.length()
  if distance<nearest:
   nearest=distance
   target=d
 if not target.is_empty() and ((inside and q.z< -1.88) or (not inside and q.x<-.68)):
  g.active="Display"
  g.prompt=("Take a banana" if target.id=="banana" else "Open "+ITEMS[target.id][0].to_lower()+" jar")+"   ·   "+("₹1" if stock[target.id]>0 else "Sold out")
  return true
 if not inside:return false
 g.active=""
 g.prompt=""
 if absf(q.x+2.287)<.72 and q.z>.79:
  g.active="Shop radio"
  g.prompt="Switch off the radio" if g.radio_playing and g.radio_shop else "Tune the radio"
 elif (q.x>2.72 and q.z<.19) or (q.x<-.72 and q.z< -2.06):
  g.active="Kitchen board"
  g.prompt="See what’s cooking" if q.x>0. else "Read the menu board"
 else:
  var place=nearest_seat(g)
  if not place.is_empty():
   g.active="Tea table"
   g.prompt="Sit at the "+["middle","window","kitchen"][place.desk]+" table"
  else:
   g.active="Dining room"
   g.prompt="Find a free bench"
 return true

func nearest_seat(g):
 # Measure to the whole plank, including both ends, instead of testing
 # a fixed rectangle. Leave the visiting diner and their tray room.
 var best={}
 var distance=1.38*1.38
 var occupied=not guest.is_empty() or not g.hunger.guest.is_empty()
 for s in g.cafe_layout.seats:
  if occupied and s.desk==1:continue
  var d=g.cafe_layout.rot.transposed()*(g.actor.position-s.pos)
  var dx=d.x-clampf(d.x,-1.14,.20)
  var score=dx*dx+d.z*d.z
  if score<distance:
   distance=score
   best=s
 return best

func interact(g):
 match g.active:
  "Bazaar tea":
   if g.shops.is_open("CHAYA",g.mins):_sit(g,stall.seat_at(g.actor.position))
  "Shop radio":
   g.radio_playing=not (g.radio_playing and g.radio_shop)
   g.radio_shop=g.radio_playing
   g.radio_time=0.
   g.message("A tune on the shop radio." if g.radio_playing else "Radio off.")
  "Tea table":
   var place=nearest_seat(g)
   if not place.is_empty():_sit(g,place)
   else:g.message("That table is occupied. Try another bench.")
  "Kitchen board":
   var list0=[]
   for id in ITEMS:
    if id in STOCK:continue
    if on_slate(g,id):list0.append(_row(g,id))
   menu.open(g,list0,"Today’s specials",_title(g),_board_choice.bind(g))
  "Dining room":
   g.message("Approach either side of a free table to sit and order.",4.2)
  "Display":
   if not course.is_empty() and course.id==target.id:g.message("Rajan is serving from that jar.")
   else:_menu_for_stock(g,target)
  _:return false
 return true

func _board_choice(id,g):
 if id=="":return
 g.message("For "+ITEMS[id][0].to_lower()+", take any free bench.",4.)

func _new_visit(g):
 g.hand_anim=0.
 g.call_gesture=0.
 g.speed=0.
 g.actor.velocity=Vector3.ZERO
 exit_pos=g.actor.position
 camera_start=true
 alternate=false
 pending=""
 g.left=0.
 _close_lid()
func _sit(g,place={}):
 _new_visit(g)
 seated=true
 table=place if not place.is_empty() else g.cafe_layout.seats[0]
 if at_stall():
  exit_pos=table.approach
  entrance=[g.actor.position]
  var local=stall.shell.to_local(g.actor.position)
  if local.z>2.38:entrance.append(table.sideApproach)
  entrance.append(table.side)
  _boost(g,maxf(0.,.315-.35*g.hero.profile.height/178.),table.seatTop,true)
  _enter("enter")
  return
 var room=g.cafe_layout
 var q=_rel(g)
 var side=room.rot.transposed()*(table.side-room.center)
 var aisle=room.rot.transposed()*(table.sideApproach-room.center)
 # Leave on the same clear side as the chosen bench. A player already
 # standing in its serving gap needn't walk the long way around.
 exit_pos=table.approach
 entrance=[g.actor.position]
 if absf(q.x-side.x)>.32:
  entrance.append(room.center+room.rot*Vector3(q.x,.34,aisle.z))
  entrance.append(table.sideApproach)
 entrance.append(table.side)
 _boost(g,maxf(0.,.315-.35*g.hero.profile.height/178.),table.seatTop,true)
 _enter("enter")
func _counter(g):
 table=g.cafe_layout.seats[0]
 var value=pending
 var first=exit_pos if locked() else g.actor.position
 _new_visit(g)
 exit_pos=first
 pending=value
 seated=false
 var stand=g.cafe_layout.center+g.cafe_layout.rot*Vector3(-.14,0.,3.39+minf(.50,.735*g.hero.profile.height/178.))
 stand.y=g.surface_height(stand.x,stand.z)
 _boost(g,maxf(0.,counter_point(g).y-stand.y-1.06*g.hero.profile.height/178.),stand,false)
 g.actor.position=stand
 g.hero.root.position=stand+U*stool
 g.hero.root.rotation.y=table.yaw
 g.pos=stand
 _enter("waiting")
func counter_point(g):
 return g.cafe_layout.center+g.cafe_layout.rot*Vector3(-.14,1.201,3.39)
func _boost(g,height,p,seat):
 stool=height if height>.02 else 0.
 if stool==0.:return
 var b=Craft.new()
 var wood=Color("90542f")
 var w=.32 if seat else .40
 b.box(U*(stool-.015),Vector3(w,.03,w),wood)
 for i in [-1,1]:
  for j in [-1,1]:b.box(Vector3(i*(w*.5-.03),stool*.5,j*(w*.5-.03)),Vector3(.045,stool,.045),wood.darkened(.2))
 booster=b.flush(g,p)
func _take_display(g,d):
 table=g.cafe_layout.seats[0]
 _new_visit(g)
 pending=d.id
 chosen_shelf=d
 var q=g.cafe_layout.rot
 var above=d.approach
 above.y=g.cafe_layout.center.y+(.34 if d.inside else 0.)
 if d.inside:above-=q.z*maxf(0.,.515-.725*g.hero.profile.height/178.)
 else:above-=q.z*minf(.185,maxf(0.,.73-.83*g.hero.profile.height/178.))
 var edge=d.approach-q.z*(.515 if d.inside else .435)
 edge.y=g.cafe_layout.center.y+1.205
 var size0=g.hero.profile.height/178.
 _boost(g,maxf(0.,edge.y-above.y-minf(1.06*size0,1.43*size0-.31)),above,false)
 g.actor.position=above
 g.pos=above
 g.hero.root.position=above+U*stool
 g.hero.root.rotation.y=table.yaw
 var model=food.make(g,d.id)
 model.global_transform=Transform3D(q,edge)
 model.hide()
 customer={"m":g.hero,"seat":SHELF,"id":d.id,"model":model,"cost":price(g,d.id)}
 _enter("display")
func _close_lid():
 pickup.reset()
 chosen_shelf={}

func _free_order(g,order):
 if order.is_empty():return
 var n=order.get("model",null)
 if is_instance_valid(n):
  n.hide()
  n.queue_free()
 if order==course:
  g.waiter.kitchen.finish()
  if course.get("stage","")=="pull":g.chaya.cancel(g)
  g.waiter.go_back(g)
  course={}

func _leave(g):
 if menu.active:menu.close()
 diner.cancel()
 if not course.is_empty() and not course.get("npc",false):_free_order(g,course)
 _free_order(g,customer)
 customer={}
 _close_lid()
 _refresh(g)
 if is_instance_valid(booster):booster.queue_free()
 booster=null
 stool=0.
 g.hero.holding_cup=false
 g.hero.root.show()
 g.actor.position=exit_pos
 g.pos=exit_pos
 g.actor.velocity=Vector3.ZERO
 g.hero.root.position=exit_pos
 g.hero.grounded=[null,null]
 g.hero.root.rotation.y=table.yaw
 g.pose(g.hero,.016,0.)
 g.finish_clothes(g.hero)
 g.yaw=table.yaw
 g.pitch=.17
 seated=false
 pending=""
 _enter("")
 g.update_prompt()
 g.update_camera(1.)
 g.save_game()

# Tables can turn over independently. Reserve the same narrow aisle
# for one arrival at a time and give an outstanding player order priority.
func can_share():
 return not locked() or at_stall() or (seated and table.desk!=1 and phase in ["served","eat","more"])

func request_npc(g,m,id):
 if not can_share() or not guest.is_empty() or not _table_ready(g) or not available(g,id):return false
 if id in STOCK and stock[id]<=1 and customer.get("id","")==id and phase in ["served","eat"]:return false
 if not g.waiter.call_table(g,1):return false
 guest={"m":m,"npc":true,"seat":1,"id":id,"cost":0,"model":null,"stage":"call"}
 course=guest
 return true

func cancel_npc(g,m):
 if not npc_busy(m):return
 visitor.cancel()
 _free_order(g,guest)
 guest={}

func _start_prep(g):
 var id=course.id
 if id=="chaya":
  if g.waiter.state=="asking":g.waiter.go_back(g)
  course.stage="boil"
 elif id in STOCK or id in ["water","kattan"]:
  if g.waiter.state=="asking":g.waiter.go_back(g)
  course.stage="counter"
 else:
  g.waiter.prepare(g,id)
  course.stage="cook"
 if not course.get("npc",false):_enter("service")

func _send(g):
 var id=course.id
 var model=course.get("model")
 if not is_instance_valid(model):model=food.make(g,id)
 g.waiter.kitchen.finish()
 model.hide()
 course.model=model
 if course.seat==COUNTER:g.waiter.counter(g,model,counter_point(g))
 else:g.waiter.serve(g,course.seat,model)
 course.stage="deliver"

func _service(g,dt):
 var waiter=g.waiter
 if course.is_empty():return
 if course.get("npc",false) and (not course.m.root.visible or not g.cast[1].root.visible):
  cancel_npc(g,course.m)
  return
 match course.stage:
  "call":
   if waiter.state=="asking" and waiter.elapsed>=.54:
    if course.get("npc",false):_start_prep(g)
    else:
     _enter("ask")
     course.stage="choice"
     open_menu(g)
  "boil":
   if waiter.state=="idle" and not g.chaya.busy:
    if g.chaya.begin(g,not course.get("npc",false)):course.stage="pull"
  "pull":
   if not g.chaya.busy:
    g.chaya.cancel(g)
    _send(g)
  "counter":
   if waiter.state=="idle":
    if course.id in STOCK:
     if waiter.select_display(g,course.id):course.stage="fetch"
    else:_send(g)
  "fetch":
   if waiter.state=="stock":_send(g)
  "cook":
   if waiter.state!="kitchen":return
   if waiter.kitchen.recipes.has(course.id):
    if not waiter.kitchen.active:
     course.model=food.make(g,course.id)
     waiter.kitchen.begin(g,course.id,course.model)
     if not course.get("npc",false):
      speed_up=false
      elapsed=0.
    elif waiter.kitchen.done():_send(g)
   elif waiter.elapsed>1.86:_send(g)
  "deliver":
   if waiter.state=="arrived":
    if course.id in ["banana","pazhampori"]:course.model.rotate_y(PI)
    if course.get("npc",false):
     sell(g,course.id)
     g.hunger.eating(course.m)
     visitor.begin(g,course.m,course.model,course.id,true)
    else:
     customer=course
     customer.cost=price(g,course.id)
     _enter("served")
    course={}
    waiter.go_back(g)

func watching(g):
 return phase=="service" and course.get("stage")=="cook" and not course.get("npc",false) and g.waiter.kitchen.active

func _drink_or_eat(g):
 if phase!="served" or customer.is_empty():return
 var id=customer.id
 var cost=customer.cost
 if cost>g.cash or stock.get(id,1)<=0:
  _leave(g)
  g.message("Rajan couldn’t complete that order. You weren’t charged.")
  return
 if not diner.begin(g,g.hero,customer.model,id,seated):return
 # Stock, payment and the energy reward commit together after the last
 # swallow. A cancelled dinner or an interruption cannot lose a rupee.
 _enter("eat")

func _complete(g):
 var id=customer.id
 sell(g,id)
 if id=="chaya" and not at_stall():g.flags.first_glass=g.day
 g.cash-=customer.cost
 g.stamina=minf(g.stamina+ITEMS[id][3],100.)
 _enter("more")
 g.save_game()

func handle(g,e):
 if menu.active:return menu.handle(g,e)
 if not locked():return false
 if not (e is InputEventKey and e.pressed and not e.echo):return true
 if e.keycode==KEY_ESCAPE:
  if seated and phase in ["served","eat","more","waiting","service"]:
   diner.cancel()
   if not course.is_empty() and not course.get("npc",false):_free_order(g,course)
   _free_order(g,customer)
   customer={}
   _enter("rise")
  else:_leave(g)
  return true
 if watching(g) and e.keycode in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER]:
  _send(g)
  speed_up=false
  _draw_status(g)
  return true
 if e.keycode==KEY_V:
  alternate=not alternate
  return true
 if e.keycode==KEY_SPACE and phase in ["waiting","service"]:
  speed_up=not speed_up
  return true
 if e.keycode not in [KEY_ENTER,KEY_E,KEY_SPACE,KEY_KP_ENTER]:return true
 match phase:
  "served":_drink_or_eat(g)
  "more":
   if customer.get("seat",COUNTER)==SHELF:
    _leave(g)
    return true
   _free_order(g,customer)
   customer={}
   pending=""
   if at_stall():_stall_menu(g)
   elif seated:_enter("waiting")
   else:open_menu(g)
 return true

func _display_tick(g):
 var d=chosen_shelf
 var end=d.approach-g.cafe_layout.rot.z*(.515 if d.inside else .435)
 end.y=g.cafe_layout.center.y+1.205
 end+=g.cafe_layout.rot.x*(.16 if d.inside else .13)
 if pickup.animate(g,d,customer.model,end,elapsed):
  _close_lid()
  # Reserve the visible serving without committing stock or the price.
  food.set_stock(d.node,stock[d.id]-1)
  _enter("served")

func _draw_status(g):
 var cancel="Esc   Leave"
 var pace="Space   Normal speed" if speed_up else "Space   Hurry"
 hint=pace+"       "+cancel
 match phase:
  "enter","lower","rise":
   headline="Getting up" if phase=="rise" else "Taking a seat"
   hint=cancel
  "waiting":headline="Rajan is finishing another order" if not course.is_empty() and course.get("npc",false) else "Waiting for Rajan"
  "ask":headline="What would you like?"
  "pour_stall":headline="Balan serves "+ITEMS[customer.id][0].to_lower()
  "display":
   headline="Taking a banana" if pending=="banana" else "Opening the jar"
   hint=cancel
  "service":
   headline=g.waiter.describe().current
   if watching(g):
    headline=g.waiter.kitchen.caption
    hint="Space   Skip cooking       Esc   Cancel order"
   elif g.waiter.state=="approach":headline="Rajan is coming to take your order"
   elif g.waiter.state=="asking":headline="What would you like?"
   elif g.waiter.state in ["kitchen","prep_walk"]:headline="Preparing "+ITEMS[pending][0].to_lower()
   elif g.waiter.state in ["carry","placing","picking"]:headline="Rajan brings your "+ITEMS[pending][0].to_lower()
   elif pending=="chaya":headline="Rajan heads back to the kettle"
  "served":
   var id=customer.id
   var price_tag="₹%d"%customer.cost if customer.cost else ("On the house" if id=="chaya" else "Free")
   headline=ITEMS[id][0]+"   ·   "+price_tag
   if price_tag!="Free" and customer.cost>g.cash:
    hint="Esc   Leave the glass   ·   You need ₹1 to drink"
    return
   hint=("E   Pick up and drink" if id in Food.SIP else "E   Start eating")+"      V   View      "+cancel
  "eat":
   headline=diner.phase_label()
   var amount="%d ml left"%roundi(150.*diner.fraction) if customer.id in Food.SIP else ITEMS[customer.id][0]
   hint=amount+"      V   View      "+cancel
  "more":
   headline="Anything else?" if customer.is_empty() else "Thank you    ·    ₹%d left"%g.cash
   hint="E   Finish      Esc   Leave" if customer.get("seat",COUNTER)==SHELF else "E   Order again      Esc   "+("Stand up" if seated else "Leave")

func tick(g,dt):
 stall.tick(g,dt)
 sync_stock(g)
 g.waiter.kitchen.ambient(g,dt)
 if not guest.is_empty() and visitor.active:
  visitor.tick(g,dt)
  if not visitor.active:
   var done=guest
   guest={}
   _free_order(g,done)
   g.hunger.served(g,done.m,done.id)
 if not g.shops.is_open("CHAYA",g.mins):
  if not guest.is_empty():cancel_npc(g,guest.m)
  if locked() and phase not in ["served","eat","more"]:
   var who="Balan" if at_stall() else "Rajan"
   _leave(g)
   g.message(who+" closed for the night. No charge.")
  if phase=="more":_leave(g)
  if locked() and phase=="eat":
   diner.tick(g,dt)
   if not diner.active:_complete(g)
  if locked():_draw_status(g)
  return
 if locked():elapsed+=dt
 _service(g,dt)
 if not locked():return
 if phase=="lower" and elapsed>=.90:
  if at_stall():_stall_menu(g)
  else:_enter("waiting")
 if phase=="pour_stall" and elapsed>=1.5:
  customer.model.global_position=table.plate
  g.contacts.emit(g,"glass",table.plate,-14.)
  _enter("served")
 if phase=="rise" and elapsed>=.90:
  _leave(g)
  return
 if phase=="waiting" and _table_ready(g):
  course={"m":g.hero,"id":pending,"seat":table.index if seated else COUNTER,"model":null,"stage":"call"}
  if pending=="" and seated:
   if g.waiter.call_table(g,table.index):_enter("service")
   else:course={}
  elif pending!="":
   if available(g,pending):_start_prep(g)
   else:
    _leave(g)
    g.message("That special has finished for today.")
    return
  else:course={}
 elif phase=="display":_display_tick(g)
 elif phase=="eat":
  diner.tick(g,dt)
  if not diner.active:_complete(g)
 if phase in ["service","waiting"] and elapsed>55. and not watching(g):
  _leave(g)
  g.message("The aisle is blocked. Your order has been cancelled without charge.")
  return
 _draw_status(g)

func pose(g,dt):
 if not locked():return
 var m=g.hero
 g.carry.hide()
 m.root.visible=true
 if phase=="enter":
  var p=m.root.global_position
  if not entrance.is_empty():
   var goal=entrance[0]
   var dir=goal-p
   var step=p.move_toward(goal,dt*1.62)
   if dir.length()>.01:
    var face=atan2(-dir.x,-dir.z) if entrance.size()>1 else table.yaw
    m.root.rotation.y=rotate_toward(m.root.rotation.y,face,dt*8.)
   m.root.position=step
   g.actor.position=step
   g.pos=step
   g.pose(m,dt,step.distance_to(p)/maxf(.001,dt))
   if step.distance_to(goal)<.008:entrance.pop_front()
   if not entrance.is_empty():return
   _enter("lower")
 if seated:
  var t=clampf(elapsed/.90,0.,1.)
  var lower=smoothstep(0.,1.,t) if phase=="lower" else (1.-smoothstep(0.,1.,t) if phase=="rise" else 1.)
  var scale0=m.root.scale.x
  var place=table.side.lerp(table.pos,lower)
  g.actor.position=place
  g.pos=place
  var bench=table.seatTop.y-table.pos.y+stool
  m.root.position=place+U*bench*lower
  m.root.rotation.y=table.yaw
  g.pose(m,dt,0.,2)
  if lower<1.:
   var hip=m.root.to_global(U*lerpf(.758,.101,lower))
   preload("res://action_pose.gd").sit(g,m,lower,hip,phase=="rise",true)
   # Keep the bench's own footwell and plate targets. Fade to the dining
   # pose before any cup or utensil is allowed to reach the mouth.
   for i in 2:
    var ankle=place+m.root.global_basis*Vector3((2*i-1)*.099,.061,-.343*lower)
    ankle.y+=lower*maxf(0.,bench-.342*scale0)
    g.plant(m,i,ankle,-m.root.global_basis.z)
  Dining.rest_table(g,m,table.plate)
 else:
  m.root.position=g.actor.position+U*stool
  m.root.rotation.y=table.yaw

var alternate=false
func camera(g,dt):
 if not locked() or g.chaya.active:return
 if watching(g):
  g.waiter.kitchen.shot(g.cam)
  camera_start=true
  return
 var m=g.hero
 m.root.show()
 var layout=g.cafe_layout
 var r=layout.rot
 var face=m.head.global_position+U*.095*m.root.scale.x
 var goal=face
 var from=Vector3.ZERO
 var where=m.root.global_position
 var meal=phase in ["served","eat","more","display"]
 if at_stall():
  var near=stall.shell.global_basis
  var side=1. if table.index==0 else -1.
  from=table.pos+near*Vector3(side*(1.44 if alternate else 1.07),1.43,-.74)
  goal=face.lerp(table.plate+U*.14,.48) if meal else table.pos+U*1.08-near.z*.40
 elif seated:
  # Frame the face and plate from across the table on either bench.
  if table.back:r=Basis(U,table.yaw)
  if phase in ["enter","lower","rise"]:
   from=table.pos+r*Vector3(-1.31,1.66,-1.32)
   goal=table.pos+r*Vector3(.43,1.,.17)
  elif not meal and not alternate:
   from=table.pos+r*Vector3(-1.10,1.52,-1.68)
   var host=g.cast[1].root.global_position
   var on_route=phase=="service" and g.waiter.state in ["approach","return","prep_walk","kitchen","carry","picking","placing","asking"]
   goal=face.lerp(host+U*1.24,.68) if on_route else face.lerp(table.serve+U*1.42,.48)
  else:
   var angle=Vector3(.81,1.46,-1.22) if alternate else Vector3(-.77,1.47,-1.22)
   from=table.pos+r*angle
   goal=face.lerp(table.plate+U*.09,.43)
  var local=layout.rot.transposed()*(from-layout.center)
  local.x=clampf(local.x,-3.78,3.31)
  local.z=clampf(local.z,-2.18,1.11)
  from=layout.center+layout.rot*local
 else:
  var pos0=r.transposed()*(where-layout.center)
  var in_room=g.room_for(where)=="CHAYA"
  var side=1. if pos0.x<-.61 else -1.
  # Look diagonally over the counter. Shooting through the hanging fruit
  # or a row of jars hides the wrist and makes a full jar look empty.
  if in_room and pos0.x>1.75:side=1.
  if alternate:side=-side
  if in_room:
   from=layout.center+r*Vector3(clampf(pos0.x+side*1.08,-3.78,3.30),1.97,-2.37)
  else:
   from=layout.center+r*Vector3(clampf(pos0.x+side*1.13,-3.93,2.5),1.82,3.23)
  var plate=where+U*(layout.center.y+1.26-where.y)-r.z*.4
  goal=face.lerp(plate,.48)
  if phase=="display":
   var display_focus=chosen_shelf.node.global_position+U*(-.45 if chosen_shelf.id=="banana" else .22)
   goal=goal.lerp(display_focus,.53)
 # Once seated, a short damped pan keeps the hand, mouth and plate in shot.
 if camera_start or lens.distance_to(from)>2.1:
  lens=from
  gaze=goal
  camera_start=false
 lens=lens.lerp(from,1.-exp(-dt*6.))
 gaze=gaze.lerp(goal,1.-exp(-dt*8.))
 g.cam.global_position=lens
 g.cam.look_at(gaze,U)
