extends SceneTree
# Exercise the live case ledger with real sight rays. The patrol travel and
# response animations have separate tests. Here we own the arrival times.
const Cases=preload("res://road_cases.gd")
const Memory=preload("res://village_memory.gd")
const PERSON="home/28/1"
class Village extends Node3D:
 var actor=Node3D.new()
 var hero={"root":actor}
 var mode="foot"
 var board={}
 var day=4
 var mins=600.
 var cash=30
 var active=""
 var prompt=""
 var dialogue=""
 var actions=[]
 var cast=[]
 var loan={"active":false}
 var presence={"rows":[]}
 var market_beat={"working":false,"owed":0}
 var households={"visible":[]}
 var social=Memory.new()
 var notice=""
 var writes=0
 func message(line,_t=2.):notice=line
 func save_game():writes+=1
 func finished(line):
  message(line)
  save_game()
 func menu(line,options):
  dialogue=line
  actions=options
 func stay():pass

class Station:
 var desk=Vector3(40.,0.,4.)
 var entry=Vector3(40.,0.,3.)
 var officer=Node3D.new()
 var phase="station"
 var at_scene=false
 var calls=[]
 var recalls=0
 func dispatch(_g,at):
  calls.append(at)
  phase="driving"
 func recall(_g):
  recalls+=1
  at_scene=false
  phase="station"

class People:
 const FALL=preload("res://pedestrian_response.gd").FALL
 var injured=null
 var assisted=0
 var startled=0
 func active(node):return node==injured
 func can_help(node):return active(node)
 func startle(_g,_node,_at):startled+=1
 func help(_g,node):
  if not active(node):return false
  assisted+=1
  injured=null
  return true

var g=Village.new()
var art=Node3D.new()
var victim=Node3D.new()
var witness=Node3D.new()
var unit=Station.new()
var people=People.new()
var system={"station":unit,"people":people}
var ledger=Cases.new()
var errors=0
var checks=0
func _initialize():run.call_deferred()
func check(ok,label):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",label)

func restore():
 var data=JSON.parse_string(JSON.stringify(ledger.snapshot()))
 ledger=Cases.new()
 ledger.restore(data)

func custody():
 var cases=Cases.new()
 var prior={"kind":"Pedestrian","x":0.,"z":0.,"fee":16,"filed":true}
 cases.restore({"grace":21.,"cases":[prior]})
 check(cases.open_cases[0].surrendered,"legacy save during release")
 cases.restore({"grace":0.,"cases":[prior]})
 check(not cases.open_cases[0].surrendered,"filing alone is not a surrender")
 cases.surrender()
 cases.restore(JSON.parse_string(JSON.stringify(cases.snapshot())))
 var old=cases.open_cases[0]
 var count=unit.calls.size()
 cases.tick(g,system,180.)
 check(old.fee==16 and old.surrendered and cases.assigned==-1 and unit.calls.size()==count,"debt survives without patrol")
 cases.open(g,system,"Cart damage",Vector3.ZERO,7.,null,art,true,false)
 var newer=cases.open_cases.back()
 cases.tick(g,system,3.2)
 check(cases.assigned==newer.id and unit.calls.size()==count+1,"only new offense prompts dispatch")
 cases.surrender()
 unit.recall(g)
 cases.tick(g,system,300.)
 check(cases.assigned==-1 and newer.surrendered and unit.calls.size()==count+1,"no redispatch of old or new case after surrender")

