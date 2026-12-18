extends "res://groves_checks.gd"
func run():
 root.add_child(g)
 g.setup()
 orchard.setup(g)
 await physics_frame
 await physics_frame
 var first=orchard.orchards[0]
 move(first.center+Vector3(0.,0.,2.63))
 orchard.fall_timer=999.
 var toss=orchard.contest
 check(orchard.prompt(g) and "Mango Toss" in g.prompt,"discoverable challenge from grove prompt")
 check(orchard.control(g,KEY_T) and toss.active and orchard.busy(),"T begins round")
 var old=null
 for i in 5:
  advance(.94)
  check(orchard.phase=="aim" and toss.bonus!=null and not is_same(toss.bonus,old),"aim and rotate gold target %d"%(i+1))
  for n in orchard.choices.size():
   if is_same(orchard.target,toss.bonus):break
   orchard.control(g,KEY_TAB)
  old=toss.bonus
  check(orchard.choices.all(func(c):return c.f is Dictionary),"challenge scores fruit only")
  var before=toss.score
  orchard.power=.5
  orchard.trim=-orchard.crosswind if i!=2 else 1.11
  orchard.control(g,KEY_E)
  for tick in 360:
   advance(.016)
   if orchard.phase=="pick" or (orchard.phase=="idle" and not toss.active):break
  print("Shot ",i+1," ",toss.feedback)
  check(toss.spent==i+1 and toss.markers.size()==i+1,"one stone per release")
  if i==0:check(toss.score==150 and toss.hits==1,"gold hit through physical release")
  if i==1:check(toss.streak==2 and toss.score>=325,"combo increases points")
  if i==2:check(toss.streak==0 and toss.score==before,"bad aim breaks the streak")
 check(not toss.active and toss.best==toss.score and toss.best>0,"five stones produce a personal best")
 check(g.fruit==0 and orchard.settled.size()+orchard.flying.size()==toss.hits,"fruit needs collection and is never duplicated")
 var high=toss.best
 var save=JSON.parse_string(JSON.stringify(orchard.snapshot()))
 orchard.restore(save)
 check(toss.best==high and not toss.active and orchard.settled.size()==toss.hits,"reload record and harvest")
 orchard.reset()
 orchard.prompt(g)
 orchard.interact(g)
 advance(1.)
 orchard.control(g,KEY_T)
 check(toss.active and toss.spent==0,"start from free aim")
 orchard.control(g,KEY_ESCAPE)
 check(not orchard.busy() and not toss.active and toss.best==high,"cancel restores walking and retains record")
 # Direct and lofted throws are tested against the same raised obstacle.
 orchard.reset()
 move(first.center+Vector3(0.,0.,3.35))
 var barrier=g.pos+Vector3(0,0,-1.65)
 g.solid(barrier.x,barrier.z,6.,.06,2.8,barrier.y)
 await physics_frame
 await physics_frame
 orchard.interact(g)
 advance(.98)
 var far=first.crop[0]
 for f in first.crop:
  if f.at.z<far.at.z:far=f
 for k in orchard.choices.size():
  if is_same(orchard.target,far):break
  orchard.control(g,KEY_TAB)
 orchard.power=.5
 orchard.control(g,KEY_E)
 advance(3.3)
 check(far.state=="ripe" and orchard.flying.is_empty(),"flat throw blocked before far fruit")
 orchard.interact(g)
 advance(.98)
 for k in orchard.choices.size():
  if is_same(orchard.target,far):break
  orchard.control(g,KEY_TAB)
 check(orchard.control(g,KEY_SPACE) and orchard.high_arc,"Space toggles lob before release")
 advance(.1)
 orchard.power=.5
 orchard.trim=-orchard.crosswind
 orchard.control(g,KEY_E)
 advance(orchard.RELEASE+.03)
 check(orchard.duration>1.18 and orchard._arc(orchard.duration*.5).y>3.4,"lofted stone clears the trunk")
 advance(4.)
 check(far.state=="ground","lob lands on the same mango above an obstruction")
 orchard.restore({"toss_best":"bogus"})
 check(toss.best==0,"reject invalid score")
 g.free()
 print("MANGO TOSS failures = ",failures)
 quit(1 if failures else 0)
