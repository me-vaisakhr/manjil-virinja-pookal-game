extends SceneTree
# Exercise daily rotation, shared meals and the props on real seated rigs.
const Day=preload("res://family_day.gd")
const Needs=preload("res://family_needs.gd")
const Home=preload("res://family_home.gd")
const Cast=preload("res://family_cast.gd")
const Memory=preload("res://village_memory.gd")
const PALM=Vector3(0.,-.052,0.)
class Village extends "res://cast.gd":
 var pos=Vector3.ZERO
 var school={"people":preload("res://school_cast.gd").new()}
 func surface_height(_x,_z):return 0.
var errors=0

func check(ok,msg):
 if ok:return
 if errors<10:printerr("FAIL ",msg)
 errors+=1

func house(serial):
 var h={"index":serial,"preset":3,"k":1.,"who":"Venu",
  "frame":Transform3D(Basis(Vector3.UP,.76),Vector3(-376.,1.,768.))}
 Day.assign(h,serial)
 for a in h.family:
  a.trait=Memory.personality("home/%d/%d"%[serial,a.slot])
  a.trip={"length":71.+a.seed%58}
 return h

func weekly():
 var types={}
 var morning={}
 var afternoon={}
 var evening={}
 for serial in 32:
  var h=house(serial)
  var cooks={}
  for day in range(1,8):
   for a in h.family:Day.plan(h,a,day)
   for t in [365.,711.,1140.]:
    var slot=Day.cook_slot(h,day,t)
    if t==365.:cooks[slot]=true
    for a in h.family:
     var task=a.tasks[a.times.bsearch(t,false)-1]
     check((task==Day.COOK)==(slot==a.slot),"missing or duplicate cook")
   var bed=[]
   for a in h.family:
    bed.append(a.times.back())
    for i in a.times.size():
     var start=a.times[i]
     if i>0:check(start>a.times[i-1],"overlapping appointments")
     if a.tasks[i]!="Resting":continue
     var g={"mins":start+1.,"raining":false}
     var task=Day.update(h,a,day,g.mins)
     Needs.choose(g,h,a,task)
     var prop=a.pastime
     a.needs={}
     Needs.choose(g,h,a,task)
     check(prop==a.pastime,"rest changed on reload")
     if prop=="":continue
     types[prop]=true
     if start<500.:morning[prop]=true
     if start>=780. and start<1050.:afternoon[prop]=true
     if start>=1050.:evening[prop]=true
   check(bed[1]-bed[0]>=2.,"parents share a bedtime")
   if h.family.size()>2:check(bed[2]<bed[0],"child up after parents")
  check(cooks.size()==2,"same breakfast cook all week")
 check(types.size()==4 and morning.size()>1 and afternoon.size()>1 and evening.size()>1,"missing leisure variety")
 print("Rest activities ",types.keys())

func animations():
 var h=house(0)
 var g=Village.new()
 root.add_child(g)
 var cast=Cast.new()
 var home=Home.new()
 for a in h.family:
  cast.build(g,a)
  a.task="Resting"
  a.p=Home.station(h,a.slot,a.task)
  a.pastime=Home.PASTIMES[a.slot+1]
 var low=[10.,10.,10.,10.]
 var high=[0.,0.,0.,0.]
 var worst=0.
 for i in 380:
  for a in h.family:
   home.pose(g,h,a,1./30.,i/30.)
  home.props(g,h,false,false)
  for a in h.family:
   var item=h.home_props[a.pastime+str(a.slot)]
   check(item.visible and item.transform.is_finite(),"missing held prop")
   var grip=item.to_local(a.m.hands[0].to_global(PALM))
   var expected=[Vector3(-.218,-.046,.058),Vector3(-.124,-.046,.058),Vector3(-.041,0.,0.),Vector3.ZERO][a.slot]
   worst=maxf(worst,grip.distance_to(expected))
   var height=item.global_position.y
   high[a.slot]=maxf(high[a.slot],height)
   low[a.slot]=minf(low[a.slot],height)
 for a in h.family:
  check(high[a.slot]-low[a.slot]>.018,"static prop "+a.pastime)
  a.queue.append(Vector3.ZERO)
 home.props(g,h,false,false)
 for node in h.home_props.values():check(not node.visible,"left prop behind when walking")
 check(worst<.02,"hands separated from prop by "+str(worst))
 print("Maximum grip error ",worst)
 g.queue_free()

func run():
 weekly()
 animations()
 print("Family routines failures ",errors)
 quit(int(errors>0))

func _initialize():run.call_deferred()