func owner_note():
 ledger.open(g,system,"Property damage",Vector3.ZERO,8.,null,art,true)
 var row=ledger.open_cases[0]
 check(not row.witness and ledger.snapshot().cases.is_empty(),"unseen property damage")
 ledger.tick(g,system,5.)
 check(unit.calls.is_empty(),"no automatic dispatch without a witness")
 check(ledger.prompt(g,system) and ledger.option=="note" and g.prompt=="Leave contact details","leave contact details for the owner")
 var initial=row.fee
 ledger.use(g,system)
 check(not row.reported and not row.helped and row.fee==initial,"a note does not self-report")
 check(not ledger.prompt(g,system),"no repeat exchange prompt")
 restore()
 row=ledger.open_cases[0]
 check(row.get("exchanged",false) and not row.helped and not row.reported,"pending owner claim survives reload")
 ledger.tick(g,system,3.1)
 check(unit.calls==[Vector3.ZERO],"owner claim dispatches once")
 g.actor.position=unit.desk
 ledger.tick(g,system,2.)
 check(not row.left and row.fee==initial,"leaving contact details prevents hit-and-run")
 ledger.use(g,system)
 check(g.actions[0][0].contains("compensation"),"settle at desk")
 g.actions[0][1].call()
 check(ledger.open_cases.is_empty() and unit.recalls==1 and g.cash==30-initial,"payment recalls patrol")

func hit_and_run():
 g.actor.position=Vector3.ZERO
 var initial=g.cash
 var paid=ledger.paid_total
 var count=unit.calls.size()
 ledger.open(g,system,"Pedestrian",Vector3.ZERO,1.2,victim,art,true)
 check(ledger.open_cases.is_empty(),"low speed stumble is not a case")
 ledger.open(g,system,"Pedestrian",Vector3.ZERO,10.,victim,art,true)
 var c=ledger.open_cases[0]
 check(c.witness and g.social.recalled(PERSON,"disrupted",g.day),"struck resident remembers incident")
 var base=c.fee
 ledger.tick(g,system,.5)
 g.actor.position=Vector3(28.,0.,0.)
 ledger.tick(g,system,1.)
 check(c.left and c.fee==base+6 and g.cash==initial,"surcharge once, no automatic debit")
 check(g.social.recalled(Cases.POLICE,"disrupted",g.day),"police memory")
 ledger.tick(g,system,1.)
 check(unit.calls.size()==count,"no dispatch before report")
 for i in 40:ledger.tick(g,system,.1)
 check(unit.calls.size()==count+1 and c.reported and c.fee==base+6,"single dispatch and surcharge")
 unit.at_scene=true
 unit.officer.position=g.actor.position
 g.cash=2
 ledger.use(g,system)
 check(g.dialogue.contains("Left the scene"),"surcharge disclosed")
 g.actions[0][1].call()
 check(g.cash==0 and c.fee==base+4 and ledger.paid_total==paid+2,"partial payment")
 ledger.tick(g,system,28.)
 check(c.filed and ledger.assigned==-1 and not unit.at_scene,"unpaid case filed when patrol returns")
 restore()
 check(ledger.open_cases.size()==1 and ledger.paid_total==paid+2,"reload outstanding case")
 c=ledger.open_cases[0]
 check(c.victim==null and c.victim_id==PERSON and c.left and c.filed,"reload stable identity and state")
 g.actor.position=unit.desk
 ledger.tick(g,system,4.)
 check(c.fee==base+4 and unit.calls.size()==count+1,"reload cannot levy or dispatch twice")
 g.cash=50
 ledger.use(g,system)
 var settle=g.actions[0][1]
 settle.call()
 settle.call()
 check(g.cash==50-base-4 and ledger.paid_total==paid+base+6,"stale payment cannot debit twice")
 restore()
 check(ledger.open_cases.is_empty() and ledger.paid_total==paid+base+6,"closed case remains closed")

func witness_report():
 var initial=g.cash
 var count=unit.calls.size()
 g.actor.position=Vector3.ZERO
 ledger.open(g,system,"Vehicle damage",Vector3.ZERO,8.,null,art,true)
 var c=ledger.open_cases[0]
 var base=c.fee
 ledger.tick(g,system,3.1)
 check(c.reported and not c.left and unit.calls.size()==count+1,"other driver raises the alarm")
 check(ledger.prompt(g,system) and ledger.option=="exchange" and g.prompt=="Exchange contact details","driver can exchange details after a witness reports")
 g.actor.position=Vector3.RIGHT*28.
 ledger.tick(g,system,.1)
 check(c.left and c.fee==base+6,"witness report alone does not exempt a fleeing driver")
 unit.phase="station"
 restore()
 c=ledger.open_cases[0]
 ledger.tick(g,system,3.1)
 ledger.tick(g,system,3.1)
 check(c.left and c.fee==base+6 and unit.calls.size()==count+2,"active case resumes once after reload")
 g.actor.position=unit.desk
 ledger.use(g,system)
 g.actions[0][1].call()
 check(ledger.open_cases.is_empty() and g.cash==initial-base-6,"pay once after reload")

