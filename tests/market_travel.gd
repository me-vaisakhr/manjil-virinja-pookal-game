extends SceneTree
var g
var line
var travel
var errors=[]
var dt=.1

func _initialize():run.call_deferred()
func check(ok,reason):
 if not ok and reason not in errors:
  printerr("FAIL ",reason)
  errors.append(reason)

func step(r,near=false):
 if near:
  g.pos=r.at+Vector3(1.8,0.,1.92)
  g.actor.position=g.pos
 g.bus_wait=maxf(0.,g.bus_wait-dt)
 g.passengers.tick(dt)
 g.households.clock+=dt
 g.households.visible.clear()
 travel.draw(g,dt)

func until(r,desired,limit=1800):
 for i in limit:
  if r.state==desired:return true
  step(r,true)
 print("Blocked ",r.state," gate ",g.bus_art.to_local(r.at)," entry ",g.bus_entry(g.bus_art)," bus wait ",g.bus_wait," other ",g.passengers.porter.who if g.passengers.porter else "-", " stairs ",g.passengers.boarding(g.passengers.porter))
 if r.state in travel.WALKING:
  print("Next ",r.path[r.index]," cross safe ",g.traffic_brain.cross_safe(r.at,r.at.move_toward(r.path[r.index],.1)))
 check(false,"%s stuck at %s on the way to %s at %s, step %s"%[r.who,r.state,desired,r.at,r.index])
 return false

func stop(i):
 g.stop_idx=i
 g.bus.global_transform=Transform3D(Basis(Vector3.UP,line.yaw(i)),g.route[i])
 g.bus_body.global_transform=g.bus.global_transform
 g.traffic_brain.coach.d=line.stops[i]
 g.bus_wait=7.5
 g.bus_speed=0.
 g.bus_door=1.
 g.bus_panel(g.bus_art,1.)

func save_and_reload():
 var book=g.households.budget
 var data=JSON.parse_string(JSON.stringify(travel.snapshot()))
 book.restore(JSON.parse_string(JSON.stringify(book.snapshot())))
 travel.restore(g,data)

func trip(r):
 print("Shopper ",r.who," ",r.h.serial," from ",line.name_of(r.origin)," via ",line.name_of(r.junction))
 g.bus_wait=0.
 # The service is near enough to leave the house, but not at the post.
 g.stop_idx=line.order[line.order.find(r.origin)-1]
 g.traffic_brain.coach.d=line.stops[r.origin]-115.
 r.check_after=0.
 var before=g.households.budget.review(r.h,g.day,g.mins)
 var cash=before.cash
 var food=before.rice
 var player=g.cash
 if not until(r,"wait"):return
 check(r.at.distance_to(r.home)<.05 and r.tickets==0 and before.cash==cash,"Wait on the correct kerb without payment")
 stop(r.start)
 await physics_frame
 g.bus_door=0.
 for i in 8:step(r,true)
 check(r.state=="wait","Closed door")
 g.bus_door=1.
 g.bus_speed=2.
 step(r,true)
 check(r.state=="wait","Moving coach")
 g.bus_speed=0.
 g.board={"kind":"bus"}
 step(r,true)
 check(r.state=="wait","Yield steps to player")
 g.board={}
 if not until(r,"enter",110):return
 check(g.passengers.porter==r,"Stair lock")
 if not until(r,"ride",100):return
 check(g.passengers.verify_seat(r) and r.seat.distance_to(g.BUS_SEAT)>1.5,"Correct spare seat")
 check(before.cash==cash-1 and before.reserved==3,"Outward fare once")
 stop(line.next_stop(g))
 step(r)
 check(r.state=="ride" and r.at.distance_to(g.bus.position)<5.,"Through passenger stayed on board")
 save_and_reload()
 check(r.state=="wait" and r.tickets==1 and r.at.distance_to(r.home)<.02,"Revalidate paid outbound ticket after reload")
 stop(r.start)
 if not until(r,"ride",110):return
 var b=g.households.budget.accounts[r.h.account_key]
 check(b.cash==cash-1,"Reload charged a second fare")
 stop(r.alight)
 await physics_frame
 if not until(r,"shop",115):return
 # Clear the landing once everybody has had a turn on the steps.
 for i in 90:step(r,true)
 stop(line.next_stop(g))
 g.traffic_brain.observe(g,g.actor.position,false)
 for i in 85:step(r,true)
 g.bus_wait=0.
 if not until(r,"buy"):return
 check(r.at.distance_to(g.bazaar.sites.grocery.point)<1. and b.rice==food,"Walk to grocery counter")
 for i in 35:step(r,true)
 check(r.bought and r.a.m.market_parcel.visible and b.cash==cash-3 and b.rice==food,"Carry purchase without crediting pantry")
 save_and_reload()
 if not until(r,"wait_return"):return
 check(r.start==r.back and r.at.distance_to(r.again)<.03,"Return platform")
 stop(r.back)
 await physics_frame
 if not until(r,"ride",220):return
 check(r.a.m.market_parcel.visible and r.tickets==2,"Parcel stays aboard")
 # A second passenger can start climbing as soon as the shopper sits.
 # The driver has to wait for them before departing for the next stop.
 for i in 90:
  if not g.passengers.boarding(g.passengers.porter):break
  check(g.bus_wait>0. and r.state=="ride","Driver waits while the steps are occupied")
  step(r)
 check(not g.passengers.boarding(g.passengers.porter),"Clear steps before departing")
 stop(r.origin)
 if r.id==1 and g.stream_terrain:
  # Test both a stop the player sees, and a remote unloaded one.
  g.actor.position=r.home+(r.home-g.bus.position).normalized()*3.
  g.pos=g.actor.position
  for i in 4:
   await g.survey.stream(g)
   await physics_frame
 else:
  g.actor.position=g.START
  g.pos=g.START
 await physics_frame
 # Skipping the intervening stops can leave a local rider aboard too.
 # Check the landing independently and give that rider time to get off.
 var landing=g.safe_landing(g.bus_art,g.bus_entry(g.bus_art),2.414,true)
 check(landing!=null,"Standable ground at "+line.name_of(r.origin))
 for i in 80:
  step(r)
  if r.state=="exit":break
  var other=g.passengers.regular
  check(other!=null and other.state=="exit" and g.bus_wait>0.,"Only yield the stairs to an alighting rider")
 check(r.state=="exit","Safe landing at "+line.name_of(r.origin))
 if not until(r,"home",140):return
 g.bus_wait=0.
 if not until(r,"done"):return
 b=g.households.budget.accounts[r.h.account_key]
 check(b.cash==cash-4 and b.rice==food+1 and b.reserved==0 and g.cash==player,"Two fares, one purchase, one delivery, no player charge")
 check(not r.a.has("errand") and r.at.distance_to(r.approach[0])<.02,"Back at own porch")
 save_and_reload()
 step(r)
 check(g.households.budget.accounts[r.h.account_key].rice==food+1 and r.state=="done","No double delivery")
 print(r.who," returned to ",r.h.who," · cash ",cash," → ",b.cash," · rice ",food," → ",b.rice)

