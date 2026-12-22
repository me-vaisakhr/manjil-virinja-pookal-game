extends RefCounted
# Persistent one-time field notes. Completing a page never consumes an item.
const Birds=preload("res://village_birds.gd")
const Day=preload("res://family_day.gd")
const ROUTE=[
 ["Tea shop",Vector3(-5.18,0,5),"Look for the serving window."],
 ["West bazaar",Vector3(-51.8,0,7),"Find the fishmonger's painted sign."],
 ["School",Vector3(-7.1,0,-36),"Find the chalkboard in the school office."],
 ["East post office",Vector3(46,0,-22.64),"Cross the river to the letter boxes."],
 ["Kadavu jetty",Vector3(20.45,0,10.15),"Find Mani’s fishing spot."]]
var book={}
var active=""
var scan=0.

func count_of(page):
 var n=0
 for i in 5:
  if book.has(page+str(i)):n+=1
 return n

func open(g):
 var rows=[]
 for page in ["Village walk","Birdwatching","Village life"]:
  rows.append(["%s   ·   %d / 5"%[page,count_of(page)],start.bind(g,page)])
 if book.has("tiffin"):
  rows.append(["Tiffin run · Options",offer.bind(g)])
 elif book.get("paid_day",-1)!=g.day:
  rows.append(["Rajan’s tiffin run · Rs 12 + tip",offer.bind(g)])
 rows.append(["Sand deliveries",g.sand.notebook.bind(g)])
 # Dialogue number shortcuts run through 5. Esc also closes the notebook.
 if rows.size()<5:rows.append(["Close",g.stay])
 var note="Choose a trail or delivery. Your discoveries carry over to tomorrow."
 if book.has("best_run"):
  note="Tiffin runs   ·   %d completed   ·   Best %ds"%[int(book.get("runs",1)),ceili(book.best_run)]
  if book.get("paid_day",-1)==g.day:note+="   ·   New order tomorrow"
 g.menu("Field notebook   ·   Rs 5 for each completed page\n"+note,rows)

func transport(g):
 g.menu("Public transport\nFollow a passenger or mark a stop on the map.",[
  ["School and work",g.households.commutes.notebook.bind(g)],
  ["Market bus trips",g.households.travel.notebook.bind(g)],
  ["West Bazaar auto stand",g.auto_stand.notebook.bind(g)],
  ["Kadavu ferry",g.shuttle.notebook.bind(g)],
  ["Back",start.bind(g,"Village life")]])

func start(g,page):
 active=page
 var left=[]
 for i in 5:
  if book.has(page+str(i)):continue
  if page=="Village walk":
   g.stalls.pin(g,ROUTE[i][1],ROUTE[i][0])
   g.message(ROUTE[i][0]+"   ·   "+ROUTE[i][2]+" Follow the green arrow.",5.)
   return
  left.append(Birds.TYPES[i] if page=="Birdwatching" else ["Catch a karimeen","Feed an animal","Water the hibiscus","Deliver the parcel","Ride to a destination"][i])
 if page=="Village life":
  var note="Still to find   ·   "+", ".join(left) if left else "Page complete. Reward collected."
  var rows=[]
  var h=_rice_home(g)
  if h:
   note+="\n"+h.who+"’s family is short of rice. Talk to an adult at home."
   rows.append(["Mark "+h.who+"’s house",_visit.bind(g,h)])
   if not g.flags.get("rice",false):
    rows.append(["Mark the grocer   ·   Rice Rs %d"%g.households.budget.RICE,grocer.bind(g,h)])
  rows.append(["Public transport",transport.bind(g)])
  if g.get("events"):rows.append(["Village calendar",g.events.open.bind(g)])
  if g.get("post"):rows.append(["Letter register",g.post.register.bind(g,0)])
  if rows.size()<5:rows.append(["Keep exploring",g.stay])
  g.menu("Village life\n"+note,rows)
  return
 if left.is_empty():
  g.message(page+" complete. Reward collected.")
  return
 var hint="Watch birds within 12 m in daylight. Try the paddy and tea shop."
 g.menu(hint+"\nStill to find   ·   "+", ".join(left),[["Keep exploring",g.stay]])

# Remember which house sent us to the counter, even after a save. A
# different family mustn't take its place just because the grocer is nearer.
func _rice_home(g):
 var budget=g.households.budget
 var saved=budget.homes.get(book.get("rice_home",""))
 var nearest
 var distance=INF
 var local=g.households.houses.duplicate()
 if saved:local.push_front(saved)
 for h in local:
  if h.player:continue
  var b=budget.review(h,g.day,g.mins)
  if not b.short or b.gift>=g.day:continue
  var adult=budget._plan(h,0,g.day)
  var task=adult.tasks[maxi(0,adult.times.bsearch(g.mins,false)-1)]
  if task=="Sleeping" or task in Day.OUT or task in Day.AWAY:continue
  if h==saved:return h
  var d=g.pos.distance_squared_to(h.frame.origin)
  if d<distance:
   nearest=h
   distance=d
 return nearest

func _visit(g,h):
 book.rice_home=h.account_key
 g.stalls.pin(g,h.frame*g.households.PORCH,h.who+"’s home")

func grocer(g,h):
 book.rice_home=h.account_key
 g.stalls.locate(g,"grocery")
 g.message("Grocer "+g.bazaar.hours("grocery")+"   ·   Return via Trails → Village life",5.)

