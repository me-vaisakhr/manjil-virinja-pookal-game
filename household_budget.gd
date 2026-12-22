extends RefCounted
# One account per house, independent of the resident rigs. A measure of
# rice makes one family pot. Rates are in-game rupees, as in the bazaar.
const Day=preload("res://family_day.gd")
const GOODS=preload("res://trading.gd").GOODS
const RICE=GOODS.rice[1]
const MARKET=1167
const WISHES=["shoes","sandal","watch","kurta","sari"]
const FIELDS=["stamp","cash","rice","earned","spent","groceries","meals","lean",
 "gift","shared","received","sand_cash","sand_spent","sand_batch"]
var homes={}
var accounts={}

func setup(families):
 homes.clear()
 accounts.clear()
 for h in families:
  h.account_key=h.get("key",str(h.index))
  homes[h.account_key]=h

static func _open(h):
 var tier=h.serial%5
 return {"stamp":1439,"next":1440,"cash":tier,"reserved":0,"rice":1+mini(3,tier),"earned":0,
  "spent":0,"groceries":0,"meals":0,"lean":0,"owned":{},"gift":0,"shared":0,
  "received":0,"sand_cash":0,"sand_spent":0,"sand_batch":0}

static func _update(h,b):
 b.short=b.rice==0 and b.cash-b.reserved<RICE
 b.item=""
 b.goal=""
 b.price=0
 for i in WISHES.size():
  var id=WISHES[(h.serial+i)%WISHES.size()]
  if not b.owned.has(id):
   b.item=id
   b.goal=GOODS[id][0]
   b.price=GOODS[id][1]
   break
 # Savings are earmarked cash, not a second wallet. Keep enough aside
 # for four pots, including breakfast before the grocer opens.
 b.saved=clampi(b.cash-b.reserved-RICE*maxi(0,4-b.rice),0,b.price)

static func _spend(b,amount,groceries):
 # The sand notebook shows the unspent portion of wages in this very
 # account. Put up to two rupees of it towards supper before other cash.
 var wage_share=mini(b.sand_cash,mini(RICE,amount)) if groceries else 0
 wage_share=maxi(wage_share,amount-(b.cash-b.sand_cash))
 b.sand_cash-=wage_share
 b.cash-=amount
 b.spent+=amount
 if groceries:
  b.groceries+=amount
  b.sand_spent+=wage_share

static func _buy(b,target,supper=false):
 # One pan wage per day is the share of new sand receipts earmarked
 # for supper. Surplus is available for the following morning's shop.
 var available=b.cash-maxi(0,b.sand_cash-RICE) if supper else b.cash
 available=maxi(0,available-b.reserved)
 var measures=mini(maxi(0,target-b.rice),int(available/RICE))
 if supper and b.sand_cash>0 and available==GOODS.okra[1]:
  # A single rupee buys a side of vendakka, not a measure of rice.
  _spend(b,GOODS.okra[1],true)
 if measures<=0:return
 _spend(b,measures*RICE,true)
 b.rice+=measures

static func _meal(b):
 if b.rice>0:
  b.rice-=1
  b.meals+=1
 else:
  # A simple meal from garden produce. Don't invent a purchase or
  # let the next morning's pay retroactively make yesterday's rice.
  b.lean+=1

# Read the same shifts and meals as the walking and cooking systems.
# Catch-up must never alter a live character's current period or path.
static func _plan(h,slot,day):
 var a=h.family[slot]
 if a.plan_day==day:return a
 var plan={"slot":slot,"seed":a.seed,"child":false,"elder":false,"times":[],"tasks":[],
  "trip":a.trip if a.trip.has("length") else {"length":0.}}
 if a.has("work_site"):plan.work_site=a.work_site
 Day.plan(h,plan,day)
 return plan

static func _day(h,b,day,until):
 var first=_plan(h,0,day)
 var start=day*1440
 var meals=first.tasks.find("Eating")
 var lunch=first.tasks.find("Eating",meals+1)
 var dinner=first.tasks.rfind("Eating")
 var morning=first.tasks.find("Walking home")
 var shift=-1
 var second
 if not h.family[1].has("sand_role"):
  second=_plan(h,1,day)
  shift=second.tasks.find("Walking home")
 # A missing shift earns nothing. Sand wages come only from the physical
 # handoff, even when the player skips a whole day.
 var times=[int(first.times[meals]),int(first.times[morning]) if morning>=0 else -1,
  668+h.serial%16,int(first.times[lunch]) if lunch!=dinner else -1,int(second.times[shift]) if shift>=0 else -1,
  1044+h.serial%21,MARKET,int(first.times[dinner])]
 for i in times.size():
  if times[i]<0:continue
  var t=start+times[i]
  if t<=b.stamp:continue
  if t>until:
   b.next=t
   return
  match i:
   0,3,7:_meal(b)
   1,4:
    var wage=(2 if h.serial%5<2 else 3) if i==1 else (5+h.serial%3)
    b.cash+=wage
    b.earned+=wage
   2:_buy(b,3)
   5:
    _update(h,b)
    if b.price>0 and b.saved==b.price:
     _spend(b,b.price,false)
     b.owned[b.item]=day
   6:_buy(b,4,true)
 b.next=start+1440

