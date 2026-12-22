extends SceneTree
# Sample the real route controllers. A walking task name alone cannot
# distinguish a person approaching a seat from somebody already seated.
const Traffic=preload("res://foot_traffic.gd")
const DT=.05
var extra=Traffic.new()
var g
var errors=0

func check(ok,msg):
 if ok:return
 if errors<12:printerr("FAIL ",msg)
 errors+=1

func row(m):
 for r in extra.collect(g):
  if r.root==m.root:return r
 return {}

func school():
 var s=g.school
 g.leave_vehicle(s.COURT)
 g.mins=564.99
 s.tick(g,DT)
 var walking={}
 var adults={}
 for i in 176:
  g.mins+=.012
  s.tick(g,DT)
  for r in extra.collect(g):
   if not r.mobile:continue
   if r.child:walking[r.root]=true
   else:adults[r.root]=true
 check(walking.size()>10 and not adults.is_empty(),"assembly to class %d children %d adults"%[walking.size(),adults.size()])
 g.mins=687.
 s.tick(g,DT)
 var pupils=0
 for r in extra.collect(g):
  if r.child and not r.mobile and not r.get("standing",false):pupils+=1
 check(pupils>30,"students at desks")

func post():
 var p=g.post.rounds
 g.leave_vehicle(p.office)
 g.mins=p.DEPARTURES[0]+.13
 p.tick(g,DT)
 check(row(p.m).get("mobile",false),"postman setting out")
 var box=p.addresses.front()
 g.leave_vehicle(box.point)
 g.mins=p.DEPARTURES[0]+box.offset
 p.tick(g,DT)
 check(row(p.m).get("standing",false),"postman delivering")
 g.leave_vehicle(Vector3(46.,1.52,-26.))
 g.mins=561.6
 g.shops.tick(g)
 var steps=0
 var handing=0
 for i in 29:
  g.mins+=.1
  g.post.tick(g,DT)
  g.households.tick(g,DT)
  for a in g.households.visible:
   if not a.has("post_run"):continue
   var r=row(a.m)
   if a.post_run.walking and r.get("mobile",false):steps+=1
   elif not a.post_run.walking and r.get("standing",false):handing+=1
 check(steps>0 and handing>0,"clerk at the service counter")

func home():
 var k=g.households
 var h=k.families[0]
 var a=h.family[0]
 g.leave_vehicle(h.frame*(Vector3.BACK*2.2))
 g.mins=1210.
 k.tick(g,DT)
 g.mins=a.times.back()-.02
 k.tick(g,DT)
 g.mins+=.05
 k.tick(g,DT)
 check(a.task=="Sleeping" and a.walking and row(a.m).get("mobile",false),"walk to bed")
 for i in 130:
  g.mins+=.024
  k.tick(g,.1)
 check(not a.walking and row(a.m).is_empty(),"sleeper still in lane")

func feast():
 var f=g.feast
 for i in 3:
  g.mins=[302.+12.25*896./149./24.,302.+14.25*(28./3.)/40.,285.8][i]
  f.visit(f.sites[i],8.)
  f.pose(1.+.2*i)
  check(row(f.prayers.leaders[i]).get("mobile",false),"walking leader %d stride %s"%[i,f.prayers.leaders[i].get("stride")])
  if i==0:
   var m=f.band.members[0]
   var first=m.root.global_position
   m.root.position+=Vector3.RIGHT*.5
   var r=row(m)
   check(r.get("mobile",false) and r.target.is_equal_approx(first),"march formation drift")
   m.root.global_position=first
  else:
   g.mins=330. if i==1 else 750.
   f.prayers.seed0=708 if i==1 else 586
   f.pose(1.1+.2*i)
   var visitor=f.prayers.people[3 if i==1 else 6]
   check(row(visitor).get("mobile",false),"walking pilgrim "+str(i))
   check(not row(f.prayers.leaders[i]).get("mobile",false),"stationary service")

func fair():
 var e=g.events
 g.leave_vehicle(e.Calendar.FIELD+Vector3.BACK*4.)
 g.mins=e.Calendar.programme(g.day).start+1.
 e.tick(g,DT)
 var trip=e.guests.visits.front()
 for t in [trip.arrive-1.,trip.arrive+2.,trip.leave+1.]:
  g.mins=t
  e.tick(g,DT)
  g.households.tick(g,DT)
  var r=row(trip.a.m)
  check(not r.is_empty() and r.mobile==(t<trip.arrive or t>trip.leave),"guest route "+str(t))

func crossing():
 var f=g.shuttle
 g.leave_vehicle(f.waits[0][0])
 g.weather_amount=0.
 g.mins=435.
 var phases={}
 for i in 850:
  f.tick(g,.1)
  if phases.has(f.phase):continue
  phases[f.phase]=true
  if f.phase=="walk":
   g.leave_vehicle(f.waits[f.bank][f.active])
   f.tick(g,.1)
  var r=row(f.riders[f.active].m)
  if f.phase in ["walk","approach"]:
   check(r.get("mobile",false),"ferry passenger %s at %s / %s"%[f.phase,f.riders[f.active].m.root.global_position,g.actor.position])
  elif f.phase=="wait":break
  else:check(r.is_empty(),"seated rider in registry")
 check(phases.has("walk") and phases.has("approach"),"both banks")

func commute():
 var k=g.households
 var service=k.commutes
 var r=service.trips[1]
 g.mins=505.
 service._plan(g,r)
 service._leg(r,false)
 service._take(g,r)
 g.leave_vehicle(r.at)
 service._tick(g,r,DT)
 k.visible.clear()
 service.draw(g,DT)
 check(row(r.a.m).get("mobile",false),"commuter walking to the bus")
 r.at=r.approach.back()
 r.a.world=r.at
 g.leave_vehicle(r.at)
 service._station(g,r)
 k.visible.clear()
 service.draw(g,DT)
 check(row(r.a.m).get("standing",false),"commuter waiting at the stop")

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.raining=false
 g.weather_amount=0.
 school()
 post()
 home()
 feast()
 fair()
 crossing()
 commute()
 print("School, post, home, worship, fair, ferry and bus route failures ",errors)
 quit(int(errors>0))

func _initialize():run.call_deferred()