func stamp(g,page,i,label):
 var key=page+str(i)
 if book.has(key):return
 book[key]=true
 var total=count_of(page)
 if total==5:g.cash+=5
 if total==5 or active==page:
  g.message(label+"   ·   "+page+"  %d/5"%total+("    +Rs 5" if total==5 else "    3   Notebook"),4.)
 g.save_game()

func tick(g,dt):
 if book.has("tiffin"):
  var run=book.tiffin
  if run.stop>0:run.elapsed+=dt
 scan-=dt
 if scan>0. or g.mode!="foot" or g.swimming.wet:return
 scan=.38
 for i in 5:
  if book.has("Village walk"+str(i)):continue
  if Vector2(g.pos.x,g.pos.z).distance_to(Vector2(ROUTE[i][1].x,ROUTE[i][1].z))<3.7:
   stamp(g,"Village walk",i,ROUTE[i][0])
   if active=="Village walk" and g.hud.atlas.pin_name==ROUTE[i][0]:
    g.hud.atlas.clear_pin()
    if count_of(active)<5:start(g,active)
 for r in g.wildlife.village.flock:
  if book.has("Birdwatching"+str(r.kind)) or not r.body.visible:continue
  var p=r.body.position
  if g.pos.distance_squared_to(p)>144. or not g.cam.is_position_in_frustum(p):continue
  var ray=PhysicsRayQueryParameters3D.create(g.cam.global_position,p,1|2|4)
  if g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
   stamp(g,"Birdwatching",r.kind,Birds.TYPES[r.kind])
   break

# One order each day. Only time spent playing with the tins counts.
# The same book as the field notes persists both the route and its payout.
const CUSTOMERS=[
 ["School","The headmaster","The bell’s about to ring. Just in time!"],
 ["Post office","The postmaster","I’ve been sorting letters since dawn. Thank you!"],
 ["West bazaar","The fish seller","I’ll save a karimeen for Rajan."],
 ["Kadavu jetty","Mani","A hot meal before I cast again!"]]

func offer(g):
 if book.has("tiffin"):
  g.menu("Rajan’s tiffin run   ·   "+destination()+"\nDeliver both tins for Rs 12. Finish in 90 seconds for Rs 6 extra.",[["Keep going",g.stay],["Give up this run",cancel.bind(g)]])
  return
 if book.get("paid_day",-1)==g.day:return
 var a=(int(g.day)-1)%4
 var b=(a+1+int(g.day/4)%3)%4
 g.menu("Rajan   “Two meals, still hot. Which way first?”\nPick up at the tea shop. Rs 12 for both, plus Rs 6 within 90 seconds.",[
  [CUSTOMERS[a][0]+" first",accept.bind(g,a,b)],
  [CUSTOMERS[b][0]+" first",accept.bind(g,b,a)],["Maybe later",g.stay]])

func accept(g,a,b):
 if book.has("tiffin") or book.get("paid_day",-1)==g.day:return
 book.tiffin={"first":a,"last":b,"stop":0,"elapsed":0.}
 g.hud.atlas.clear_pin()
 g.save_game()
 g.message("Collect both tins outside Rajan’s tea shop.",4.)

func cancel(g):
 book.erase("tiffin")
 g.save_game()
 g.message("Rajan has taken back the order.")

func customer():
 return int(book.tiffin.first if book.tiffin.stop==1 else book.tiffin.last)

func destination():
 return "Chayakada" if book.tiffin.stop==0 else CUSTOMERS[customer()][0]

func target(g):
 if book.tiffin.stop==0:return ROUTE[0][1]
 return ROUTE[[2,3,1,4][customer()]][1]

func goal(g):
 if not book.has("tiffin") or g.mode not in ["foot","jeep","drive","moto","bike"] or g.in_house or g.hailed or g.passengers.chosen:return false
 var run=book.tiffin
 var bonus=maxi(0,ceili(90.-run.elapsed))
 g.task="TIFFIN RUN   ·   "+("Collect both tins" if run.stop==0 else ("%d / 2   ·   "%[int(run.stop)-1]+("%ds for tip"%bonus if bonus else "Rs 12 guaranteed")))
 g.goal_pos=target(g)
 g.objective="Meet Rajan outside" if run.stop==0 else "Deliver to "+destination()
 return true

func nearby(g):
 return book.has("tiffin") and g.mode=="foot" and not g.in_house and not g.swimming.wet and g.board.is_empty() and not g.cafe.locked() and not g.chaya.active and not g.catches.busy() and g.pos.distance_to(target(g))<3.4

func handoff(g):
 if not nearby(g):return
 var run=book.tiffin
 if run.stop==0:
  run.stop=1
  g.finished("Rajan   “Mind the gravy!”   ·   "+destination()+" first")
  return
 var person=CUSTOMERS[customer()]
 if run.stop==1:
  run.stop=2
  g.finished(person[1]+"   “"+person[2]+"”")
  return
 var tip=run.elapsed<=90.
 var pay=18 if tip else 12
 var best=book.get("best_run",INF)
 book.best_run=minf(best,run.elapsed)
 book.runs=int(book.get("runs",0))+1
 book.paid_day=g.day
 book.erase("tiffin")
 g.cash+=pay
 g.finished("Both delivered in %ds   ·   +Rs %d"%[ceili(run.elapsed),pay]+(" including tip" if tip else "")+("   ·   Personal best!" if run.elapsed<best else ""))
