extends RefCounted
# Labour and parts use the game's economy. The vehicle slot is the key
# throughout, so the two Ambassador taxis never share repair bills.
const PARTS={
 "lamp_l":["Left lamp",1],"lamp_r":["Right lamp",1],
 "door_l":["Left latch",1],"door_r":["Right latch",1],
 "wheel":["Wheel alignment",2],"bumper":["Bumper",2],
 "bonnet":["Bonnet",2],"radiator":["Radiator",3],"windscreen":["Windscreen",2]
}
const Road=preload("res://road_dynamics.gd")
const PAGE=3

static func damaged(g):
 var result=[]
 for slot in g.damage.records:
  var d=g.damage.records[slot]
  if slot.begins_with("npc_") or d.get("transient",false) or d.wear<=0.:continue
  result.append(slot)
 result.sort()
 return result

static func label(g,slot):
 var name0=g.loan.title_for(slot.trim_suffix("_2"))
 if slot.ends_with("_2"):name0+=" · Salim"
 return name0

static func quote(g,slot,bay):
 var record=g.damage.records.get(slot,{})
 var wear=record.get("wear",0.)
 var total=1 if slot=="bike" else 2
 var items=["Service Rs %d"%total]
 if wear>0.:
  var body=ceili(wear*(2. if slot=="bike" else 5.))
  items.append(("Frame" if slot=="bike" else "Bodywork")+" Rs %d"%body)
  total+=body
  var count=preload("res://wheel_damage.gd").load_flats(record,slot).size()
  if count:
   items.append("New tyre Rs 3" if count==1 else "%d new tyres Rs %d"%[count,3*count])
   total+=3*count
  var bits=record.get("parts",{})
  var single=slot in ["auto","pinkauto","scooter","bullet"]
  for key in PARTS:
   if not bits.get(key,false):continue
   var name0="Headlamp" if single and key=="lamp_l" else PARTS[key][0]
   items.append("%s Rs %d"%[name0,PARTS[key][1]])
   total+=PARTS[key][1]
 if not bay:
  items.append("Call-out Rs 3")
  total+=3
 return {"total":total,"text":"   ·   ".join(items),"wear":roundi(wear*100.)}

static func at_counter(g):
 return g.mode=="foot" and g.board.is_empty() and g.bazaar.nearby(g.pos)=="repair" and g.bazaar.is_open("repair",g.mins)

static func service(g,slot):
 # Keep the driver's lights and gear preference when the workshop is
 # called after a loan was handed back to its original driver.
 var key=slot.trim_suffix("_2")
 if key=="jeep":g.motor.service()
 elif key in ["scooter","bullet"]:
  for m in g.riding.machines:
   if m.kind==key:m.fuel=m.spec.tank
 elif g.loan.slot==slot and g.loan.dyn:g.loan.dyn.service()
 elif Road.CHASSIS.has(key) and g.loan.saved.has(slot):
  var dyn=Road.new()
  dyn.setup(key)
  dyn.restore(g.loan.saved[slot])
  dyn.service()
  g.loan.saved[slot]=dyn.snapshot()
 g.damage.repair(g,slot)