func aid():
 g.actor.position=Vector3.ZERO
 people.injured=victim
 ledger.open(g,system,"Pedestrian",Vector3.ZERO,10.,victim,art,true)
 var c=ledger.open_cases[0]
 var base=c.fee
 check(ledger.prompt(g,system) and ledger.option=="help","aid takes priority over reporting")
 ledger.use(g,system)
 check(people.assisted==1 and c.helped and not c.reported and c.fee==base-3,"one aid discount without reporting")
 check(not g.notice.contains("report") and not ledger.prompt(g,system),"aid never claims a report or repeats the action")
 check(g.social.recalled(PERSON,"helped",g.day),"victim remembers assistance")
 g.actor.position=unit.desk
 ledger.tick(g,system,3.1)
 check(c.reported and not c.left and c.fee==base-3,"the victim can still complain after aid without a surcharge")
 ledger.use(g,system)
 g.actions[0][1].call()
 check(ledger.open_cases.is_empty(),"settled after helping")

func driver_at_scene():
 var calls=unit.calls.size()
 g.actor.position=Vector3.ZERO
 people.injured=victim
 ledger.open(g,system,"Pedestrian",Vector3.ZERO,7.,victim,art,true)
 var c=ledger.open_cases[0]
 g.actor.position=Vector3.RIGHT*2.
 check(not ledger.prompt(g,system),"out of reach of a fallen pedestrian, no prompt to report or exchange")
 ledger.tick(g,system,3.2)
 g.actor.position=Vector3.ZERO
 check(g.notice.contains("complaint"),"dispatch identifies the complaint")
 check(c.reported and ledger.prompt(g,system) and ledger.option=="help","aid remains available after a complaint")
 people.injured=null
 victim.position=Vector3.RIGHT*5.
 check(not ledger.prompt(g,system),"no interaction at an abandoned pedestrian crash site")
 victim.position=Vector3.ZERO
 check(ledger.prompt(g,system) and ledger.option=="exchange","driver meets recovered pedestrian during search")
 var fee=c.fee
 ledger.use(g,system)
 check(c.reported and c.exchanged and c.fee==fee and not ledger.prompt(g,system),"exchange keeps the existing case and clears the prompt")
 g.actor.position=unit.desk
 ledger.tick(g,system,2.)
 check(not c.left and unit.calls.size()==calls+1,"no second dispatch or leaving penalty after exchange")
 ledger.use(g,system)
 g.actions[0][1].call()
 check(ledger.open_cases.is_empty(),"driver can pay original compensation")

func bystander():
 var calls=unit.calls.size()
 g.actor.position=Vector3.ZERO
 ledger.open(g,system,"Vehicle damage",Vector3.ZERO,7.,null,art,false)
 var c=ledger.open_cases[0]
 check(ledger.prompt(g,system) and ledger.option=="report" and g.prompt=="Report the accident","bystander can report an unreported crash")
 ledger.use(g,system)
 check(c.reported and not c.get("exchanged",false) and not ledger.prompt(g,system),"one witness report without exchanging details")
 ledger.tick(g,system,.1)
 check(unit.calls.size()==calls+1 and not ledger.prompt(g,system),"dispatch without duplicate prompt")
 ledger.tick(g,system,126.)
 check(ledger.open_cases.is_empty(),"witness-only case closes")

