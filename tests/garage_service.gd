extends SceneTree
const Garage=preload("res://garage_service.gd")
class Village extends Node3D:
 var mode="foot"
 var board={}
 var pos=Vector3(-77.,0.,7.)
 var mins=622.
 var cash=81
 var bazaar=preload("res://bazaar.gd").new()
 var stalls=preload("res://trading.gd").new()
 var loan=preload("res://loan.gd").new()
 var motor=preload("res://powertrain.gd").new()
 var jeep=RigidBody3D.new()
 var riding=preload("res://riding.gd").new()
 var damage=preload("res://damage.gd").new()
 var bicycle=Node3D.new()
 var dialogue=""
 var actions=[]
 var saves=0
 func menu(line,options):
  dialogue=line
  actions=options
 func message(_line,_time=0.):pass
 func finished(_line):saves+=1

var failures=0
func check(ok,label):
 if not ok:
  failures+=1
  printerr("FAIL ",label)
func _initialize():run.call_deferred()

func run():
 var g=Village.new()
 root.add_child(g)
 g.bazaar.sites.repair={"point":g.pos}
 g.add_child(g.jeep)
 g.add_child(g.bicycle)
 g.damage.setup(g)
 var scooter={"kind":"scooter","label":"Chetak","state":"park","spec":g.riding.SPECS.scooter,"fuel":0.,"art":Node3D.new()}
 g.riding.machines.append(scooter)
 g.add_child(scooter.art)
 scooter.art.position=g.bazaar.BAY
 g.damage.records.scooter={"wear":.62,"side":1.,"rear":false,"fire":0.}
 g.stalls.open(g,"repair")
 check(g.actions[0][0].contains("Rs 6"),"existing repair")
 g.actions[0][1].call()
 check(g.cash==75 and scooter.fuel==scooter.spec.tank and g.damage.records.is_empty(),"service, refuel and collect once")
 scooter.art.position=Vector3.ZERO
 for slot in g.damage.Ends:
  g.damage.records[slot]={"wear":.48,"parts":{"wheel":true}}
  check(Garage.label(g,slot)!="" and Garage.quote(g,slot,false).text.contains("Wheel"),slot+" named inspection")
 g.damage.records.taxi_2={"wear":.59,"parts":{"lamp_l":true,"radiator":true}}
 g.damage.records.npc_375={"wear":.8,"transient":true}
 g.damage.records.unit={"wear":.97,"transient":true}
 g.loan.saved.taxi_2=[1.,.05,124.,.01,false,true]
 g.stalls.open(g,"repair")
 g.actions[-1][1].call()
 var count=0
 for i in 5:
  check(g.actions.size()<=5,"paged for phones")
  for option in g.actions:
   if option[0].contains("% damage"):count+=1
  g.actions[-2][1].call()
 check(count==g.damage.Ends.size()+1,"player slots without transient traffic")
 g.stalls.inspect_repair(g,"taxi_2",0)
 check(g.dialogue.contains("Salim") and g.dialogue.contains("Left lamp") and g.dialogue.contains("Radiator") and g.dialogue.contains("Call-out"),"named separate invoice")
 var pay=g.actions[0][1]
 g.cash=2
 pay.call()
 check(g.saves==1 and g.cash==2,"decline unaffordable")
 g.cash=72
 g.mins=19.*60.
 pay.call()
 check(g.saves==1 and g.cash==72,"no charge after closing")
 g.mins=510.
 pay.call()
 pay.call()
 check(g.saves==2 and g.cash==60 and g.damage.records.has("taxi") and not g.damage.records.has("taxi_2"),"pay only once for exact slot")
 check(g.loan.saved.taxi_2==[42.,1.,32.,1.,false,true],"service returned taxi without overwriting lights or gearbox")
 g.bicycle.position=g.bazaar.BAY
 g.stalls.open(g,"repair")
 g.actions[0][1].call()
 check(not g.damage.records.has("bike"),"bicycle repair")
 print("Garage service failures ",failures)
 quit(int(failures>0))
