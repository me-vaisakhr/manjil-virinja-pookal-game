extends RefCounted
const Motion=preload("res://sand_motion.gd")
const Shift=preload("res://sand_shift.gd")
const ROLES=["Sand collector","Sand collector","Unloader","Unloader","Site foreman"]
const RATES=[3,3,2,2,1,4]
const STATES=["idle","loading","outbound","unloading","pay","returning"]
const X=Vector3.RIGHT
const Z=Vector3.BACK
const PAN_WAGE=2
var truck=preload("res://sand_truck.gd").new()
var sites=preload("res://sand_sites.gd").new()
var shift=Shift.new()
var crew=[]
var stage="idle"
var elapsed=0.
var completed=0
var paid=0
var wallets=[0,0,0,0,0,0]
var provisions=0
var previous_provisions=0
var supper_day=0
var heap=0.
var stock=0
var gathering=-1.
var clock=0.
var relief=-1
var due=0
var owed=0
var action=""
var seconds=0.
var start=Vector3.ZERO
var player={}
var turn_rate=-1
var tipped=false

func setup(g):
 truck.setup(g)
 sites.setup(g,truck)
 shift.setup(g,sites)
 # Reassign one working adult from each of five different nearby homes.
 # Do this before households survey routes so no duplicate actors spawn.
 var pool=g.households.families.slice(1)
 for i in ROLES.size():
  var at=shift.rest[i]
  var nearest=0
  for j in range(1,pool.size()):
   if at.distance_squared_to(pool[j].frame.origin)<at.distance_squared_to(pool[nearest].frame.origin):nearest=j
  var h=pool.pop_at(nearest)
  var a=h.family[1]
  a.sand_role=i
  # Approach the rear of the parked lorry in separate lanes. The
  # foreman reaches the desk around the bonnet instead of the tail.
  var yard=sites.river if i<2 else sites.site
  var z=yard.z+[-4.31,-3.76,5.32,4.77,-4.29][i]
  var verge=g.road(z)+(3.18 if i<2 else -3.18)
  var path=[Vector2(verge,z),Vector2(at.x,z),Vector2(at.x,at.z)]
  a.sand_dest=[path,sites.PICKUP_NAME if i<2 else sites.SITE_NAME,ROLES[i],Vector2.RIGHT if i==4 else Vector2.LEFT]
  crew.append(a)

func working(g):
 return g.day%7!=0 and (g.mins>=480. and g.mins<750. or g.mins>=790. and g.mins<1050.)

func _time_left(g):
 return ((750. if g.mins<750. else 1050.)-g.mins)/(g.atmosphere.STEP*g.atmosphere.RATES[g.atmosphere.rate])

func _enter(next):
 stage=next
 elapsed=0.
 sites.ladder.visible=next=="unloading"

func _cargo(g,n):
 if truck.car.course!=n:truck.set_load(g,n)

func _account(g,i):
 return g.households.families[crew[i].family]

func _credit(g,i):
 if (paid & (1<<i))!=0:return
 paid|=1<<i
 if i<crew.size():
  var b=g.households.budget.pay_sand(_account(g,i),g.day,g.mins,RATES[i],completed+1)
  wallets[i]=b.sand_cash
 else:
  # Sukumaran has a vehicle job, not one of the five household slots.
  wallets[i]+=RATES[i]

func _settle(g):
 # The foreman sends the landing crew's share back with the driver.
 for i in [0,1,4,5]:_credit(g,i)
 completed+=1
 truck.car.duty.done=completed
 owed+=due
 due=0
 truck.depart()
 _enter("returning")
 if owed>0:g.message("Sand delivered. Collect Rs %d from the site foreman."%owed,5.)
 g.save_game()

func _housekeeping(g):
 # The notebook is a view over the same wages the families spend.
 # Review missed shopping trips after a time skip as well.
 var evening=g.day if g.mins>=1167. else g.day-1
 if supper_day>=evening:return
 supper_day=evening
 provisions=previous_provisions
 for i in crew.size():
  var b=g.households.budget.review(_account(g,i),g.day,g.mins)
  wallets[i]=b.sand_cash
  provisions+=b.sand_spent

