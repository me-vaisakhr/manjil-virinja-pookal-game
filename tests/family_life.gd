extends SceneTree
const Day=preload("res://family_day.gd")
const Hours=preload("res://school_hours.gd")
const Z=Vector3.BACK
var problems=0
var seen={}
func _initialize():run.call_deferred()

func check(ok,msg):
 if ok:return
 if problems<24:printerr("FAIL ",msg)
 problems+=1

func at(g,p,t,count=3):
 g.leave_vehicle(p)
 g.mins=t
 for i in count:
  g.gates.tick(g,.07)
  g.households.tick(g,.07)

func check_roster(k):
 var ids={}
 var local=[0,0,0]
 var regional=[0,0,0]
 var kinds={}
 for h in k.families:
  var size=h.family.size()
  check(size in [2,3,4],"household count "+str(h.index))
  var children=0
  var copy={"who":h.who,"frame":h.frame,"preset":h.preset}
  Day.assign(copy,h.serial)
  check(copy.family.size()==size,"unstable household "+str(h.index))
  for a in h.family:
   var other=copy.family[a.slot]
   check([a.who,a.preset,a.role,a.pupil]==[other.who,other.preset,other.role,other.pupil],"roster changed "+a.who)
   check(not ids.has(a.id),"duplicate resident "+a.id)
   ids[a.id]=true
   if a.slot<2:
    check(not a.child and not a.elder,"missing working adult "+a.who)
   if a.child:children+=1
   if a.pupil>=0:
    check(h.serial<27 and a.id=="school/%d"%a.pupil,"primary pupil identity or catchment")
   else:
    check(a.id=="home/%s/%d"%[str(h.get("key",h.index)),a.slot],"lost home history "+a.who)
  var distribution=local if h.serial<13 else regional
  distribution[children]+=1
  if size==2:kinds[h.family[1].role]=true
  if size==4 and h.family[3].elder:kinds["extended"]=true
  # A returning player must not find an older child's memories on a grandparent.
  if h.serial>=13:
   var old_elder=h.serial%3==0 and (h.serial<27 or h.serial%5!=2)
   check(h.family.back().elder==old_elder,"elder reassigned "+str(h.serial))
 check(local.min()>0 and regional.min()>0,"missing family sizes")
 check(kinds.has("extended") and (kinds.has("Wife") or kinds.has("Husband")) and (kinds.has("Adult son") or kinds.has("Adult daughter")),"missing household relationships")
 for i in [4,15]:check(k.families[i].family[2].pupil==i,"lost bus rider "+str(i))
 print("Households with 0/1/2 children, local ",local,", regional ",regional)