func parked_vehicle():
 g.cash=30
 g.actor.position=Vector3.ZERO
 witness.rotation.y=0.
 witness.show()
 ledger.open(g,system,"Vehicle damage",Vector3.ZERO,7.,null,art,true,false)
 witness.hide()
 restore()
 check(ledger.prompt(g,system) and ledger.option=="note","unoccupied vehicle keeps its owner-note prompt across reload")
 ledger.use(g,system)
 check(not ledger.open_cases[0].reported and not ledger.prompt(g,system),"driver leaves details without reporting")
 ledger.tick(g,system,3.1)
 g.actor.position=unit.desk
 ledger.use(g,system)
 g.actions[0][1].call()
 check(ledger.open_cases.is_empty(),"witnessed damage to a parked vehicle can still be settled")
 g.actor.position=Vector3.ZERO
 ledger.open(g,system,"Cart damage",Vector3.ZERO,7.,null,art,true,false)
 check(ledger.prompt(g,system) and ledger.option=="exchange","the bullock cart has a driver")
 ledger.use(g,system)
 check(not ledger.open_cases[0].reported and not ledger.prompt(g,system),"exchanging details is separate from a complaint")
 ledger.tick(g,system,3.1)
 check(ledger.open_cases[0].reported,"cart driver can still complain")
 g.actor.position=unit.desk
 ledger.use(g,system)
 g.actions[0][1].call()
 check(ledger.open_cases.is_empty(),"cart driver compensated")

func other_driver():
 var money=g.cash
 var paid=ledger.paid_total
 g.actor.position=Vector3.ZERO
 var count=unit.calls.size()
 ledger.open(g,system,"Vehicle damage",Vector3.ZERO,7.,null,art,false)
 ledger.open(g,system,"Cart damage",Vector3.RIGHT*4.,8.,null,art,false)
 ledger.tick(g,system,3.2)
 check(unit.calls.size()==count+1 and ledger.open_cases.size()==2,"only one case per patrol")
 unit.at_scene=true
 unit.officer.position=Vector3.ZERO
 ledger.use(g,system)
 check(g.actions[0][0].contains("statement"),"witness can give statement")
 g.actions[0][1].call()
 ledger.tick(g,system,.1)
 check(ledger.open_cases.size()==1 and unit.calls.size()==count+2,"queue releases next case")
 ledger.tick(g,system,126.)
 check(ledger.open_cases.is_empty() and ledger.assigned==-1,"unreachable patrol returns")
 check(g.cash==money and ledger.paid_total==paid,"no charge for witnessing a collision")