func review(h,day,mins):
 var key=h.account_key
 if not accounts.has(key):accounts[key]=_open(h)
 var b=accounts[key]
 var now=int(day)*1440+clampi(floori(mins),0,1439)
 if now<b.next:return b
 for d in range(maxi(1,int(b.stamp/1440)),day+1):
  _day(h,b,d,now)
 b.stamp=now
 _update(h,b)
 return b

# Set aside the fare home before leaving. The money stays in the household
# account until a ticket is used or the grocer actually hands over rice.
func reserve(h,amount):
 var b=accounts[h.account_key]
 b.reserved=clampi(amount,0,b.cash)
 _update(h,b)
 return b.reserved==amount

func pay_fare(h,day,mins):
 var b=review(h,day,mins)
 if b.cash<=b.reserved:return false
 _spend(b,1,false)
 _update(h,b)
 return true

func pay_market(h,amount,groceries):
 var b=accounts[h.account_key]
 if b.reserved<amount or b.cash<amount:return false
 b.reserved-=amount
 _spend(b,amount,groceries)
 _update(h,b)
 return true

func pay_sand(h,day,mins,amount,order):
 var b=review(h,day,mins)
 if amount>0 and order>b.sand_batch:
  b.sand_batch=order
  b.cash+=amount
  b.earned+=amount
  b.sand_cash+=amount
  _update(h,b)
 return b

func can_give(g,h):
 var b=review(h,g.day,g.mins)
 return b.short and b.gift<g.day and g.flags.get("rice",false)

func give(g,h):
 if not can_give(g,h):return false
 var b=accounts[h.account_key]
 g.flags.rice=false
 b.gift=g.day
 b.rice+=1
 _update(h,b)
 return true

# The caller verifies friendship and a shared break before offering.
func share(donor,recipient,day,mins):
 if donor.account_key==recipient.account_key:return false
 var src=review(donor,day,mins)
 var dst=review(recipient,day,mins)
 if src.rice<2 or src.shared>=day or not dst.short or dst.received>=day:return false
 src.rice-=1
 src.shared=day
 dst.rice+=1
 dst.received=day
 _update(donor,src)
 _update(recipient,dst)
 return true

func goal(h,a):
 var b=accounts.get(h.account_key)
 if not b:return ""
 if b.short:
  if a.child:return "There’s no rice left. I’ll help with the vegetables."
  return "The rice tin’s empty. We’re short of money for another measure."
 if b.gift==int(b.stamp/1440):return "That rice you brought will go in the next pot. Thank you."
 if b.received==int(b.stamp/1440):return "A friend shared some rice with us today."
 if b.shared==int(b.stamp/1440):return "There was enough rice to spare a measure for a friend."
 for item in b.owned:
  if b.owned[item]==int(b.stamp/1440):return "We finally bought the %s today."%GOODS[item][0].to_lower()
 if b.item!="":
  var thing=b.goal.to_lower()
  if b.saved==b.price:return "We’ve put enough aside for the %s."%thing
  if a.child:return "We’re saving for the %s."%thing
  if b.saved==0:return "First the rice, then I’ll put something aside for the %s."%thing
  return "I’ve saved Rs %d for the %s. Another Rs %d to go."%[b.saved,thing,b.price-b.saved]
 return "The rice tin’s full. I’ll keep the rest of this week’s pay for the monsoon." if b.rice>=3 else "I’ll need to bring rice home before the grocer shuts."

func snapshot():
 var out={}
 for key in accounts:
  var b=accounts[key]
  var row=[]
  for f in FIELDS:row.append(b[f])
  row.append(b.owned.duplicate())
  out[key]=row
 return out

func restore(data):
 accounts.clear()
 if not data is Dictionary:return
 for key in data:
  if not homes.has(key):continue
  var row=data[key]
  if not row is Array or row.size()!=FIELDS.size()+1 or not row[-1] is Dictionary:continue
  var h=homes[key]
  var b=_open(h)
  var valid=true
  for i in FIELDS.size():
   var v=row[i]
   if not (v is int or v is float) or not is_finite(v) or v<0 or v>2147483647:
    valid=false
    break
   b[FIELDS[i]]=int(v)
  if not valid or b.stamp<1439 or b.sand_cash>b.cash or b.rice>5:continue
  for item in WISHES:
   var d=row[-1].get(item)
   if (d is int or d is float) and d>0 and d<=b.stamp/1440:b.owned[item]=int(d)
  b.next=b.stamp+1
  _update(h,b)
  accounts[key]=b