# Production at the landing continues during haulage. Only an actual
# deposit adds stock, and each full pan removes one measure before the
# carrier sets off. A relief worker substitutes for one of the ten pans.
func _stock(g,count):
 if count==stock:return
 stock=count
 sites.stockpile(g,stock)

func _yards(g,dt,open):
 var left=_time_left(g) if open else 0.
 var load_now=stage in ["idle","returning"] and truck.stop=="river" and left>shift.loading_time+3.
 var unload_now=stage=="outbound" and truck.stop=="site" and left>shift.unload_time+2.*Shift.PAY_SLOT
 var start=stock==0 and stage!="loading" and left>shift.gather_time+2.
 if gathering<0. and start and shift.clear_yard(0):gathering=0.
 if gathering>=0. and open:
  gathering+=dt
  var n=shift.deposits(gathering)
  if n>stock:g.contacts.emit(g,"sand",sites.dump[(n-1)%2],-11.)
  _stock(g,n)
  if gathering>=shift.gather_time:
   gathering=-1.
   if stage=="idle":elapsed=0.
 shift.advance(dt,0,left>6. and gathering<0. and not start and stage!="loading" and not load_now)
 shift.advance(dt,1,left>6. and stage not in ["unloading","pay"] and not unload_now)

func _player_clock(g):
 if turn_rate<0:
  turn_rate=g.atmosphere.rate
  g.atmosphere.rate=0

func tick(g,dt):
 clock+=dt
 _housekeeping(g)
 var open=working(g)
 _yards(g,dt,open)
 if not open and action!="":cancel(g)
 if action=="queue":
  if g.mode!="foot" or not g.board.is_empty() or g.actor.position.distance_to(sites.registration)>1.85:
   cancel(g)
  elif elapsed+dt>=relief*shift.cycle:
   action="load"
   _player_clock(g)
   start=g.actor.position
 # Let vehicles already on the road finish their leg, even during a
 # break. A delayed arrival cannot create a second load or a payment.
 if stage=="outbound":
  if truck.stop=="site" and shift.clear_yard(1) and open and _time_left(g)>shift.unload_time+2.*Shift.PAY_SLOT:_enter("unloading")
 elif stage=="returning":
  if truck.stop=="river" and shift.clear_yard(0):_enter("idle")
 elif open:
  elapsed+=dt
  match stage:
   "idle":
    if elapsed>=2. and _ready(g):
     paid=0
     _enter("loading")
   "loading":
    # Five batches of paired headloads represent a full lorry. The
    # visible load changes only on a completed pour, never on pickup.
    _stock(g,Shift.CAPACITY-shift.pickups(elapsed))
    var n=shift.tips(elapsed)
    if n>shift.tips(elapsed-dt):g.contacts.emit(g,"sand",sites.tip[(n-1)%2],-10.)
    _cargo(g,n/2)
    if elapsed>=shift.loading_time and truck.depart():_enter("outbound")
   "unloading":
    var n=shift.shovels(elapsed)
    if n>shift.shovels(elapsed-dt):g.contacts.emit(g,"sand",sites.pile,-12.)
    _cargo(g,5-n/4)
    heap=n/float(Shift.STROKES*2)
    if elapsed>=shift.unload_time:_enter("pay")
   "pay":
    for i in 2:
     if elapsed>=Shift.PAY_SLOT*(i+.5)+Shift.HANDOFF*.15:_credit(g,2+i)
    if elapsed>=Shift.PAY_SLOT*2.:_settle(g)
  # Masons use the pile before the following delivery.
  if stage=="loading":heap=move_toward(heap,0.,dt/shift.loading_time)
 # Avoid rescaling a distant collision mesh every rendering frame.
 if heap==0. or heap==1. or absf(sites.amount-heap)>=.01:
  if sites.amount!=heap:sites.update(g,heap)
 if busy():_player_step(g,dt)

