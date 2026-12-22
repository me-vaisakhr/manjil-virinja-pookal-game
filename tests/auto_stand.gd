extends SceneTree
var g
var stand
var failures=0
var seen={}
func _initialize():run.call_deferred()
func check(ok,msg):
 if not ok:
  failures+=1
  printerr("FAIL ",msg)

func advance(c,n):
 for i in n:
  g.traffic_tick(.05,g.actor.position,false,false)
  stand.tick(g,.05)
  if stand.income>0:return
  if stand.trip.is_empty():continue
  var r=stand.trip.r
  if not seen.has(r.state):
   seen[r.state]=true
   print(r.who," ",r.state," ",c.body.position," ",c.vel)
  if r.state=="quote" and not stand.trip.counter:
   stand.notebook(g)
   check(g.actions[0][0].contains("local rate"),"Nearby player can negotiate")
   g.choose(0)
  if r.state=="ride":
   check(c.has("stand_fare"),"Seat reserved")
   check(not g.traffic_brain.kerb.available(c),"Occupied cab cannot be hailed")
   if r.m.root.visible:
    check(r.m.root.position.distance_to(c.body.position)<1.45,"Seated inside moving cab")
  if r.state in ["board","exit","pay"]:check(c.vel<.05,"Stopped for boarding and payment")

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.mode="foot"
 g.mins=640.
 g.raining=true
 stand=g.auto_stand
 g.actor.position=stand.post+Vector3.LEFT*.13
 g.pos=g.actor.position
 var money=g.cash
 var b=g.traffic_brain
 var c=g.traffic[1]
 for d in g.traffic:
  if d!=c:d.body.hide()
 b.started=true
 b.next_roster=10000.
 b.reset(c)
 var origin
 for bay in b.jobs.services[c.path]:
  if bay.title=="Kadavu":origin=bay
 c.d=origin.d-48.
 c.body.transform=b.pose(c,c.d)
 c.collider.global_transform=c.body.global_transform
 c.vel=5.
 c.body.show()
 b.jobs._assign(c,b.jobs.services[c.path])
 stand.tick(g,.05)
 check(stand.line.size()==2 and stand.prompt(g),"Two shoppers at a signed stand")
 check(stand.post.distance_to(origin.pos)>2.,"Sign off the vehicle lane")
 var r=stand.line[0]
 var balance=r.cash
 advance(c,2150)
 check(stand.line.size()==1 and seen.has("quote") and seen.has("ride") and seen.has("exit") and seen.has("pay"),"Entire fare journey")
 check(stand.income==1 and r.cash==balance-1 and c.get("stand_income",0)==1 and g.cash==money,"One payment from passenger to driver")
 check(not c.has("stand_fare"),"Seat released")
 for i in 300:stand.tick(g,.05)
 check(stand.trip.is_empty() and stand.income==1,"No duplicate fares")
 g.mins=1280.
 stand.tick(g,.05)
 check(stand.line.is_empty(),"Night closing")
 g.day+=1
 g.mins=645.
 stand.tick(g,.05)
 check(stand.line.size()==2,"Morning queue")
 # Stand by the door ahead of the auto. An occupied entry must not let a
 # queued passenger walk through the player or start a second transaction.
 b.reset(c)
 c.d=origin.d-48.
 c.body.transform=b.pose(c,c.d)
 c.collider.global_transform=c.body.global_transform
 c.vel=5.
 b.jobs._assign(c,b.jobs.services[c.path])
 g.pos=Vector3(-67.29,.018,-4.42)
 g.actor.position=g.pos
 for i in 490:
  g.traffic_tick(.05,g.pos,false,false)
  stand.tick(g,.05)
  if stand._near_cab(g):break
 check(stand._near_cab(g)==c and stand.trip.is_empty(),"A player at the door gets priority")
 stand.notebook(g)
 if g.actions.size()>2:
  g.choose(0)
  check(g.actions[0][0].contains("local rate"),"Driver names an opening price")
  g.choose(0)
  check(g.ride==c and g.hire_meter.fare==1 and g.cash==money-1,"Player deal uses passenger meter")
 else:check(false,"At least one safe player destination")
 print(stand.receipt," Auto stand failures ",failures)
 quit(failures)
