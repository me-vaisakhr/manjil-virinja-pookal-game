extends SceneTree
const Budget=preload("res://household_budget.gd")
const Day=preload("res://family_day.gd")
var failures=0

func check(ok,label):
 if ok:return
 if failures<12:printerr("FAIL ",label)
 failures+=1

func family(i,sand=false):
 var h={"index":i+4,"frame":Transform3D.IDENTITY,"who":"Thankamma","preset":8}
 Day.assign(h,i)
 for a in h.family:a.trip={"length":83.}
 if sand:h.family[1].sand_role=i%5
 return h

func verify(h,b):
 check(b.cash>=0 and b.rice>=0 and b.sand_cash<=b.cash,"No negative stock or duplicate cash")
 check(b.cash+b.spent==h.serial%5+b.earned,"Cash conserved in home "+h.account_key)
 check(b.groceries<=b.spent and b.sand_spent<=b.groceries,"Overdrawn provision budget")
 check(b.saved<=b.cash and b.saved<=b.price,"No over-reserving for purchase")

func run():
 var poor=family(0)
 var donor=family(4)
 var worker=family(5,true)
 var homes=[poor,donor,worker]
 var book=Budget.new()
 book.setup(homes)
 var g={"day":1,"mins":775.,"flags":{}}
 var b=book.review(poor,1,380.)
 check(b.cash==0 and b.rice==1,"Starting pantry")
 book.review(poor,1,410.)
 check(b.rice==0 and b.meals==1 and b.earned==0,"Breakfast costs a measure")
 var p=poor.family[0]
 Day.plan(poor,p,1)
 var end=p.times[p.tasks.find("Walking home")]
 book.review(poor,1,end-.05)
 check(b.earned==0,"No shift paid before clocking off")
 book.review(poor,1,end)
 book.review(poor,1,end)
 check(b.earned==2 and b.cash==2,"First shift credits once at end")
 book.review(poor,1,690.)
 check(b.cash==0 and b.rice==1 and b.groceries==2,"Grocery purchase before lunch")
 book.review(poor,g.day,g.mins)
 check(b.short and "rice" in book.goal(poor,p),"Real shortage for the next meal")
 check(not book.give(g,poor),"No gift without rice")
 g.flags.rice=true
 check(book.can_give(g,poor) and book.give(g,poor),"Transfer one measure")
 check(not b.short and b.rice==1 and not g.flags.rice and b.gift==1,"Single physical gift")
 g.flags.rice=true
 check(not book.give(g,poor) and g.flags.rice,"No repeated gift")
 var save=JSON.parse_string(JSON.stringify(book.snapshot()))
 book.restore(save)
 b=book.review(poor,1,775.)
 check(b.gift==1 and b.earned==2 and b.rice==1 and not book.give(g,poor),"Gift and shift survive reload")
 var d=book.review(donor,1,775.)
 var w=book.review(worker,1,775.)
 var rice=d.rice+w.rice
 check(not book.share(donor,donor,1,775.),"No self sharing")
 check(not book.share(poor,worker,1,775.),"Donor keeps last measure")
 check(book.share(donor,worker,1,775.),"Friends share food at lunch")
 check(d.rice>=1 and w.rice==1 and d.rice+w.rice==rice and not w.short,"One transfer, no duplicate food")
 book.review(worker,1,1060.)
 check(w.earned==2,"No phantom sand wages for planned shift")
 book.pay_sand(worker,1,1062.,3,1)
 book.pay_sand(worker,1,1062.,3,1)
 check(w.earned==5 and w.sand_cash==3,"Order paid only once")
 book.review(worker,1,1167.)
 check(w.sand_spent==2 and w.sand_cash==1,"Supper spending tagged once")
 book.restore(JSON.parse_string(JSON.stringify(book.snapshot())))
 w=book.pay_sand(worker,1,1167.,3,1)
 check(w.earned==5 and w.sand_cash==1,"No duplicate wages on reload")
 for h in homes:verify(h,book.review(h,1,1399.))
 var elapsed=Budget.new()
 var streamed=Budget.new()
 elapsed.setup(homes)
 streamed.setup(homes)
 for h in homes:
  var jumps=elapsed.review(h,26,1399.)
  var observed
  for day in range(1,27):
   var opening=streamed.review(h,day,0.).earned
   for minute in range(0,1440,13):
    observed=streamed.review(h,day,minute)
   if day%7==0:check(observed.earned==opening,"No Sunday wages")
  for k in Budget.FIELDS:
   if k!="stamp":check(jumps[k]==observed[k],"Time skip changed "+k)
  check(jumps.owned==observed.owned,"Time skip changed purchases")
  verify(h,jumps)
  check(jumps.meals+jumps.lean==26*3,"Every pot consumed once")
  if h==worker:check(jumps.earned==23*2,"No unloaded sand earnings")
  if h==donor:check(not jumps.owned.is_empty(),"Savings bought an item")
 # A historical review must not change the resident's active route.
 check(p.plan_day==1,"Offline bookkeeping rewrote the active plan")
 # A long return route can push lunch past the family meal. In this
 # case the second eating slot is supper and should only cost one pot.
 var far=family(12)
 far.family[0].trip.length=860.
 book.setup([far])
 var late=book.review(far,1,1400.)
 check(late.meals+late.lean==2 and late.earned>3,"No double supper on late return")
 book.setup(homes)
 var invalid={poor.account_key:[null],"unused":[]}
 book.restore(invalid)
 check(book.accounts.is_empty(),"Reject malformed accounts")
 var crew=[]
 for i in range(1,6):crew.append(family(i,true))
 book.setup(crew)
 var spent=0
 for i in 5:
  var pay=[3,3,2,2,1][i]
  var r=book.pay_sand(crew[i],1,968.,pay,1)
  book.review(crew[i],1,1180.)
  spent+=r.sand_spent
  verify(crew[i],r)
 check(spent==9,"Sand crew contributions: "+str(spent))
 print("Household budget: wages, meals, gifts, sharing, savings, 26-day catch-up and reloads. Failures ",failures)
 quit(int(failures>0))

func _initialize():run.call_deferred()
