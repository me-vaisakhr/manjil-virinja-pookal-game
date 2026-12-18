extends RefCounted

const Boot=preload("res://luggage.gd")
const Padutha=preload("res://padutha.gd")
const AUTOS=["auto","pinkauto"]
var boot
var cargo={}
var jeep={}
var auto={}
var auto_art

func setup(g):
 jeep=_fit(g.jeep_art,"jeep")

func _fit(art,key):
 var pair={}
 for side in [-1,1]:
  var cloth=Padutha.new()
  cloth.attach(art,key,side)
  pair[side]=cloth
 return pair

func _reset_boot():
 if boot:
  boot.clear()
  boot=null

func release(_g):
 _reset_boot()
 for cloth in auto.values():cloth.clear()
 auto.clear()
 auto_art=null

func snapshot():
 return cargo.duplicate()

func restore(data):
 cargo.clear()
 if data is Dictionary:
  for id in ["taxi","taxi_2","saloon","saloon_2"]:
   if data.get(id,0) is float or data.get(id,0) is int:
    var n=clampi(int(data.get(id,0)),0,Boot.CAPACITY)
    if n>0:cargo[id]=n
 if boot:boot.show_load(cargo.get(boot.slot,0))

func tick(g,dt):
 var loan=g.loan
 if auto_art and auto_art!=loan.art:release(g)
 if loan.key in AUTOS and loan.body and not auto_art:
  auto_art=loan.art
  auto=_fit(auto_art,loan.key)
 if boot:
  if not loan.body or boot.changed() or loan.active:
   _reset_boot()
  else:
   boot.advance(dt)
   if not boot.opened and boot.amount<=0.:
    _reset_boot()
    _click(g,loan.art,loan.key,-7.)
 # Unfasten the appropriate curtain as Balan walks toward the jeep door.
 var passenger=g.passengers.locked("jeep")
 var boarding=not g.board.is_empty() and g.board.kind=="jeep"
 for s in [-1,1]:
  if auto_art:auto[s].advance(dt)
  var cloth=jeep[s]
  if (s>0 and passenger) or (boarding and g.board.side==s):
   cloth.down=false
   cloth.advance(dt*3.8)
  else:cloth.advance(dt)

func _at_boot(g):
 var loan=g.loan
 if not loan.body or loan.active or loan.key not in Boot.REAR:return false
 var p=loan.art.to_local(g.actor.position)
 var dz=-p.z-Boot.REAR[loan.key]
 return absf(p.y)<1.45 and absf(p.x)<1.32 and dz>-.29 and dz<1.58

func _side(g,art):
 var p=art.to_local(g.actor.position)
 if absf(p.y)>1.48 or absf(p.x)<.51 or absf(p.x)>2.3 or p.z<-.93 or p.z>1.06:return 0
 return 1 if p.x>0 else -1

func _covered(roll):
 return roll.down or roll.amount>0.

func _label(roll):
 return "B   "+("Roll up" if roll.down else "Lower")+" padutha"

func prompt(g):
 if g.mode!="foot" or not g.board.is_empty():return false
 var loan=g.loan
 if _at_boot(g):
  g.active="Bodywork"
  if loan.bay:g.prompt="Close the bonnet first"
  elif not boot:g.prompt="Open boot   ·   %d / %d mangoes"%[cargo.get(loan.slot,0),Boot.CAPACITY]
  elif not boot.opened:g.prompt="Closing boot"
  elif boot.amount<1.:g.prompt="Opening boot"
  else:g.prompt="Use boot   ·   %d / %d mangoes   ·   B   Close"%[cargo.get(loan.slot,0),Boot.CAPACITY]
  return true
 if loan.body and (loan.near() or loan.service_near()):
  if auto_art and not loan.bay and loan.near():
   var s=_side(g,auto_art)
   if s!=0:
    g.active="Loan"
    g.prompt="Drive   ·   "+_label(auto[s])+"   ·   O   Engine"
    return true
  return false
 if g.actor.position.distance_squared_to(g.jeep_art.global_position)>9.0:return false
 var s=_side(g,g.jeep_art)
 if s and not g.bonnet and not g.passengers.locked("jeep"):
  g.active="Jeep"
  g.prompt="Drive   ·   "+_label(jeep[s])+("   ·   Q   Offer lift" if g.passengers.candidate() else "   ·   X   Door")
  return true
 return false

func _click(g,art,key,level):
 var latch=art.to_global(Vector3(0,.2,-Boot.REAR[key]-.046))
 g.contacts.emit(g,"latch",latch,level)

func _toggle(g):
 var loan=g.loan
 if loan.bay:
  g.message("Close the bonnet with O first.")
  return
 if not boot:
  boot=Boot.new()
  boot.attach(loan.art,loan.key,loan.slot,cargo.get(loan.slot,0))
  _click(g,loan.art,loan.key,-13.)
 else:boot.opened=not boot.opened