func locate(g,a):
 var i=a.sand_role
 var watch=sites.river if i<2 else sites.site
 var point=shift.rest[i]
 shift._mark(a,point,atan2(point.x-watch.x,point.z-watch.z))
 if i<2 and gathering>=0.:shift.gather(g,a,i,gathering)
 elif i<2 and stage=="loading":shift.loading(g,a,i,elapsed,relief)
 elif i<4 and shift.positions[i].walk>0.:shift.prepare(g,a,i)
 if i in [2,3] and stage=="unloading":
  # Follow the falling surface underfoot rather than dropping a whole
  # freight level in one frame.
  var level=1.-smoothstep(10.,shift.step_off,elapsed)
  shift.unloading(g,a,i-2,elapsed,level)
 if i>=2 and stage=="pay":shift.pay(g,a,i,elapsed)
 if i==4:
  if a.sand_action!="pay":a.yaw=-PI*.5
  if action=="collect":shift._mark(a,sites.foreman,-PI*.5,"pay",_exchange())
  elif a.sand_action=="wait":shift._mark(a,sites.foreman,PI*.5,"record",fmod(clock,4.)/4.)
 elif a.sand_action=="wait" and a.world.distance_squared_to(point)<.001:
  # Use a short stagger at the ramp to clear loose stones. Never
  # bend down on a ladder, in the bed, or in the path of the next pan.
  shift._mark(a,point,a.yaw,"sort",fmod(clock+i,3.2)/3.2)

func animate(g,a):
 var h=a.m
 h.root.position=a.world
 h.root.rotation=Vector3(0.,a.yaw,0.)
 if a.sand_action=="dump":h.sand_heap=.56*pow(mini(Shift.ROUNDS,stock/2+1)/float(Shift.ROUNDS),1./3.)
 if a.sand_action=="dredge" and not g.swimming.wet:
  var water_beat=floori(2.*a.sand_t)
  if a.get("splash",-1)!=water_beat and fmod(2.*a.sand_t,1.)>.2:
   a.splash=water_beat
   var p=a.world+X*.67
   g.water_mat.set_shader_parameter("blade_in" if a.sand_role==0 else "blade_out",Vector3(p.x,p.z,g.water_clock))
   g.contacts.emit(g,"splash",p,-16.)
 else:a.erase("splash")
 Motion.pose(g,h,a.sand_action,a.sand_t,clock)

func busy():
 return action in ["load","collect"]

func _round():
 return maxi(0,ceili(elapsed/shift.cycle)) if stage=="loading" else 0

func _ready(g):
 return stock==Shift.CAPACITY and gathering<0. and shift.clear_yard(0) and _time_left(g)>shift.loading_time+3.

func _available(g):
 if not working(g) or due>0 or owed>0 or relief>=0:return false
 if stage=="idle":return _ready(g)
 return stage=="loading" and _round()<Shift.ROUNDS and _time_left(g)>shift.loading_time-elapsed+2.

func prompt(g):
 if g.mode!="foot" or g.in_house or g.cafe.locked() or not g.paddy.action.is_empty() or g.groves.busy() or g.groves.holding:return false
 if g.actor.position.distance_to(sites.registration)<1.85:
  if action!="queue" and g.actor.position.distance_to(sites.registration)>.85 and g.households.greeting(g,false,1.22):return true
  if action=="queue":g.prompt="Cancel turn  ·  starts in %ds"%ceili(relief*shift.cycle-elapsed)
  elif gathering>=0.:g.prompt="Sand deliveries  ·  %d/%d pans ashore"%[stock,Shift.CAPACITY]
  else:g.prompt="Take a loading turn  ·  Rs %d"%PAN_WAGE if _available(g) else "Sand deliveries"
 elif g.actor.position.distance_to(sites.foreman)<1.85 and owed>0 and working(g) and stage!="pay":
  g.prompt="Collect sand wages  ·  Rs %d"%owed
 else:return false
 g.active="Sand"
 return true

func use(g):
 if busy() or not prompt(g):return
 if action=="queue":
  cancel(g)
  return
 start=g.actor.position
 seconds=0.
 if start.distance_to(sites.foreman)<1.85:
  action="collect"
  _player_clock(g)
  return
 if not _available(g):
  notebook(g)
  return
 if stage=="idle":
  paid=0
  _enter("loading")
 relief=_round()
 tipped=false
 action="queue" if elapsed<relief*shift.cycle else "load"
 if action=="queue":g.message("Stay by the landing for your turn. Walk away to cancel.",4.)
 else:
  _player_clock(g)
  g.message("Take a pan up the plank. Collect your pay after delivery.",4.)

