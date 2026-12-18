extends RefCounted
const Meter=preload("res://hire_meter.gd")

# A separate wallet lets these tests cross kilometre boundaries without
# moving live traffic or changing a village save.
class Wallet:
 var ride=null
 var mode="foot"
 var cash=2
 var saves=0
 var board={}
 var ride_exit=false
 var loan={"key":"auto","active":false,"body":null}
 var bus=Node3D.new()
 func message(_text,_seconds):pass
 func save_game():saves+=1

static func run(g):
 var w=Wallet.new()
 var m=Meter.new()
 var body=Node3D.new()
 w.mode="ride"
 w.ride={"body":body}
 g.check(m.badge(w).is_empty() and not m.toggle(w),"free lifts have no hire meter")
 m.board(body)
 w.board={"kind":"taxi"}
 body.position.x=2.
 m.tick(w,.1)
 w.board={}
 for i in 20:m.tick(w,.1)
 g.check(m.metres==0. and m.fare==1 and w.cash==2,"boarding and waiting never charge a second fare")
 for i in 200:
  body.position.x+=5.
  m.tick(w,.1)
 g.check(m.fare==1 and m.metres==1000. and w.cash==2,"boarding fare includes the entire first kilometre")
 body.position.z-=.5
 m.tick(w,.1)
 m.tick(w,.1)
 g.check(w.cash==1 and m.fare==2 and w.saves==1,"entering next kilometre charges and saves exactly once")
 w.ride_exit=true
 body.position.z-=2.
 m.tick(w,.1)
 w.ride_exit=false
 body.position.z-=3.
 m.tick(w,.1)
 g.check(m.metres==1000.5 and m.state=="stopped" and w.cash==1,"request freezes meter even if verge is blocked")
 m.board(body)
 w.cash=0
 for i in 207:
  body.position.x-=5.
  m.tick(w,.1)
 g.check(w.ride_exit and m.metres==1000. and w.cash==0 and m.fare==1 and w.saves==1,"no money requests a safe stop without overdraft")
 w.mode="foot"
 m.tick(w,.1)
 g.check(m.role=="" and m.badge(w).is_empty(),"leaving a passenger ride clears its reading")
 w.mode="bus"
 m.board(w.bus,true)
 for i in 400:
  w.bus.position.x+=3.
  w.bus.position.z-=4.
  m.tick(w,.1)
 g.check(m.metres==2000. and m.fare==1 and m.badge(w).title=="ROUTE 12 TICKET" and w.cash==0,"bus ticket stays flat for actual distance")
 w.mode="drive"
 w.loan.active=true
 w.loan.body=body
 for key in ["taxi","auto","pinkauto"]:
  w.loan.key=key
  m.tick(w,.1)
  var empty=m.badge(w).title=="VACANT"
  m.toggle(w)
  body.position.x+=800.
  m.tick(w,.1)
  for i in 201:
   body.position.z+=5.
   m.tick(w,.1)
  var running=m.fare==2 and m.metres==1005. and m.badge(w).title=="ON HIRE"
  m.toggle(w)
  body.position.x+=1.
  m.tick(w,.1)
  var held=m.metres==1005. and m.badge(w).title=="FARE STOPPED"
  m.toggle(w)
  g.check(empty and running and held and m.fare==0 and w.cash==0 and w.saves==1,key+" manual meter starts, freezes and clears with no cash payout")
 w.loan.key="lorry"
 m.tick(w,.1)
 g.check(m.badge(w).is_empty() and not m.toggle(w),"no meter on player lorries or unrelated jobs")
 w.bus.free()
 body.free()
 _dials(g)

static func _dials(g):
 for key in Meter.CABS:
  var body=Node3D.new()
  var art=preload("res://fleet.gd").mount(body,key)
  var paint=art.get_node("Body/paint")
  var factory=paint.mesh
  var m=Meter.new()
  var w=Wallet.new()
  w.ride={"body":body}
  w.mode="ride"
  m.board(body)
  var face=art.get_node("LiveFare")
  var first=face.mesh
  # Every painted vertex belonging to a baked zero or dash must lie
  # inside one of the new physical counter windows, even at an angle.
  var covered=0
  for vertex in factory.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
   var p=paint.get_parent().position+vertex
   var mark=p-face.position
   if absf(mark.z)>.0035 or absf(mark.y)>.012 or mark.x<-.008 or mark.x>.095:continue
   var spacing=.027 if key=="taxi" else .028704
   var window=roundi(mark.x/spacing)
   if window in [0,1,2,3] and absf(mark.x-spacing*window)<(.01125 if key=="taxi" else .00935):covered+=1
  g.check(covered==96 and first.get_aabb().size.x>.10,key+" four fare windows cover all 96 original digit vertices")
  var one=m.dials.reading
  for i in 201:
   body.position.x+=5.
   m.tick(w,.1)
  var changed=one==1 and m.dials.reading==2 and face.mesh!=first and m.badge(w).fare==2
  w.ride_exit=true
  m.tick(w,.1)
  m.clear()
  g.check(changed and not art.has_node("LiveFare") and paint.mesh==factory,key+" occupied readout follows fare and leaves shared geometry unchanged")
  w.mode="drive"
  w.loan={"active":true,"body":body,"key":key}
  m.tick(w,.1)
  var zero=m.dials.reading==0
  m.toggle(w)
  var paid=m.dials.reading==1
  m.toggle(w)
  var locked=m.dials.reading==1
  m.toggle(w)
  g.check(zero and paid and locked and m.dials.reading==0,key+" driver counter cycles vacant, hired, stopped and vacant")
  m.clear()
  w.bus.free()
  body.free()
