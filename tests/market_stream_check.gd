# Isolated West Bazaar. Run against the exported pack with -- --safe-gpu --iphone-start.
extends SceneTree

class Street extends "res://cast.gd":
 var bazaar=preload("res://bazaar.gd").new()
 var actor=Node3D.new()
 var cam=Camera3D.new()
 var mins=940.
 var game_time=0.
 var mode="foot"
 func surface_height(_x,_z):return 0.

const START=Vector3(-3.94,0.,6.45)
const AWAY=Vector3(94.,0.,-100.)
var errors=0
var g
var b

func check(ok,label):
 if not ok:
  printerr("FAIL ",label)
  errors+=1

func tick(pos):
 g.actor.position=pos
 g.game_time+=1./30.
 b.tick(g)

func _initialize():run.call_deferred()

func run():
 g=Street.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.add_child(g.cam)
 g.walls=StaticBody3D.new()
 g.add_child(g.walls)
 b=g.bazaar
 var before=g.rng.state
 b.setup(g)
 tick(START)
 check(b.stream and b.sites.size()==8,"Mobile bazaar")
 check(g.walls.get_child_count()==10,"Eight colliders and two signposts")
 for id in b.sites:
  var site=b.sites[id]
  check(not site.has("keeper") and not site.has("goods") and not site.has("pending"),"Cold counter "+id)
  check(b.nearby(site.point)==id and b.relocate(site.base)==site.point and site.wall.get_meta("bazaar")==id,"Location "+id)
  check(site.open and not site.shutter.visible and site.signboard.text==b.ROW[id][1],"Fascia "+id)
 g.mins=1290.
 tick(START)
 for site in b.sites.values():check(not site.open and site.shutter.visible,"Closing while away")
 g.mins=b.JOB.grocery[0]
 tick(START)
 check(b.describe("grocery",g.mins).current=="Lunch break","Clock advances before body construction")
 var grocery=b.sites.grocery
 var approach=grocery.point+Vector3.RIGHT*(b.PREPARE-1.)
 for i in 2:
  await process_frame
  tick(approach)
 check(grocery.has("pending"),"Partial rig warming")
 await process_frame
 tick(AWAY)
 check(not grocery.has("pending") and grocery.part==b.Part.STOCK,"Cancel a partial rig on a detour")
 tick(START)
 for step in range(1,b.Part.READY+1):
  await process_frame
  tick(approach)
  tick(approach)
  check(grocery.part==step,"Only one warm-up step per rendered frame")
  check(g.b.vertices.is_empty() and not g.b.anatomical,"Shared builder released")
  if grocery.has("pending"):check(not grocery.pending.root.is_visible_in_tree(),"No partial bodies")
 check(grocery.keeper.root.visible and grocery.goods.visible,"First counter ready on approach")
 var grocer=grocery.keeper.root
 tick(START)
 tick(grocery.point)
 check(grocer==grocery.keeper.root and grocery.duty==b.Duty.CUSTOMER,"Immediate return and customer priority")
 var far=b.counter(g,"repair")
 check(far.has("keeper") and far.has("prop"),"Direct handover before physics tick")
 var exchange=Node3D.new()
 exchange.name="Exchange"
 far.shell.add_child(exchange)
 for i in b.sites.size():
  await process_frame
  tick(AWAY)
 check(far.has("keeper") and not grocery.has("keeper"),"Active exchange holds its own rig")
 exchange.free()
 var first={}
 var count=0
 var loops=10 if OS.get_cmdline_user_args().has("--market-stress") else 2
 for visit in loops:
  g.mins=630.+visit
  g.village_clock.sync(g.mins)
  tick(Vector3(-58.,0.,7.))
  for id in b.sites:
   var site=b.sites[id]
   check(site.open and site.has("keeper") and site.goods.visible and site.display.mesh!=null,"Market arrival "+id)
   var identity=[site.keeper.phase,site.keeper.profile]
   if visit==0:first[id]=identity
   check(first[id]==identity,"Same keeper on return "+id)
  check(b.clock_hands.size()==6,"Three wall dials")
  check(g.village_clock.faces.filter(func(f):return f.where=="counter").size()==12,"Twelve live counter dials")
  var hand=b.clock_hands[1].node
  check(hand.basis.is_equal_approx(Basis(Vector3.BACK,-TAU*fmod(g.mins,60.)/60.)),"Current time on arrival")
  if visit==0:count=g.get_node("West Bazaar").find_children("*","",true,false).size()
  check(g.get_node("West Bazaar").find_children("*","",true,false).size()==count,"No duplicate display nodes")
  for i in b.sites.size():
   await process_frame
   tick(AWAY)
  for site in b.sites.values():check(not site.has("keeper") and not site.has("goods"),"Released beyond return range")
  check(b.clock_hands.is_empty() and g.village_clock.faces.is_empty(),"No retained clocks")
 check(g.cast.is_empty() and before==g.rng.state,"Cast indices and simulation random state preserved")
 print("West Bazaar, ",loops," returns, ",errors," failures")
 quit(1 if errors else 0)
