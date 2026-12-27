extends SceneTree
# Run the production goal selector and collision integration over a small
# level surface. No authored animation poses or pinning to the destination.
class Yard extends Node3D:
 var day=1
 var mins=729.
 var pos=Vector3(30.,0.,30.)
 var mode="foot"
 var speed=0.
 var in_house=false
 var hero={"root":Node3D.new()}
 var swimming={"wet":false}
 var board={}
 var raining=false
 var flags={}
 var fish=0
 var fruit=0
 var rooms=[]
 var mango_sites=[]
 var walls=StaticBody3D.new()
 func surface_height(_x,_z):return 0.
 func road_distance(_x,_z):return 12.
 func river_depth(_x,_z):return 0.
 func in_region(_x,_z,_margin):return true
 func message(_msg,_duration):pass

var f=preload("res://fauna.gd").new()
var g=Yard.new()
var passed=0
var failed=0
const DT=1./30.

func check(ok,msg):
 if ok:passed+=1
 else:
  failed+=1
  printerr("FAIL ",msg)

func actor(kind,title,where,young=false):
 var u=Node3D.new()
 g.add_child(u)
 u.position=where
 var h={"Dog":.44,"Cat":.32,"Cow":.98,"Ox":1.14,"Squirrel":.17}[kind]
 u.scale=Vector3.ONE*h
 var r={"root":u,"kind":kind,"title":title,"home":where,"height":h,"half":Vector2(.22,.79)*h,
  "bovine":kind in ["Cow","Ox"],"ox":kind=="Ox","cat":kind=="Cat","squirrel":kind=="Squirrel",
  "clock":1.,"target":where,"timer":1.,"stride":0.,"walk":0.,"speed":0.,"look":0.,"graze":0.,
  "nap":0.,"calm":0.,"chew":0.,"joy":0.,"alarm":0.,"turn":0.,"tail_up":0.,"feed_until":0.}
 if young:r.merge({"young":true,"pup":kind=="Dog","stage":"puppy" if kind=="Dog" else "kitten"})
 f.routines.state(g,r)
 return r

func tick(r,seconds):
 for j in roundi(seconds/DT):
  g.mins+=DT*.24
  f.update(g,r,DT)

func village_day():
 # Six times the ordinary village clock, with no direct needs overrides.
 g.day+=1
 g.mins=300.
 g.walls.set_meta("district_grid",{})
 g.pos=Vector3(160,0,160)
 var animals=[actor("Cow","Lakshmi",Vector3.ZERO),actor("Cat","Manju",Vector3(15.,0.,6.)),
  actor("Squirrel","Palm squirrel",Vector3(-16.,0.,3.)),actor("Dog","Kuttu",Vector3(8.,0.,-17.),true)]
 f.herd=animals
 var seen={}
 var bounded=true
 for i in 10000:
  var t=300.+i*.144
  g.mins=fposmod(t,1440.)
  if i>0 and g.mins<.144:g.day+=1
  g.raining=g.mins>725. and g.mins<775.
  for r in animals:
   f.update(g,r,.1)
   var s=r.needs
   seen[s.activity]=true
   bounded=bounded and s.hunger>=0. and s.hunger<=1. and s.fatigue>=0. and s.fatigue<=1.
   bounded=bounded and s.trail.size()<=64 and r.root.position.is_finite()
 check(bounded,"individual needs and route memory remain bounded through a day")
 for phase in ["Roam","Forage","Graze","Rest","Shelter","Return","Sleep"]:
  check(seen.has(phase),"full-day routine "+phase)
 for r in animals:
  check(r.root.position.distance_to(r.home)<.5,r.title+" back in its yard by dawn")