func _transfer(g,id,amount):
 # Actions are bound to this loan, so a stale menu cannot move another load.
 if not boot or id!=boot.slot or not _at_boot(g) or not boot.opened:return
 var n=cargo.get(id,0)+amount
 if n<0 or n>Boot.CAPACITY or g.fruit-amount<0 or g.fruit-amount>99:return
 g.fruit-=amount
 if n:cargo[id]=n
 else:cargo.erase(id)
 boot.show_load(n)
 g.message("Mangoes   ·   %d in the boot   ·   %d carried"%[n,g.fruit])
 g.save_game()

func interact(g):
 if g.mode!="foot" or not _at_boot(g):return
 if not boot:_toggle(g);return
 if boot.amount<1. or not boot.opened:return
 var n=cargo.get(boot.slot,0)
 var choices=[]
 if g.fruit>0 and n<Boot.CAPACITY:choices.append(["Stow a mango",_transfer.bind(g,boot.slot,1)])
 if n and g.fruit<99:choices.append(["Take a mango",_transfer.bind(g,boot.slot,-1)])
 choices.append(["Close boot",_toggle.bind(g)])
 choices.append(["Leave open",func():pass])
 g.menu("Fruit crate   ·   %d / %d mangoes\nCarrying %d. Pick fallen mangoes under the trees."%[n,Boot.CAPACITY,g.fruit],choices)

func can_enter(g):
 if boot:
  g.message("Close the boot with B at the rear before driving.")
  return false
 if auto_art and _covered(auto[-1]):
  g.message("Press B beside the driver’s seat to roll up the padutha first.")
  return false
 return true

func _can_lower(g):
 return not g.passengers.locked("jeep") and g.jeep.linear_velocity.length()<.18 and g.board.is_empty()

func _side_toggle(g,cloth):
 if cloth.model=="jeep":
  if not _can_lower(g):g.message("Wait until the jeep and its passengers are settled.");return
  var door=g.jeep_art.get_node("FrontL" if cloth.side>0 else "FrontR")
  if absf(door.rotation.y)>.01:g.message("Close the door with X first.");return
 cloth.down=not cloth.down
 g.message(("Lowering" if cloth.down else "Rolling up")+" the "+("left" if cloth.side>0 else "right")+" padutha.",1.35)

func _inside(g):
 var pair=jeep if g.mode=="jeep" else auto
 if pair.is_empty():return
 if (g.mode=="drive" and not g.loan.stopped()) or (g.mode=="jeep" and not _can_lower(g)):
  g.message("Stop before adjusting the rain curtains.")
  return
 var lower=not pair[-1].down and not pair[1].down
 if lower and g.mode=="jeep":
  for leaf in ["FrontL","FrontR"]:
   if absf(g.jeep_art.get_node(leaf).rotation.y)>.01:
    g.message("Close both doors before lowering the padutha.")
    return
 for s in [-1,1]:pair[s].down=lower
 g.message("Lowering both rain curtains." if lower else "Rolling up both rain curtains.",1.35)

func control(g,key):
 if key not in [KEY_B,KEY_6,KEY_O,KEY_E,KEY_X] or not g.board.is_empty():return false
 if g.mode=="jeep" or (g.mode=="drive" and auto_art):
  if key==KEY_6:_inside(g);return true
  if key==KEY_E and _covered(jeep[-1] if g.mode=="jeep" else auto[-1]):
   g.message("Roll up the padutha with 6 before stepping out.")
   return true
  return false
 if g.mode!="foot":return false
 var loan=g.loan
 if key in [KEY_E,KEY_B] and _at_boot(g):
  if key==KEY_B:_toggle(g)
  elif g.active=="Bodywork":interact(g)
  else:return false
  return true
 if boot and key==KEY_O and (loan.near() or loan.service_near()):
  g.message("Close the boot with B at the rear first.")
  return true
 if key==KEY_B and auto_art:
  var side=_side(g,auto_art)
  if side and loan.near():_side_toggle(g,auto[side]);return true
 if loan.near() or loan.service_near():return false
 if g.actor.position.distance_to(g.jeep_art.global_position)>3.1:return false
 var s=_side(g,g.jeep_art)
 if key==KEY_B and s:
  _side_toggle(g,jeep[s])
  return true
 if (key==KEY_E and g.active=="Jeep" and not g.bonnet) or key==KEY_X:
  var side=-1 if key==KEY_E or g.jeep_art.to_local(g.actor.position).x<0. else 1
  if _covered(jeep[side]):
   g.message("Use B to roll up the padutha on the "+("left" if side>0 else "driver’s")+" side first.")
   return true
 return false
