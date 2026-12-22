extends SceneTree
# Drive the timetable directly, retaining real boarding, poses, fares and
# walking paths. No other rider can consume the test driver's dwell time.
var g
var m
var line
var book
var errors=[]
const DT=.1
func _initialize():run.call_deferred()
func check(ok,reason):
 if not ok and reason not in errors:
  printerr("FAIL ",reason)
  errors.append(reason)

func step(r):
 g.pos=r.at+Vector3(1.8,0.,1.92)
 g.actor.position=g.pos
 g.bus_wait=maxf(0.,g.bus_wait-DT)
 g.mins+=DT*m.STEP
 g.households.clock+=DT
 m._tick(g,r,DT)
 g.households.visible.clear()
 m.draw(g,DT)

func until(r,target,limit=1700):
 for i in limit:
  if r.state==target:return true
  if r.state in ["last_walk","detour"] and g.bus_wait<=0.:stop(line.next_stop(g))
  step(r)
 print("Blocked ",r.who," ",r.state," ",r.reason," at ",r.at," step ",r.index," at time ",g.mins," goal ",target)
 if r.state in m.MOVING:
  var next=r.path[r.index]
  print("Next ",next," crossing clear ",g.traffic_brain.cross_safe(r.at,r.at.move_toward(next,DT*r.pace))," length ",m._length(r.path)," pace ",r.pace)
 check(false,"Reach "+target)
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
 # Freeze the scheduled coach only. An unrelated parked snapshot of
 # moving traffic could otherwise occupy a crossing for the entire shift.
 g.traffic_brain.observe(g,g.actor.position,false,true)

func start(r):
 g.mins=505.
 g.raining=false
 stop(22)
 g.traffic_brain.coach.d=line.stops[0]-300.
 g.bus_wait=0.
 book.restore({})
 m.restore(g,{})
 if r.a.m:g.households._release(r.a)
 return book.review(r.h,g.day,g.mins)

func school(r):
 var b=start(r)
 var before=b.cash
 var cash=g.cash
 print("Testing ",r.who," ",r.depart," due ",r.due)
 if not until(r,"wait"):return
 check(r.a.m.bag.visible and not r.paid,"Wait with school bag and no charge")
 check(r.at.distance_to(r.approach.back())<.05,"Walk from house to kerb")
 m.notebook(g)
 check(g.actions.size()==5 and "School and work" in g.dialogue,"Five notebook entries")
 g.choose(0)
 check(g.stalls.tracking==r.marker,"Pin follows pupil")
 stop(r.start)
 await physics_frame
 g.bus_door=0.
 step(r)
 check(r.state=="wait" and before==b.cash,"No closed door boarding")
 g.bus_door=1.
 if not until(r,"enter",12):return
 check(m.crossing==r and g.passengers.porter==r and not g.passengers.can_transfer(),"Exclusive use of bus stairs")
 if not until(r,"ride",104):return
 check(m.crossing==null and g.passengers.verify_seat(r),"Rider seated")
 check(r.seat!=g.BUS_SEAT and r.seat!=g.households.travel.SEAT and r.seat!=g.passengers.calls[0].seat,"Independent commuter seat")
 check(r.paid and b.cash==before-1 and cash==g.cash,"One rupee from family")
 var data=JSON.parse_string(JSON.stringify(m.snapshot()))
 book.restore(JSON.parse_string(JSON.stringify(book.snapshot())))
 m.restore(g,data)
 b=book.review(r.h,g.day,g.mins)
 check(r.state=="wait" and r.paid and m.seats.is_empty(),"Restart a paid ride at boarding stop")
 stop(r.start)
 if not until(r,"ride",104):return
 check(b.cash==before-1,"Reload preserves ticket")
 stop(r.alight)
 await physics_frame
 if not until(r,"exit",12):return
 if not until(r,"last_walk",104):return
 check(m.seats.is_empty() and m.crossing==null and not r.a.on_bus,"Release seat and stairs")
 if not until(r,"there"):return
 check(not r.a.has("commuting") and not r.a.m and r.at.distance_to(r.a.trip.points.back())<.1,"School receives its pupil without a second body")
 print("School arrival ",g.msg_time()," paid ",before-b.cash)

func options(r):
 var b=start(r)
 m._leg(r,true)
 g.mins=r.dismiss
 var dry=m.choose(g,r,17.)
 g.raining=true
 var wet=m.choose(g,r,17.)
 print("Return options ",dry," / ",wet)
 check(dry=="Quicker on foot" and wet=="Bus","Rain makes the covered ride worthwhile")
 g.loan.coach=true
 check(m.choose(g,r,17.)=="No service","No scheduled ride on a borrowed coach")
 g.loan.coach=false
 b.reserved=b.cash
 check(m.choose(g,r,17.)=="Saving the fare","Household commitments respected")
 b.reserved=0

func work(r):
 start(r)
 g.mins=r.check_after
 m._leg(r,false)
 var b=book.review(r.h,g.day,g.mins)
 var before=b.cash
 check(m.choose(g,r,999.)=="Shift starting","No long wait when a shift is due")
 # Leave the aisle seat occupied until the worker has sat down.
 m._take(g,r)
 m.seats[0]=m.SEATS[0]
 if not until(r,"wait",3000):return
 stop(r.start)
 await physics_frame
 if not until(r,"ride",100):return
 check(r.seat==m.SEATS[1] and before-b.cash==1,"Worker takes second seat and pays once")
 m.skip(g,line.stops[r.start],line.stops[r.alight]-line.stops[r.start]+1.)
 check(r.state=="last_walk" and not m.seats.has(r.id) and m.seats.has(0),"Jump to stop releases only the worker's seat")
 if not until(r,"there",2900):return
 check(not r.a.has("commuting") and r.at.distance_to(r.a.trip.points.back())<.1,"Arrive at workplace")

func detours(r):
 for full in [true,false]:
  var b=start(r)
  var cash=b.cash
  if not until(r,"wait"):return
  var at=r.at
  if full:
   stop(r.start)
   m.seats={1:m.SEATS[0],2:m.SEATS[1]}
  else:g.mins=r.until+.1
  step(r)
  check(r.state=="detour" and r.at.distance_to(at)<.01,"Continue on foot at the same stop")
  check(r.reason==("No free seats" if full else "Missed the bus"),"Record why the ride was missed")
  check(cash==b.cash and not r.paid,"No fare on foot")
  if not until(r,"there"):return
  check(not r.a.has("commuting"),"Return path ownership to school")
 g.day=7
 m.restore(g,{})
 for t in m.trips:
  var sports=t.a.child and m.Day.Hours.plays(g.day,t.a.pupil)
  check((t.state=="home" and t.due>=900.) if sports else t.state=="off","Sunday trips only for afternoon games")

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
 line=g.traffic_brain.service12
 book=g.households.budget
 m=g.households.commutes
 check(m.trips.size()==5,"Two pupils and three workers")
 if m.trips.size()==5:
  var r=m.trips[0]
  await school(r)
  options(r)
  await work(m.trips[2])
  detours(r)
 print("Commuters · ",errors.size()," failures")
 quit(errors.size())