func _initialize():run.call_deferred()
func run():
 root.add_child(g)
 g.add_child(g.walls)
 g.add_child(g.hero.root)
 f.rng.seed=9031
 var cow=actor("Cow","Lakshmi",Vector3.ZERO)
 var ox=actor("Ox","Kannan",Vector3.RIGHT*7.)
 f.herd=[cow,ox]
 cow.needs.hunger=.95
 ox.needs.hunger=.10
 tick(cow,1.5)
 tick(ox,1.5)
 check(cow.needs.activity=="Graze" and cow.graze>.55 and ox.graze<.04,"only hungry animals reach for grass")
 tick(cow,9.)
 check(cow.needs.hunger<.3 and cow.graze<.15,"grazing restores hunger and raises the head")
 var cat=actor("Cat","Manju",Vector3.ZERO)
 var kitten=actor("Cat","Malli",Vector3.BACK*5.,true)
 f.herd=[cat,kitten]
 tick(kitten,3.)
 check(kitten.needs.activity=="Follow" and kitten.root.position.z<3.5,"kitten follows the adult")
 cat.needs.fatigue=.95
 tick(cat,2.)
 check(cat.needs.activity=="Rest" and cat.nap>.99,"fatigue causes a daytime nap")
 tick(cat,31.)
 check(cat.nap<.01 and cat.needs.fatigue<.25,"daytime rest ends after recovery")
 var squirrel=actor("Squirrel","Palm squirrel",cat.root.position+Vector3.RIGHT)
 f.herd=[cat,squirrel]
 tick(squirrel,.06)
 check(squirrel.alarm>0. and squirrel.needs.activity=="Flee","cat startles nearby squirrel")
 var pup=actor("Dog","Kuttu",Vector3.ZERO,true)
 f.herd=[pup]
 g.pos=Vector3.FORWARD*5.
 g.fish=1
 pup.needs.hunger=.91
 tick(pup,2.)
 check(pup.needs.activity=="Approach" and pup.root.position.z< -1.3 and g.fish==1,"approach without charging the player")
 tick(pup,4.)
 check(f.available(g,pup) and pup.speed<.01 and g.fish==1,"hungry puppy stops within feeding reach")
 f.begin(g,pup,true)
 check(pup.needs.hunger<.05 and g.fish==0 and g.flags.has("fed_Kuttu"),"player feeding actually satisfies the puppy")
 f.handling={}
 g.fish=1
 f.begin(g,pup,true)
 check(g.fish==1,"repeat interaction respects meal cooldown")
 var restored=actor("Dog","Kuttu",Vector3.ZERO,true)
 check(restored.needs.hunger<.06,"existing feeding stamp prevents hungry respawn")
 g.pos=Vector3.BACK*30.
 g.fish=0
 g.rooms=[{"center":Vector3(-2.85,0.,-6.84),"rot":Basis.IDENTITY}]
 g.raining=true
 cat=actor("Cat","Manju",Vector3.ZERO)
 f.herd=[cat]
 tick(cat,6.)
 check(cat.needs.activity=="Shelter" and cat.root.position.distance_to(Vector3.FORWARD*3.)<.24,"walks to the porch eave")
 g.raining=false
 tick(cat,2.)
 check(cat.needs.activity=="Shelter" and cat.speed<.01,"brief rain lull does not restart wandering")
 tick(cat,2.2)
 check(cat.needs.activity=="Roam","leaves cover after the dry delay")
 # Walk from home around a solid gate. The dusk route must not take a
 # straight shortcut through it or snap to the last recorded position.
 cat=actor("Cat","Manju",Vector3(2.,0.,5.))
 f.herd=[cat]
 g.walls.set_meta("district_grid",{Vector2i.ZERO:[[Vector2(4.,5.),Vector2(.3,1.12),null,null]]})
 for target in [Vector3(2.,0.,2.),Vector3(6.,0.,2.),Vector3(6.,0.,5.)]:
  cat.target=target
  cat.timer=20.
  for j in 320:
   f.update(g,cat,DT)
   if cat.root.position.distance_to(target)<.05:break
 check(cat.root.position.distance_to(Vector3(6.,0.,5.))<.05,"outward walk completed")
 g.mins=1030.
 var clear=true
 var continuous=true
 for j in 840:
  var p=cat.root.position
  f.update(g,cat,DT)
  continuous=continuous and p.distance_to(cat.root.position)<=.023
  var here=cat.root.position
  clear=clear and (absf(here.x-4.)>.75 or absf(here.z-5.)>1.57)
 check(clear and continuous,"return respects gate and walking speed")
 check(cat.root.position.distance_to(cat.home)<.44,"returns to the right home after a detour")
 g.mins=1350.
 tick(cat,2.)
 check(cat.nap>.99 and cat.speed<.01,"sleeps at night")
 g.day+=1
 g.mins=315.
 tick(cat,2.)
 check(cat.nap<.01,"wakes next morning")
 village_day()
 print("A8 herd checks ",passed," passed, ",failed," failed")
 quit(1 if failed else 0)