func police_desk():
 g.actor.position=unit.desk
 var cases=Cases.new()
 var rows=[
  {"id":9,"kind":"Pedestrian","day":1,"x":0.,"z":0.,"fee":12,"surrendered":true},
  {"id":15,"kind":"Vehicle damage","day":2,"x":4.,"z":0.,"fee":11,"left":true},
  {"id":22,"kind":"Cart damage","day":3,"x":6.,"z":0.,"fee":9,"surrendered":true}]
 cases.restore({"next":27,"cases":rows})
 g.cash=32
 cases.use(g,system)
 check(g.dialogue.begins_with("Accident report  #9") and g.dialogue.contains("Day 1") and g.dialogue.contains("Released")
  and g.dialogue.contains("injured pedestrian") and g.dialogue.contains("This report ₹12")
  and g.dialogue.contains("All 3 reports ₹32") and g.dialogue.contains("Wallet ₹32"),"show the selected report, recipient, total and wallet")
 check(g.actions[1][0].contains("Pay all 3 reports") and g.actions[1][0].contains("₹32"),"one payment for all three reports")
 var old_all=g.actions[1][1]
 g.actions[0][1].call()
 old_all.call()
 check(g.cash==20 and cases.paid_total==12 and g.notice.contains("Paid ₹12") and g.notice.contains("#9 closed")
  and g.notice.contains("2 reports left (₹20)"),"receipt explains the different outstanding amount")
 cases.use(g,system)
 var stale=g.actions[1][1]
 cases.restore(JSON.parse_string(JSON.stringify(cases.snapshot())))
 stale.call()
 check(g.cash==20 and cases.paid_total==12 and cases.next_id==27 and cases.open_cases[0].id==15 and cases.open_cases[1].id==22,
  "reload keeps report numbers and rejects a stale payment")
 cases.use(g,system)
 check(g.dialogue.contains("vehicle owner  ·  ₹5") and g.dialogue.contains("Left the scene  ·  ₹6 fine") and g.dialogue.contains("This report ₹11"),
  "separate the owner's claim and the fine")
 var payment=g.actions[1][1]
 g.cash=19
 payment.call()
 check(g.cash==19 and cases.open_cases.size()==2 and cases.paid_total==12,"insufficient funds never cause a partial bulk charge")
 cases.use(g,system)
 check(g.actions.size()==2 and g.actions[1][0]=="Leave","hide pay all if the wallet is short")
 g.cash=20
 cases.use(g,system)
 payment=g.actions[1][1]
 payment.call()
 payment.call()
 check(g.cash==0 and cases.open_cases.is_empty() and cases.paid_total==32 and g.notice.contains("Paid ₹20") and g.notice.contains("No reports due"),
  "pay the exact balance once and confirm no further reports")
 cases.restore(cases.snapshot())
 check(cases.next_id==27,"paid reports do not free their numbers")
 cases.restore({"cases":[rows[1],{"kind":"Cart damage","x":1.,"z":1.,"fee":3,"reported":false}]})
 cases.use(g,system)
 var writes=g.writes
 g.actions[0][1].call()
 check(g.dialogue.contains("Wallet empty") and not g.actions[0][0].contains("₹0") and not g.notice.contains("paid")
  and g.writes==writes and cases.paid_total==0,"an empty wallet never produces a zero payment")
 g.cash=9
 cases.use(g,system)
 check(g.actions[0][0].contains("Pay ₹9 now") and g.actions[0][0].contains("₹2 still due"),"preview partial payment and remainder")
 var part=g.actions[0][1]
 part.call()
 g.cash=9
 part.call()
 check(g.cash==9 and cases.paid_total==9 and cases.open_cases[0].fee==2 and g.notice.contains("Paid ₹9"),"repeating a partial payment cannot charge a refilled wallet")
 cases.restore(cases.snapshot())
 cases.use(g,system)
 check(g.dialogue.contains("₹2 fine due") and not g.dialogue.contains("₹6") and g.actions.size()==2,
  "show the remaining fine only, exclude the unreported claim")

func run():
 root.add_child(g)
 for n in [g.actor,unit.officer,art,victim,witness]:g.add_child(n)
 g.households.visible=[{"m":{"root":victim},"id":PERSON}]
 g.presence.rows=[{"root":witness}]
 witness.position=Vector3(0.,0.,6.)
 var wall=StaticBody3D.new()
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=Vector3(3.,3.,.32)
 wall.add_child(shape)
 g.add_child(wall)
 wall.position=Vector3(0.,1.5,3.)
 await physics_frame
 check(not ledger._seen(g,system,Vector3.ZERO,null,art),"wall occludes witness")
 wall.queue_free()
 await physics_frame
 check(ledger._seen(g,system,Vector3.ZERO,null,art),"witness sees clear road")
 witness.rotation.y=PI
 check(not ledger._seen(g,system,Vector3.ZERO,null,art),"behind witness")
 witness.hide()
 ledger.open(g,system,"Vehicle damage",Vector3.ZERO,8.,null,art,true,false)
 var parked=ledger.open_cases[0]
 var fee=parked.fee
 g.actor.position=Vector3.RIGHT*28.
 ledger.tick(g,system,4.)
 check(not parked.witness and not parked.left and parked.fee==fee and unit.calls.is_empty(),"unseen parked vehicle cannot report or fine a driver")
 ledger.tick(g,system,46.)
 check(ledger.open_cases.is_empty(),"unreported damage expires")
 ledger.restore({"paid":[],"next":{},"cases":[{"kind":"Cart damage","fee":6,"x":"bad","z":0}]})
 check(ledger.open_cases.is_empty() and ledger.paid_total==0,"ignore malformed saved cases")
 g.actor.position=Vector3.ZERO
 owner_note()
 hit_and_run()
 witness_report()
 aid()
 driver_at_scene()
 bystander()
 parked_vehicle()
 other_driver()
 custody()
 police_desk()
 print("Road cases ",checks," checks, ",errors," failures")
 quit(int(errors>0))
