extends SceneTree
# Use both assigned workers at the produce stall, including the bus commuter.
var failures=0
var count=0

func check(ok,label):
 count+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.arrival.active=false
 g.day=1
 g.mins=663.
 g.leave_vehicle(Vector3(-47.4,0.,4.2))
 var houses=g.households
 for h in houses.families:
  if not h.player and not h.prepared:houses._prepare(g,h)
 for i in 12:
  houses.warmed=-1
  houses.tick(g,.05)
 var jobs=[]
 for a in houses.visible:
  if a.trip.get("place","")!=g.bazaar.ROW.produce[0] or a.task!="Working":continue
  var m=a.m
  var h=houses.families[a.family]
  var low=INF
  var high=-INF
  var level=true
  var planted=true
  for j in 240:
   houses.clock+=1./24.
   houses._pose(g,h,a,1./24.)
   var item=m.work_props[1]
   low=minf(low,item.position.y)
   high=maxf(high,item.position.y)
   planted=planted and m.get("work_squat",0.)<.1 and m.work_props[0].visible
   if m.work_count==4:
    for i in 2:
     var pan=m.work_props[2+i]
     level=level and pan.basis.is_equal_approx(Basis.IDENTITY) and pan.position.distance_to(item.transform*(Vector3.RIGHT*(i*2.-1.)*.246))<.001
  jobs.append(m.work_props[1].name)
  check(high-low>.15 and planted,"standing work with moving hands")
  check(level,"suspended pans follow the beam and stay level")
  a.task="Lunch break"
  houses._pose(g,h,a,.04)
  check(m.work_props[0].name=="Tiffin" and not m.work_props[1].visible,"put away tools at lunch")
  a.task="Walking home"
  a.walking=true
  houses._pose(g,h,a,.04)
  check(m.work_count==0,"no carried station after shift")
 check(jobs.size()==2 and "Tomato" in jobs and "Balance" in jobs,"distinct jobs "+str(jobs))
 print("Produce counter ",count-failures," passed, ",failures," failed")
 quit(int(failures>0))