func survey(g):
 var k=g.households
 check_roster(k)
 var n=0
 var elders=0
 var children=0
 var longest=0.
 var prep=Time.get_ticks_usec()
 for h in k.families:
  k._prepare(g,h)
  for a in h.family:
   n+=1
   if a.elder:elders+=1
   if a.child:children+=1
   if a.pupil>=0:
    check(not seen.has(a.pupil),"repeated school identity")
    seen[a.pupil]=a.who
    check(a.who==g.school.Cast.NAMES[a.pupil],"name changed")
    check(a.trip.points.back().is_equal_approx(g.school.ENTRANCE),"school path")
   if not a.elder:longest=maxf(longest,a.trip.length)
 print("Households ",k.families.size(),", residents ",n,", pupils ",children,", elders ",elders,", max commute ",longest," metres. Full planning ms ",(Time.get_ticks_usec()-prep)*.001)
 check(seen.size()==40 and k.families.size()==190,"missing homes or children")
 var meals=0
 for day in range(1,8):
  for h in k.families:
   var when=[]
   for a in h.family:
    Day.plan(h,a,day)
    if a.slot==0:
     when=[a.times[a.tasks.find("Eating")],a.times[a.tasks.rfind("Eating")]]
    for t in when:
     check(Day.update(h,a,day,t+4.)=="Eating","meal %s %s %s"%[h.index,day,a.who])
     meals+=1
    check(Day.update(h,a,day,1345.)=="Sleeping","late "+a.who)
    if a.child:
     var attending=Hours.attends(day,a.pupil) if a.pupil>=0 else Hours.weekday(day)
     check(("At school" in a.tasks)==attending,"attendance "+a.who)
     if attending:
      check((Day.OUT[0] if a.pupil>=0 else Day.OUT[2]) in a.tasks and "Walking home" in a.tasks,"journey %s %s %s"%[a.who,a.times,a.tasks])
      if a.pupil>=0:
       var arr=Hours.arrival(day,a.pupil)
       var leave=Hours.dismissal(day,a.pupil)
       check(Day.update(h,a,day,arr-.01)=="Walking to school" and a.world.distance_to(g.school.ENTRANCE)<.12,"morning handoff")
       check(Day.update(h,a,day,arr)=="At school" and Day.update(h,a,day,leave-.01)=="At school","in school")
       check(Day.update(h,a,day,leave)=="Walking home" and a.world.distance_to(g.school.ENTRANCE)<.12,"afternoon handoff")
    elif not a.elder:
     check(("Working" in a.tasks)==(day!=7),"adult shift")
     if day<7:check("Walking to work" in a.tasks and "Walking home" in a.tasks,"work route "+a.who)
 print("Shared meal checks ",meals)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var k=g.households
 var original=g.cast.size()
 var state=g.rng.state
 survey(g)
 g.day=1
 var h=k.families[0]
 var p=h.frame*(Z*2.58)
 var a=h.family[2]
 at(g,p,410.)
 print("Family at ",h.frame.origin," ",h.family.map(func(u):return u.who))
 # Track the same pupil down the steps, through the gate and to school.
 var mins=a.depart-1.92
 var open=false
 var walk=0
 at(g,p,mins,12)
 var pos=a.world
 while mins<=a.depart+a.duration-.005:
  g.leave_vehicle(pos)
  g.mins=mins
  g.gates.tick(g,.085)
  k.tick(g,.085)
  check(a.m and a.m.root.visible,"lost pupil "+str(mins))
  if not a.m:break
  if a.walking:walk+=1
  if mins>a.depart:
   check(a.m.bag.visible,"missing school bag")
   if a.world.distance_to(h.gate.plot.gate)<.31:
    check(h.gate.progress>.90,"shut gate "+str(h.gate.progress))
    open=true
  check(a.world.distance_to(pos)<.39,"abrupt pupil jump "+str(a.world.distance_to(pos)))
  pos=a.world
  mins+=.085*Day.STEP
 check(open and walk>40,"pupil didn't pass gate")
 var arrival=Hours.arrival(1,a.pupil)
 # The follow marker is attached to a live node. It has to change owners
 # at the school gate before the journal drops a now-hidden walker.
 g.journal.target={"kind":"resident","subject":a,"who":a.who,"node":a.m.root,"height":1.1}
 g.mins=arrival+.03
 g.school.tick(g,.03)
 k.tick(g,.03)
 check(not a.m and g.school.on_campus(a.pupil),"classroom duplicate")
 g.journal.tick(g,.2)
 check(g.journal.target.get("kind")=="school" and g.journal.target.node==g.school.people.people[a.pupil].root,"lost follow marker entering school")
 g.mins=Hours.dismissal(1,a.pupil)+.01
 g.school.tick(g,.03)
 k.tick(g,.03)
 check(a.m and not g.school.on_campus(a.pupil),"return duplicate")
 g.journal.tick(g,.2)
 check(g.journal.target.get("kind")=="resident" and g.journal.target.node==a.m.root,"lost follow marker at dismissal")
 g.journal.target={}
 at(g,p,1128.,8)
 var cook=h.family[1]
 check(cook.task=="Cooking" and cook.tool and cook.tool.visible,"evening curry")
 var supper=a.times[a.tasks.rfind("Eating")]
 at(g,p,supper+7.)
 check(h.home_layout==15,"missing leaf "+str(h.get("home_layout")))
 for u in h.family:
  check(u.m and u.task=="Eating","absent "+u.who)
  for v in h.family:
   if u!=v:check(u.world.distance_to(v.world)>.65,"overlapping diners")
 at(g,p,supper+38.)
 check(a.task=="Studying" and a.m and not a.m.bag.visible,"homework")
 at(g,p,1380.)
 check(h.home_layout==192,"sleeping mats")
 var worker=h.family[1]
 at(g,worker.trip.points.back(),660.,6)
 check(worker.m and worker.task=="Working" and worker.m.work_props[0].visible,"shift missing")
 at(g,worker.trip.points.back(),780.)
 check(worker.task=="Lunch break","workday lunch")
 # Follow the worker from the stall all the way back through the door.
 var leave=worker.return_at-worker.duration
 at(g,worker.trip.points.back(),leave-.15)
 var prev=worker.world
 for i in ceili((worker.duration+2.1)/.03):
  var t=leave+i*.03
  g.leave_vehicle(prev)
  g.mins=t
  g.gates.tick(g,.125)
  k.tick(g,.125)
  if not worker.m:
   check(false,"lost returning parent")
   break
  check(worker.world.distance_to(prev)<.44,"parent position jump "+str(worker.world.distance_to(prev)))
  if worker.world.distance_to(h.gate.plot.gate)<.31:check(h.gate.progress>.9,"return gate shut")
  prev=worker.world
 check(not worker.outdoors and worker.queue.is_empty(),"parent failed to come back inside")
 at(g,p,supper+12.)
 check(worker.m and worker.task=="Eating","parent never returned")
 var max_seen=0
 var cost=0
 for j in 100:
  var before=Time.get_ticks_usec()
  k.tick(g,.03)
  cost+=Time.get_ticks_usec()-before
  max_seen=maxi(max_seen,k.visible.size())
 print("Near family scene ",max_seen," actors, ",k.watching.size()," households in road cells, average tick ",cost*.00001," ms")
 check(g.cast.size()==original and g.rng.state==state,"save roster or random state changed")
 print("End of family test, problems ",problems)
 quit(int(problems>0))
