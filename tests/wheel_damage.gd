extends SceneTree
const Tyres=preload("res://wheel_damage.gd")
const Contact=preload("res://wheel_contact.gd")
const Road=preload("res://road_dynamics.gd")
const Fleet=preload("res://fleet.gd")
const Garage=preload("res://garage_service.gd")
const Impact=preload("res://impact_contact.gd")
const Trial=preload("res://damage_checks.gd").Trial
const DT=1./60.
var checks=0
var failures=0

func _initialize():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)

func mounts():
 for key in Fleet.MODELS:
  if key in ["canoe","paddle"]:continue
  var art=Fleet.mount(root,key)
  var count=0
  var all=[]
  for path in art.get_meta("paint_parts"):
   if not path.ends_with("/tyre") or "Wheel" not in path or "Twin" in path or "Inner" in path:continue
   var node=art.get_meta("paint_parts")[path]
   var hub=node.get_parent()
   var home=hub.position
   var found=Tyres.closest(art,home)
   check(found==str(hub.name),key+" "+path+" pick")
   var item={"art":art}
   Tyres.bind(item,found,true)
   if not item.has("tyre"):continue
   count+=1
   all.append(found)
   var prior=home.y
   for i in 40:
    hub.basis=Basis(Vector3.UP,.18)*Basis(Vector3.RIGHT,i*.71)
    Tyres.animate(item,DT)
    check(hub.position.y<=prior+.00001,key+" drop without oscillation")
    prior=hub.position.y
   check(prior<home.y-.02 and home.y-prior<.12,key+" centre settles")
   check(absf(node.material_override.get_shader_parameter("drop")-(home.y-prior))<.0001,key+" contact height")
   Tyres.release(item)
   check(node.material_override==null and hub.position.is_equal_approx(home) and not hub.has_meta("tyre_drop"),key+" repair")
  check(count>=2,key+" outer tyres")
  var both={"art":art}
  Tyres.bind(both,all,false)
  check(both.tyres.size()==count and art.get_meta("flat_count")==count,key+" all outer tyres")
  for t in both.tyres:
   check(is_equal_approx(t.wheel.get_meta("tyre_drop",0.),t.amount),key+" fully deflated")
  Tyres.release(both)
  for label in all:
   check(not art.get_node(label).has_meta("tyre_drop"),key+" every wheel restored")
  check(not art.has_meta("flat_count") and not art.has_meta("flat_tyre"),key+" no lingering speed limit")
  if key=="bus":check(Tyres.closest(art,Vector3(1.2,.45,0.))=="","no strike between axles")
  art.free()

