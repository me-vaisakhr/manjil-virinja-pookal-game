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

func reporting():
 ledger.open(g,system,"Property damage",Vector3.ZERO,8.,null,art,true)
 var row=ledger.open_cases[0]
 check(not row.witness and ledger.snapshot().cases.is_empty(),"unseen property damage")
 ledger.tick(g,system,5.)
 check(unit.calls.is_empty(),"no automatic dispatch without a witness")
 check(ledger.prompt(g,system) and ledger.option=="report","report from the scene")
 var initial=row.fee
 ledger.use(g,system)
 check(row.reported and not row.helped and row.fee==initial,"report is distinct from giving aid")
 check(not ledger.prompt(g,system),"no repeat exchange prompt")
 restore()
 row=ledger.open_cases[0]
 check(row.get("exchanged",false) and not row.helped,"reported details survive reload")
 ledger.tick(g,system,.1)
 check(unit.calls==[Vector3.ZERO],"manual report dispatches once")
 g.actor.position=unit.desk
 ledger.tick(g,system,2.)
 check(not row.left and row.fee==initial,"reporting before leaving prevents hit-and-run")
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
 check(ledger.prompt(g,system) and ledger.option=="report","can still exchange details after a witness reports")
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
 check(people.assisted==1 and c.helped and c.reported and c.fee==base-3,"one aid discount and report")
 check(g.social.recalled(PERSON,"helped",g.day),"victim remembers assistance")
 g.actor.position=unit.desk
 ledger.tick(g,system,3.1)
 check(not c.left and c.fee==base-3,"no surcharge after aid")
 ledger.use(g,system)
 g.actions[0][1].call()
 check(ledger.open_cases.is_empty(),"settled after helping")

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
 reporting()
 hit_and_run()
 witness_report()
 aid()
 other_driver()
 print("Road cases ",checks," checks, ",errors," failures")
 quit(int(errors>0))
