extends SceneTree
# Exercise the actual scene, input dispatcher, cast, vehicle grid and saves.
var errors=0
var g
var b
var h
const DT=1./30.
func _initialize():run.call_deferred()
func check(ok,msg):
 if not ok:
  errors+=1
  if errors<14:printerr("FAIL ",msg)

func advance(seconds):
 for i in ceili(seconds/DT):b.tick(g,DT)

func until(name,seconds=35.):
 for i in ceili(seconds/DT):
  if b.phase==name:return true
  b.tick(g,DT)
 check(false,"expected %s, saw %s at %s"%[name,b.phase,h.cart.position])
 return false

func start_delivery(day):
 b._sleep()
 g.day=day
 g.actor.position=h.VISIT
 h.to_shop=true
 h.distance=h.SHOP
 h.speed=0.
 h.handled=0
 h.stopped=true
 h.lift=0.
 b.tick(g,DT)
 h.handled=3
 h.lift=0.
 h._place()
 b.people.porter.root.position=h.station()
 b.tick(g,DT)
 until("lost",1.)

func choose_pouch(i):
 g.actor.position=h.VISIT
 g.update_prompt()
 check(g.active=="Market beat" and "pouch" in g.prompt,"missing pouch interaction: "+g.prompt)
 if g.active!="Market beat":return
 g.interact()
 check(g.actions.size()==3,"pouch actions")
 g.choose(i)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 b=g.market_beat
 h=b.haul
 g.mode="foot"
 g.day=1
 g.mins=940.
 g.cash=50
 g.actor.position=h.VISIT
 var state=g.rng.state
 b.tick(g,DT)
 check(b.working and h.cart.visible and h.collider.collision_layer==4,"start day shift")
 check(g.rng.state==state,"unchanged seed")
 g.traffic_brain.observe(g,g.actor.position,false)
 check(g.traffic_brain.by_body.has(h.cart),"visible to other drivers")
 g.actor.position=h.cart.to_global(Vector3(0.,0.,-3.3))
 advance(1.9)
 check(h.speed==0. and h.cart.to_local(g.actor.position).z< -2.96,"stop short of player")
 g.actor.position=h.VISIT
 advance(2.)
 check(h.speed>1. and h.cart.visible,"restart once clear")
 var peak=0.
 var worst=0.
 for i in 720:
  b.tick(g,DT)
  if h.lift>0.:
   var sack=h.art.sacks[h.PARTS[h.handled]]
   var worker=b.people.porter
   peak=maxf(peak,sack.global_position.y)
   if h.lift/h.CHANGE>.13 and h.lift/h.CHANGE<.88:
    for j in 2:
     var hand=worker.hands[j].global_position
     var grip=sack.global_position+worker.root.global_basis*Vector3((2*j-1)*.19,.235,.08)
     worst=maxf(worst,hand.distance_to(grip))
  if b.phase=="lost":break
 check(b.phase=="lost" and h.deliveries==1,"unload and drop")
 check(peak>1.35 and worst<.155,"sacks clear rails with two hands, worst gap "+str(worst))
 check(h.stock.slice(0,3).all(func(s):return s.visible) and h.art.sacks.all(func(s):return not s.visible),"actual freight on stand")
 check(b.purse.visible and b.purse.position.distance_to(b.DROP)<.001,"pouch on ground")
 choose_pouch(0)
 check(g.cash==52 and b.result=="returned" and g.social.trust(b.CARTER)>0,"tip and memory")
 b._return_pay(g)
 check(g.cash==52,"no duplicate reward")
 var empty=false
 var reload0=false
 var closest=10.
 # Include the laden village journey as well as the original yard work.
 # No motor controllers run in this porter test. Retire the one-off
 # frozen roster. npc10_cart runs the whole route with moving traffic.
 g.traffic_brain.space.clear()
 g.traffic_brain.by_body.clear()
 var away=false
 for i in ceili((87.+h.route.length/1.01)/DT):
  b.tick(g,DT)
  if not h.stopped and not h.to_shop and h.speed>.5:empty=true
  if h.to_shop and not h.stopped and h.art.sacks[8].visible:reload0=true
  if h.cart.position.x>50.:away=true
  var q=h.cart.to_local(b.people.porter.root.position)
  var margin=maxf(absf(q.z)-2.6,absf(q.x)-.92)
  closest=minf(closest,margin)
  if h.deliveries==2:break
 advance(.4)
 check(closest>.19,"porter walked through moving team "+str(closest))
 check(away,"reloaded cart crossed the river before returning")
 check(empty and reload0 and h.deliveries==2 and b.phase=="rounds","empty journey, reload, no duplicate event")
 start_delivery(2)
 choose_pouch(1)
 check(b.owed==8 and g.cash==60 and g.social.trust(b.CARTER)<=0,"taking money opens a complaint")
 var path="user://test-market-ledger.json"
 g.save_game(path)
 b.owed=0
 g.cash=1
 g.load_game(path)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 check(b.owed==8 and g.cash==60,"saving doesn't clear a complaint")
 g.actor.position=h.VISIT
 advance(10.)
 check(g.cash==50 and b.owed==0 and b.result=="settled","pursuit and one fine")
 start_delivery(3)
 b.people.officer.root.position=Vector3(-46.,0.,5.97)
 g.actor.position=b.people.officer.root.position+Vector3.RIGHT*.85
 g.update_prompt()
 check(g.active=="Market beat","can approach constable")
 if g.active=="Market beat":
  g.interact()
  g.choose(0)
 check(b.phase=="collect" and b.reported,"report a dropped pouch")
 until("pickup",6.)
 advance(.9)
 check(b.purse.position.distance_to(b.people.hand(b.people.officer))<.01,"constable takes pouch")
 until("rounds",12.)
 check(b.result=="reported" and not b.purse.visible,"pouch returned to driver")
 start_delivery(4)
 advance(9.6)
 b.people.officer.root.position=Vector3(-60.,0.,5.97)
 until("flee",5.)
 advance(1.2)
 check(b.purse.position.distance_to(b.people.hand(b.people.porter))<.01,"porter carries pouch")
 g.actor.position=h.VISIT
 g.update_prompt()
 check("constable" in g.prompt,"witness intervention")
 if g.active=="Market beat":g.interact()
 until("stop",10.)
 until("statement",16.)
 advance(.3)
 check(b.people.officer.work_props[0].visible,"statement written")
 until("rounds",6.)
 check(b.result=="reported" and not b.purse.visible,"pursuit resolved")
 start_delivery(5)
 advance(9.6)
 b.people.officer.root.position=Vector3(-61.,0.,5.97)
 until("flee",5.)
 until("rounds",24.)
 check(b.result=="recovered" and not b.purse.visible,"unattended incident resolves")
 g.actor.position=Vector3(120.,0.,10.)
 b.tick(g,DT)
 check(not b.working and h.collider.collision_layer==0 and not h.cart.visible and not b.people.officer.root.visible,"distance culling")
 g.actor.position=h.VISIT
 g.mins=1080.
 b.tick(g,DT)
 check(not b.working,"market closes")
 g.day+=1
 g.mins=360.
 b.tick(g,DT)
 check(b.working,"morning shift")
 print("Market beat: transfer gap ",worst," porter clearance ",closest," errors ",errors)
 quit(int(errors>0))