func test_drive():
 var g=Trial.new()
 root.add_child(g)
 g.walls=StaticBody3D.new()
 g.bus=Node3D.new()
 g.bicycle=Node3D.new()
 g.yard_dog=Node3D.new()
 for node in [g.walls,g.bus,g.bicycle,g.yard_dog,g.actor,g.cam]:g.add_child(node)
 g.bus.hide()
 g.bicycle.hide()
 g.yard_dog.position=Vector3(-100.,0.,0.)
 g.create_motor()
 g.damage.setup(g)
 var physics=g.tires[0]
 var radius=physics.wheel_radius
 var grip=physics.wheel_friction_slip
 var end=Tyres.closest(g.jeep_art,Vector3(-.66,0.,1.67))
 check(end=="Wheel0R","actual Jeep hub")
 var item={"art":g.jeep_art}
 Tyres.bind(item,end,false)
 check(physics.wheel_radius<radius-.06 and physics.wheel_friction_slip<grip,"physical wheel")
 Tyres.release(item)
 check(is_equal_approx(physics.wheel_radius,radius) and is_equal_approx(physics.wheel_friction_slip,grip),"Jeep repair")
 var car=g.loan
 car.g=g
 car.slot="taxi"
 car.key="taxi"
 car.body=Node3D.new()
 g.add_child(car.body)
 car.art=Fleet.mount(car.body,"taxi")
 car.dyn=Road.new()
 car.dyn.setup("taxi")
 var hub=car.art.get_node("Wheel1L")
 var contact=Contact.new()
 contact.setup(g,"taxi",car.body,car.art)
 contact.advance(DT,car.dyn)
 var home=car.body.position.y
 var strike={"point":Vector3(.66,.1,2.17)}
 g.damage.hit(g,"taxi","taxi",car.art,13.,0.,"Tree or post",strike)
 for i in 100:
  g.damage.tick(g,DT)
  contact.advance(DT,car.dyn)
 check(contact.grip<.9 and is_zero_approx(contact.grade),"less grip without a false hill")
 check(car.body.position.y<home-.01 and contact.bank<-.01,"settles toward damaged wheel")
 for w in contact.hubs:check(absf(w.node.global_position.y-w.radius)<.002,"tyres meet road")
 var single=g.damage.snapshot()
 var initial_grip=contact.grip
 var initial_height=car.body.position.y
 var initial_drop=hub.get_meta("tyre_drop")
 var initial_bill=Garage.quote(g,"taxi",true).total
 check(single.taxi.flats==["Wheel1L"],"one direct corner")
 var other_hub=car.art.get_node("Wheel1R")
 var second={"point":Vector3(-.66,.1,2.17)}
 g.damage.hit(g,"taxi","taxi",car.art,10.2,0.,"Tree or post",second)
 check(is_equal_approx(hub.get_meta("tyre_drop",0.),initial_drop),"previous puncture stays flat during second impact")
 check(not other_hub.has_meta("tyre_drop"),"new puncture starts at pressure")
 for i in 100:
  g.damage.tick(g,DT)
  contact.advance(DT,car.dyn)
 var saved=JSON.parse_string(JSON.stringify(g.damage.snapshot()))
 check(saved.taxi.flats==["Wheel1L","Wheel1R"] and saved.taxi.flat=="Wheel1L","two independently saved punctures")
 check(contact.grip<initial_grip-.12 and car.body.position.y<initial_height-.01,"two flats reduce traction and height further")
 check(is_zero_approx(contact.bank) and is_zero_approx(saved.taxi.pull),"symmetric punctures balance lateral pull")
 check(is_zero_approx(contact.grade) and contact.stance<-.01,"two front flats pitch down without a false hill")
 for w in contact.hubs:check(absf(w.node.global_position.y-w.radius)<.002,"two deflated fronts meet road")
 var quote=Garage.quote(g,"taxi",true)
 check(quote.total>=initial_bill+3 and quote.text.contains("2 new tyres Rs 6"),"replace each affected tyre")
 g.damage.hit(g,"taxi","taxi",car.art,10.2,0.,"Tree or post",second)
 check(g.damage.records.taxi.flats.size()==2,"repeat strike cannot charge twice for one wheel")
 contact.clear()
 single.taxi.erase("flats")
 g.damage.restore(single)
 check(g.damage.records.taxi.flats==["Wheel1L"],"migrate old save")
 var bad=saved.duplicate(true)
 bad.taxi.flats=["Wheel1R","FrontWheel","Wheel1R","../../other",null,1]
 g.damage.restore(bad)
 check(g.damage.records.taxi.flats==["Wheel1R"],"reject duplicates and foreign wheels")
 g.damage.restore(saved)
 g.damage.tick(g,DT)
 contact.setup(g,"taxi",car.body,car.art)
 contact.advance(DT,car.dyn)
 check(contact.grip<.7 and hub.get_meta("tyre_drop",0.)>.07 and other_hub.get_meta("tyre_drop",0.)>.07,"reload two tyres")
 g.damage.repair(g,"taxi")
 for i in 75:contact.advance(DT,car.dyn)
 check(is_equal_approx(contact.grip,1.) and absf(car.body.position.y-home)<.002,"ride height and traction return")
 check(not hub.has_meta("tyre_drop") and not other_hub.has_meta("tyre_drop"),"all punctures repaired")
 # A centred collision can hit two corners in one blow. A post cannot.
 var world=Impact.plane(Vector2.ZERO,Vector2.RIGHT,Vector2(.96,2.17),Vector2(0.,4.16),Vector2.LEFT,Vector2(.89,1.99))
 var hit=Impact.record("taxi",car.art,world,Vector3.BACK*13.875,Color.WHITE)
 check(absf(hit.span-.89)<.0001,"measure contact width")
 g.damage.hit(g,"taxi","taxi",car.art,hit.speed,0.,"Traffic",hit)
 check(g.damage.records.taxi.flats.size()==2,"broad head-on catches both front tyres")
 g.damage.repair(g,"taxi")
 hit.span=.11
 g.damage.hit(g,"taxi","taxi",car.art,hit.speed,0.,"Tree or post",hit)
 check(g.damage.records.taxi.flats.is_empty(),"centre post misses both tyres")
 g.damage.repair(g,"taxi")
 var walker=Node3D.new()
 g.add_child(walker)
 g.cast=[{"root":g.actor},{"root":walker}]
 walker.position=Vector3(0.,0.,5.)
 car.dyn.speed=14.
 contact.advance(.25,car.dyn)
 check(contact.blocked=="Pedestrian" and absf(5.-.31-2.17-car.body.position.z)<.002,"pedestrian sweep refinement")
 walker.hide()
 car.body.position=Vector3(0.,.49,0.)
 var other=Node3D.new()
 g.add_child(other)
 other.position=Vector3(.68,.49,6.63)
 g.traffic.append({"body":other,"art":Fleet.mount(other,"saloon"),"model":"saloon","label":"Saloon"})
 car.dyn.speed=14.
 contact.advance(.25,car.dyn)
 var gap=other.position.z-1.98-2.17-car.body.position.z
 check(contact.blocked=="Saloon" and contact.impact.get("other")==other and absf(gap-.035)<.002,"vehicle sweep refinement retains clearance")
 contact.clear()
 g.free()

func run():
 mounts()
 test_drive()
 print("Wheel damage ",checks," checks, ",failures," failures")
 quit(int(failures>0))