func _exchange():
 return clampf((seconds-1.4)/Shift.HANDOFF,0.,1.)

func _player_step(g,dt):
 seconds+=dt
 if action=="load":
  var t=elapsed-shift.approach-relief*shift.cycle
  var spot=sites.dig[0]+Z*1.18
  var lane=sites.river+X*4.1+Z*1.03
  if t<0.:
   shift.walk_path(g,player,[start,lane,spot],(t+shift.approach)/shift.approach)
   if t< -shift.approach:shift._mark(player,start,g.hero.root.rotation.y)
  elif t<1.:shift._walk(g,player,spot,sites.dig[0],t)
  elif t<shift.cycle-1.:
   var local=(t-1.)*shift.cycle/(shift.cycle-2.)
   shift.pan(g,player,0,local)
   if not tipped and local>=Shift.DIG+Shift.LIFT+shift.haul+.73*Shift.TIP:
    due=PAN_WAGE
    tipped=true
  elif t<shift.cycle:shift._walk(g,player,sites.dig[0],spot,t-shift.cycle+1.)
  elif t<shift.cycle-1.+shift.approach:
   shift.walk_path(g,player,[spot,lane,start],(t-shift.cycle)/(shift.approach-1.))
  else:
   cancel(g)
   g.finished("Pan loaded. Follow the lorry to the building site for pay.")
   return
 else:
  var hand=sites.foreman+X*1.04
  if seconds<1.4:shift.collect(g,player,start,seconds/1.4)
  elif _exchange()<1.:shift._mark(player,hand,PI*.5,"receive",_exchange())
  else:
   var wage=owed
   owed=0
   g.cash+=wage
   cancel(g)
   g.finished("Sand wages received   ·   +Rs %d"%wage)
   return
 g.actor.position=player.world
 g.pos=player.world
 player.m=g.hero
 animate(g,player)

func cancel(g):
 if turn_rate>=0:
  g.atmosphere.rate=turn_rate
  turn_rate=-1
 if action=="":return
 if action=="queue":
  relief=-1
  action=""
  return
 if action=="load":
  g.actor.position=start
  g.hero.root.position=start
  g.pos=start
  relief=-1
 action=""
 player.clear()
 Motion.clear(g.hero)

func goal(g):
 if g.mode!="foot" or g.in_house or (not busy() and due==0 and owed==0):return false
 g.task="RIVER SAND   ·   Rs %d"%PAN_WAGE
 g.goal_pos=sites.foreman
 if busy():
  g.goal_pos=g.pos
  g.objective=player.get("sand_label","Joining the crew")
 elif owed>0:g.objective="Collect your wages" if working(g) else "See the foreman after 8 am"
 else:g.objective="Follow the load to the site"
 return true

func status(g):
 if not working(g):return "Lunch until 1:10 pm" if g.day%7!=0 and g.mins>=750. and g.mins<790. else "Closed  ·  Mon–Sat, 8 am to 5:30 pm"
 if gathering>=0. and stage=="idle":return "Gathering sand from the riverbed"
 match stage:
  "loading":return "Loading at the river  ·  %d/5 batches"%truck.car.course
  "outbound":return "Sukumaran is delivering sand" if truck.stop=="road" else "Parked at the site"
  "unloading":return "Unloading  ·  %d%% delivered"%roundi(100.*heap)
  "pay":return "The foreman is paying the crew"
  "returning":return "Sukumaran is returning to the river"
 return "Waiting for the next load"

