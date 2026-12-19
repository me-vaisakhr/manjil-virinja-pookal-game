extends RefCounted

# One journey per occupied vehicle. The first kilometre is paid by the
# boarding transaction in game.gd. A bus ticket is valid to any stop.
const CABS=["taxi","auto","pinkauto"]
const KM=1000.
const PRICE="₹1 first km, then ₹1 per started km."
var destination={}
var role=""
var state=""
var dials=preload("res://fare_dials.gd").new()
var fare=0:
 set(value):
  fare=value
  dials.set_fare(value)
var metres=0.
var vehicle=null
var previous=Vector3.ZERO

func clear():
 destination={}
 dials.clear()
 role=""
 state=""
 vehicle=null
 fare=0
 metres=0.

func board(body,bus=false):
 clear()
 vehicle=body
 previous=body.position
 role="ticket" if bus else "passenger"
 state="running"
 fare=1
 if not bus:dials.attach(body,fare)

func _driver(g):
 return g.mode=="drive" and g.loan.active and g.loan.key in CABS

func _bind_driver(g):
 if role=="driver" and vehicle==g.loan.body:return
 clear()
 vehicle=g.loan.body
 role="driver"
 state="vacant"
 dials.attach(vehicle,0)

func toggle(g):
 if not _driver(g):return false
 _bind_driver(g)
 # A driver's reading is a quote. No passenger or job is created here.
 match state:
  "vacant":
   previous=vehicle.position
   state="running"
   fare=1
   g.message("Meter on. "+PRICE+" No passenger payment.",3.)
  "running":
   state="stopped"
   g.message("Meter stopped at ₹%d. Press 9 to clear."%fare,2.5)
  "stopped":
   clear()
   _bind_driver(g)
 return true

func stop_requested():
 if role=="passenger":state="stopped"

func tick(g,dt):
 if _driver(g):_bind_driver(g)
 elif role=="":return
 elif not _aboard(g):
  clear()
  return
 if role=="passenger" and g.ride_exit:stop_requested()
 if state!="running":return
 # Take actual horizontal travel, independent of wheelspin, engine speed,
 # seat offsets and route wrapping. Ignore recovery jumps and boarding.
 var here=vehicle.position
 var travel=Vector2(here.x-previous.x,here.z-previous.z).length()
 previous=here
 if not g.board.is_empty() or travel<.0001 or travel>maxf(.5,dt*55.):return
 metres+=travel
 if role=="ticket" or metres<=fare*KM:return
 if role=="driver":
  fare=ceili(metres/KM)
  return
 if g.cash<1:
  metres=fare*KM
  stop_requested()
  g.ride_exit=true
  g.message("Your paid distance ends here. The driver will stop at a safe verge.",4.)
  return
 g.cash-=1
 fare+=1
 g.save_game()

func _aboard(g):
 if role=="ticket":return g.mode=="bus" and vehicle==g.bus
 return role=="passenger" and g.mode=="ride" and g.ride!=null and vehicle==g.ride.body

func distance_label():
 return "%d m"%floori(metres) if metres<KM else "%.2f km"%(metres/KM)

func badge(g):
 if _driver(g):_bind_driver(g)
 elif not _aboard(g):return {}
 var title="ON HIRE"
 var hint="₹1 / km   ·   E   Stop"
 if role=="ticket":
  title="ROUTE 12 TICKET"
  hint="Flat fare"
 elif role=="driver":
  title={"vacant":"VACANT","running":"ON HIRE","stopped":"FARE STOPPED"}[state]
  hint={"vacant":"9   Start meter","running":"9   Stop meter","stopped":"9   Clear fare"}[state]
 elif state=="stopped":
  title="FARE STOPPED"
  hint="E   Exit at verge" if g.ride_exit else "E   Ask to stop"
 return {"title":title,"fare":fare,"distance":distance_label(),"hint":hint}