func skip_and_budget():
 var k=g.households
 var r=travel.trips[1]
 var book=k.budget
 var length=line.path.get_baked_length()
 g.day=1
 g.mins=850.
 book.restore({})
 travel.restore(g,{})
 var b=book.review(r.h,g.day,g.mins)
 var cash=b.cash
 var rice=b.rice
 # Vettukad to Kadavu wraps past the final platform on the circuit.
 var start=line.stops[r.origin]-530.
 travel.skip(g,start,fposmod(line.stops[r.junction]-start,length)+12.)
 check(r.state=="shop" and r.tickets==1 and b.cash==cash-1 and b.rice==rice and not travel.aboard,"Time skip crosses route seam in travel order")
 travel.notebook(g)
 check("Market bus trips" in g.dialogue and g.actions.size()==4,"Discoverable in field notebook")
 g.choose(1)
 check(g.stalls.tracking==r.marker,"Map pin follows the resident while streamed out")
 book.restore({})
 travel.restore(g,{})
 b=book.review(r.h,g.day,g.mins)
 b.cash=3
 travel.skip(g,start,fposmod(line.stops[r.junction]-start,length)+12.)
 check(b.cash==3 and b.reserved==0 and r.state=="done" and not r.a.has("errand"),"Stay home if there is no money for the return")
 # If a bus is late, keep working until it approaches the district.
 book.restore({})
 travel.restore(g,{})
 g.stop_idx=6
 g.bus_wait=0.
 g.traffic_brain.coach.d=line.stops[6]
 step(r)
 check(r.state=="idle" and not r.a.has("errand"),"No waiting at a distant stop for hours")

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.mode="foot"
 g.day=1
 g.mins=835.
 g.households.budget.restore({})
 line=g.traffic_brain.service12
 travel=g.households.travel
 travel.restore(g,{})
 check(travel.trips.size()==2,"Both households found")
 for r in travel.trips:
  if r.id==1:g.select_service("privatebus")
  await trip(r)
 if travel.trips.size()==2:skip_and_budget()
 print("Market journeys · ",errors.size()," failures")
 quit(errors.size())