func notebook(g):
 var note=status(g)+"  ·  %d/%d pans ashore"%[stock,Shift.CAPACITY]+"\n%d loads delivered  ·  Rs %d spent on provisions"%[completed,provisions]
 if owed>0:note+="\nCollect Rs %d from the site foreman."%owed
 elif due>0:note+="\nYour Rs %d is due on delivery."%due
 else:note+="\nHelp load a pan for Rs %d. Get paid at the site."%PAN_WAGE
 var rows=[["Go to the river landing",g.stalls.pin.bind(g,sites.registration,sites.PICKUP_NAME)],
  ["Go to the building site",g.stalls.pin.bind(g,sites.foreman,sites.SITE_NAME)],
  ["Track Sukumaran’s lorry",g.stalls.pin.bind(g,truck.car.body,"Sand lorry")],
  ["Close",g.stay]]
 g.menu("Sand deliveries\n"+note,rows)

func line(a):
 var i=a.sand_role
 if a.task=="Working":
  if i==4:return "I check the load first. Then I pay the crew."
  if i<2:
   if gathering>=0.:return "We bring it up from the riverbed. %d pans on the bank so far."%stock
   if stage=="loading":return "Fill the pan from the mound, then take it up the plank."
   if a.sand_action=="screen":return "The fine sand falls through. See the stones left behind?"
   return "I’m clearing stones while we wait for Sukumaran."
  if a.sand_action=="level":return "I’m levelling this patch before the next load arrives."
  return "We shovel it clear of the wheels. The masons need it for mortar."
 return ""

func snapshot():
 return {"stage":stage,"stock":stock,"gathering":gathering,"prep":shift.positions.duplicate(true),"elapsed":elapsed,"completed":completed,"wallets":wallets.duplicate(),
  "provisions":provisions,"legacy":previous_provisions,"supper":supper_day,"paid":paid,"due":due,"owed":owed,"heap":heap,"truck":truck.save_data()}

func restore(g,data):
 cancel(g)
 if not data is Dictionary or data.get("stage","") not in STATES:return
 var freight=data.get("truck")
 if not freight is Dictionary:return
 stage=data.stage
 elapsed=maxf(0.,float(data.get("elapsed",0.)))
 completed=maxi(0,int(data.get("completed",0)))
 provisions=maxi(0,int(data.get("provisions",0)))
 previous_provisions=maxi(0,int(data.get("legacy",provisions)))
 supper_day=maxi(0,int(data.get("supper",0)))
 paid=clampi(int(data.get("paid",0)),0,63)
 due=clampi(int(data.get("due",0)),0,PAN_WAGE)
 owed=clampi(int(data.get("owed",0)),0,PAN_WAGE)
 heap=clampf(float(data.get("heap",0.)),0.,1.)
 var saved=data.get("wallets",[])
 if saved is Array and saved.size()==wallets.size():
  for i in wallets.size():wallets[i]=maxi(0,int(saved[i]))
  # Only old saves lack a household account for already received wages.
  if not data.has("legacy"):
   for i in crew.size():
    var order=completed+1 if stage=="pay" and paid&(1<<i) else completed
    g.households.budget.pay_sand(_account(g,i),g.day,g.mins,wallets[i],order)
 # Old loading saves used a longer walk from the waterline. Preserve
 # their payload without crediting a second batch or a second wage.
 if stage=="loading" and not data.has("stock"):
  var batches=clampi(int(freight.get("level",0)),0,5)
  elapsed=shift.approach+batches*shift.cycle
 gathering=-1. if stage=="loading" else clampf(float(data.get("gathering",-1.)),-1.,shift.gather_time)
 stock=clampi(int(data.get("stock",0)),0,Shift.CAPACITY)
 if gathering>=0.:stock=shift.deposits(gathering)
 elif stage=="loading":stock=Shift.CAPACITY-shift.pickups(elapsed)
 elif stock<Shift.CAPACITY:stock=0
 sites.stockpile(g,stock)
 var prep=data.get("prep",[])
 for i in 4:
  var w=shift.positions[i]
  var rec=prep[i] if prep is Array and prep.size()==4 and prep[i] is Dictionary else {}
  w.walk=clampf(float(rec.get("walk",0.)),0.,maxf(shift.TRANSIT[i],shift.rest[i].distance_to(shift.stations[i])/1.17))
  w.phase=clampf(float(rec.get("phase",0.)),0.,shift.BEATS[i])
 truck.restore(g,freight)
 sites.update(g,heap)
 sites.ladder.visible=stage=="unloading"
