extends SceneTree
const Calendar=preload("res://village_calendar.gd")
const FRAME=Transform3D(Basis.IDENTITY,Calendar.FIELD)
const DT=1./30.
var guests=preload("res://event_guests.gd").new()
var failures=0

func _initialize():run.call_deferred()

func check(ok,msg):
 if not ok:
  if failures<12:printerr("FAIL ",msg)
  failures+=1

func at(g,minute,served=[]):
 g.mins=Calendar.programme(g.day).start+minute
 var info=Calendar.at(g.day,g.mins)
 if served:info.served=served
 guests.tick(g,DT,info,FRAME)
 g.households.tick(g,DT)
 var visible={}
 for a in g.households.visible:
  check(not visible.has(a.id),"Duplicate "+a.who)
  visible[a.id]=true
 for a in guests.present:
  check(visible.has(a.id) and a.m.root.visible and a.m.root.position.is_equal_approx(a.world),"Lost "+a.who)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var k=g.households
 for day in [1,3,8,17]:
  g.day=day
  g.leave_vehicle(FRAME.origin+Vector3.BACK*4.)
  at(g,-15.)
  check(guests.visits.size()>=4 and guests.present.is_empty(),"Guests should be at home or work")
  var residents=[]
  for r in guests.visits:
   var a=r.a
   residents.append(a)
   check(a.slot==0 and not a.child and not a.has("sand_role") and r.depart>a.return_at,"Interrupting "+a.who)
   for i in 41:
    var p=r.trip.points[-4].lerp(r.trip.points[-3],i/40.)-Calendar.FIELD
    check(p.distance_to(Calendar.SIGN)>1.45 and p.distance_to(Calendar.WATER)>1.4,"Blocked arrival")
   check(a.trip.points.back()!=r.seat and r.trip.points[0].is_equal_approx(r.h.frame*k.PORCH),"Overwrote work route")
  print("Day ",day," visits ",guests.visits.map(func(r):return r.a.who))
  at(g,5.)
  var first=residents.front()
  var was=first.world
  at(g,5.15)
  check(first.walking and first.world.distance_to(was)>.5,"Walk from home")
  at(g,32.)
  check(guests.present.size()==residents.size(),"Everyone arrived")
  for a in guests.present:
   check(not a.walking and absf(a.world.x-FRAME.origin.x)>2. and a.world.y>=0.,"Guest in aisle")
  var m=first.m
  var close=false
  var apart=false
  # Include a full 15-second greeting cycle even on a later visit.
  for i in 460:
   g.events.clock=i*DT
   at(g,32.+i*.008)
   var gap=m.hands[0].global_position.distance_to(m.hands[1].global_position)
   close=close or (gap>.042 and gap<.065)
   apart=apart or gap>.31
  check(close and apart,"Greeting or clap")
  var foot
  for i in 66:
   at(g,100.+i*.008)
   var next=m.feet[0].global_position
   if foot!=null:check(foot.distance_to(next)<.10,"Sudden step while sitting")
   foot=next
  at(g,101.)
  check(guests.present.all(func(a):return not a.has_meal),"Allow player to serve")
  first.served_on=first.event_guest
  at(g,102.)
  check(first.has_meal and m.event_leaf.visible,"Serve on leaf")
  var start=m.hands[0].global_position
  for i in 45:at(g,102.+i*.008)
  check(m.hands[0].global_position.distance_to(start)>.025,"Eating pose")
  g.leave_vehicle(Vector3(150.,0.,100.))
  at(g,104.)
  check(guests.present.is_empty() and not first.m,"Release invisible guests")
  g.leave_vehicle(FRAME.origin)
  at(g,110.)
  check(first.has_meal and first.m.event_leaf.visible,"Keep serving after culling")
  guests.tick(g,0.,{},FRAME)
  at(g,111.,[first.id])
  check(first.has_meal and first.m.event_leaf.visible,"Restore a served meal immediately")
  at(g,161.)
  check(guests.present.all(func(a):return a.has_meal and a.m.event_leaf.visible),"Automatic meals")
  at(g,guests.visits.back().leave+1.-Calendar.programme(day).start)
  check(guests.present.any(func(a):return a.walking),"Walk home")
  check(guests.present.all(func(a):return not a.m.event_leaf.visible),"Clear plates")
  g.leave_vehicle(first.frame.origin)
  at(g,207.)
  check(residents.all(func(a):return not a.has("event_guest")) and not first.outdoors and first.m,"Resume at home")
  at(g,61.)
  check(first.has("event_guest"),"Jump to event")
  at(g,220.)
  check(guests.present.is_empty() and not first.has("event_guest") and not first.has("leaving_event"),"Release after skip")
 print("Event visitors: ",failures," failures")
 quit(1 if failures else 0)
