extends SceneTree
const Dials=preload("res://clock_checks.gd")
const Timepiece=preload("res://home_time.gd")
var errors=[]
func _initialize():run.call_deferred()
func check(ok,reason):
 if not ok and reason not in errors:
  printerr("FAIL ",reason)
  errors.append(reason)

func run():
 for sample in [[1,12,2,1],[7,12,8,0],[30,12,31,2],[31,1,1,3],[90,3,1,6],[820,2,29,1],[821,3,1,2]]:
  var d=Timepiece.calendar(sample[0])
  check([d.month,d.day,d.weekday]==sample.slice(1),"Day "+str(sample))
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.mode="foot"
 var system=g.households
 var t=system.rooms.home_time
 var count=0
 for h in [system.houses[0],system.houses[1],system.district.values()[0]]:
  var q=Vector3(0.,.35,-1.64)
  g.pos=h.frame*q
  g.actor.position=g.pos
  g.hero.root.global_transform=Transform3D(h.frame.basis,g.pos)
  g.day=1
  g.mins=630.5
  system.tick(g,.05)
  check(t.root and t.root.visible and t.root.transform==h.frame,"Clock in hall "+str(h.index))
  if not t.root:break
  check(t.root.basis.determinant()>.999,"No mirrored clock")
  check(t.month.text=="ഡിസംബർ" and t.weekday.text=="MONDAY" and t.date.text=="2","Start date")
  var first=t.bob.rotation.z
  system.tick(g,.22)
  check(not is_equal_approx(t.bob.rotation.z,first),"Pendulum movement")
  var hour=Dials.reading(t.hour,Vector3.UP,Vector3.RIGHT)
  var minute=Dials.reading(t.minute,Vector3.UP,Vector3.RIGHT)
  check(hour.distance_to(Vector2(-.707107,.707107))<.001 and minute.distance_to(Vector2(0.,-1.))<.001,"Hands at 10:30")
  g.update_prompt()
  check(g.active=="Household" and "calendar" in g.prompt,"E interaction in hall "+str(h.index)+" "+g.prompt)
  if "calendar" in g.prompt:
   g.interact()
   check("Monday, 2 December" in g.dialogue and "10:30 AM" in g.dialogue,"Read clock and date")
   g.choose(0)
  g.hero.root.rotate_y(PI)
  check(not t.prompt(g,h,q),"Looking away")
  check(not t.prompt(g,h,Vector3(2.,.35,-1.28)),"Behind wall")
  g.mins=0.
  g.day=31
  system.tick(g,.05)
  check(t.month.text=="ജനുവരി" and t.date.text=="1" and t.weekday.text=="WEDNESDAY","Month rollover")
  check(t.hour.basis.y.distance_to(Vector3.UP)<.001 and t.minute.basis.y.distance_to(Vector3.UP)<.001,"Midnight")
  count+=1
 print("Home calendar · ",count," halls, ",errors.size()," failures")
 quit(errors.size())
