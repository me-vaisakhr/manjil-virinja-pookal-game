extends SceneTree

# godot --headless --path . --script res://bodywork_checks.gd
# Mount real fleet geometry in an isolated scene so no save or shared
# traffic simulation is required to check attachment, cargo and release.
const Fleet=preload("res://fleet.gd")
const Bodywork=preload("res://bodywork.gd")
const Service=preload("res://service_bay.gd")
class FakeLoan:
 var art
 var key=""
 var slot
 var bay
 var active=false
 var body
 func near():return body!=null and not active
 func service_near():return false
 func stopped():return true
class FakePassenger:
 var busy=false
 func locked(key):return busy
 func candidate():return false
class Trial extends Node3D:
 var loan=FakeLoan.new()
 var jeep_art
 var jeep={"linear_velocity":Vector3.ZERO}
 var bodywork=Bodywork.new()
 var actor=Node3D.new()
 var passengers=FakePassenger.new()
 var board={}
 var active=""
 var prompt=""
 var mode="foot"
 var fruit=3
 var actions=[]
 var bonnet=false
 var contacts=preload("res://foley.gd").new()
 var muted=true
 func message(a,b=0.):pass
 func save_game():pass
 func menu(a,b):actions=b
func _initialize():
 # Assert stops the current method, keep a failing process from hanging.
 create_timer(20.).timeout.connect(func():quit(1))
 run.call_deferred()

func run():
 var g=Trial.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.jeep_art=Fleet.mount(g,"jeep")
 g.jeep_art.position=Vector3(9.,0.,0.)
 var work=g.bodywork
 work.setup(g)
 var loan=g.loan
 for key in ["taxi","saloon","auto","pinkauto"]:
  loan.art=Fleet.mount(g,key)
  loan.body=loan.art
  loan.slot=key
  loan.key=key
  work.tick(g,.1)
  if key in ["taxi","saloon"]:
   var original=loan.art.get_node("Body/paint").mesh
   var other=Fleet.mount(g,key)
   var original_other=other.get_node("Body/paint").mesh
   var tail=work.Boot.REAR[key]
   g.actor.position=loan.art.to_global(Vector3(.39,-.4,-tail-.6))
   assert(work.prompt(g) and g.active=="Bodywork")
   assert(work.control(g,KEY_E) and work.boot!=null)
   assert(not work.can_enter(g))
   assert(work.control(g,KEY_O) and loan.bay==null)
   var lid=work.boot.lid
   var tip=lid.to_local(Vector3(0,.226,-tail-.066))
   var count=0
   for obj in work.boot.pieces:
    count+=obj.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()
   print(key," lid faces ",count/3)
   assert(count>14000)
   assert(loan.art.get_node("Body/paint").mesh!=original)
   assert(other.get_node("Body/paint").mesh==original_other)
   other.free()
   for original_part in work.boot.originals:
    var material=original_part[1].surface_get_material(0)
    var sum=original_part[2].surface_get_array_index_len(0)
    for obj in work.boot.pieces:
     if obj.mesh.surface_get_material(0)==material:sum+=obj.mesh.surface_get_array_index_len(0)
    assert(sum==original_part[1].surface_get_array_index_len(0))

   for j in 60:work.tick(g,1./60.)
   assert(lid.to_global(tip).y>.99 and lid.rotation.x>1.2)
   work.interact(g)
   g.actions[0][1].call()
   assert(g.fruit==2 and work.snapshot()[key]==1 and work.boot.fruit[0].visible)
   work.restore(JSON.parse_string(JSON.stringify(work.snapshot())))
   work.interact(g)
   g.actions[1][1].call()
   assert(g.fruit==3 and not work.snapshot().has(key) and not work.boot.fruit[0].visible)
   work.control(g,KEY_B)
   for j in 60:work.tick(g,1./60.)
   assert(not work.boot and loan.art.get_node("Body/paint").mesh==original)
   var bay=Service.new()
   loan.bay=bay
   bay.attach(loan.art,key)
   work.control(g,KEY_B)
   assert(not work.boot)
   bay.clear()
   loan.bay=null
   work.control(g,KEY_B)
   work.tick(g,1.1)
   g.fruit=9
   for j in 6:
    work.interact(g)
    g.actions[0][1].call()
   assert(work.snapshot()[key]==6 and g.fruit==3)
   work.interact(g)
   assert(g.actions[0][0]=="Take a mango")
   work.release(g)
   assert(work.snapshot()[key]==6)

   assert(not work.boot and loan.art.get_node("Body/paint").mesh==original)
  else:
   check_drape(g,loan.art,work.auto,"drive")
   work.release(g)
   assert(not loan.art.has_node("PaduthaRight"))
  loan.art.free()
  loan.art=null
  loan.body=null
  loan.key=""
 check_drape(g,g.jeep_art,work.jeep,"jeep")
 print("BODYWORK OK")
 g.free()
 quit()
func check_drape(g,art,pair,mode):
 var work=g.bodywork
 g.actor.position=art.to_global(Vector3(-1.5,-.4,.12))
 assert(work.prompt(g) and "padutha" in g.prompt)
 assert(work.control(g,KEY_B))
 work.tick(g,.45)
 var cloth=pair[-1]
 assert(cloth.down and not pair[1].down and cloth.roll.position.y<-.24 and cloth.roll.position.y>-.67)
 work.tick(g,.65)
 assert(cloth.amount==1. and absf(cloth.roll.position.y+cloth.height)<.002)
 if mode=="drive":assert(not work.can_enter(g))
 else:assert(work.control(g,KEY_X))
 assert(work.control(g,KEY_B))
 work.tick(g,1.1)
 assert(work.can_enter(g))
 g.mode=mode
 assert(work.control(g,KEY_6))
 work.tick(g,1.1)
 assert(pair[1].amount==1. and pair[-1].amount==1.)
 assert(work.control(g,KEY_E))
 assert(work.control(g,KEY_6))
 work.tick(g,1.1)
 assert(not work.control(g,KEY_E))
 assert(not work.control(g,KEY_B))
 assert(not cloth.sheet.visible)
 g.mode="foot"
 if mode=="jeep":
  g.actor.position=art.to_global(Vector3(1.4,-.38,.13))
  assert(work.control(g,KEY_B))
  work.tick(g,1.2)
  assert(pair[1].amount==1. and pair[-1].amount==0.)
  g.passengers.busy=true
  work.tick(g,.33)
  assert(pair[1].amount==0.)
 print(art.name," cloth ok")
