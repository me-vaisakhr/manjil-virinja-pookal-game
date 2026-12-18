extends SceneTree

# Run with --headless --script res://reverse_checks.gd -- --test.
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass

 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  var lamps=atmosphere.lamps
  board.clear()
  mode="jeep"
  motor.running=true
  motor.charge=.78
  exercise("jeep",motor,jeep_art,lamps.jeep_rear)
  mode="foot"
  lamps.player(self)
  for m in riding.machines:
   check(not m.art.has_node("ReverseLamps"),m.kind+" has no reverse gear or white lamps")
  var seen={}
  for c in traffic:
   if seen.has(c.model):continue
   seen[c.model]=true
   c.body.show()
   c.resting=false
   c.vel=-1.
   c.brake_lit=false
   lamps.update(self,false)
   var pair=c.art.get_node_or_null("ReverseLamps")
   check(pair and pair.is_visible_in_tree() and not c.rear.visible,c.model+" reversing in daylight")
   c.vel=0.
   lamps.update(self,true)
   check(pair and not pair.visible and c.rear.visible,c.model+" reverse off while stopped at night")
   c.vel=-1.
   c.resting=true
   lamps.update(self,true)
   check(pair and not pair.visible,c.model+" parked driver switches off")
   c.resting=false
   c.vel=0.
   if not loan.begin(c.model,c,false):
    check(false,c.model+" loan")
    continue
   exercise(c.model,loan.dyn,c.art,loan.rear)
   loan.release(true)
  check(seen.size()==8,"All eight road traffic models")
  for key in ["bus","privatebus"]:
   select_service(key)
   bus_wait=0.
   bus_speed=-1.
   lamps.update(self,false)
   var pair=bus_art.get_node_or_null("ReverseLamps")
   check(pair and pair.is_visible_in_tree(),key+" service backing")
   bus_speed=0.
   lamps.update(self,true)
   check(pair and not pair.visible,key+" service stopped")
   if not loan.begin(key,null,false):
    check(false,key+" loan")
    continue
   exercise(key,loan.dyn,bus_art,loan.rear)
   loan.release(true)
  print("REVERSE failures = ",failures)
  get_tree().quit(1 if failures else 0)

 func exercise(key,d,art,red):
  var lamps=atmosphere.lamps
  lamps.update(self,false)
  var pair=art.get_node_or_null("ReverseLamps")
  if not pair:
   check(false,key+" missing reverse lights")
   return
  var normal=pair.get_child_count()==2
  for lens in pair.get_children():
   normal=normal and lens.position.z<0. and lens.get_child(0).rotation.y>3.
   for bulb in red.get_children():
    normal=normal and lens.position.distance_to(bulb.position)>bulb.mesh.radius
  check(normal,key+" two rear-facing fittings separate from stop lamps")
  d.automatic=true
  if d==motor:d.update(.02,4.,-1.,false,false)
  else:
   d.speed=4.
   d.update(.02,-1.,0.,false,0.,0.,1.)
  lamps.player(self)
  check(not pair.visible and red.visible,key+" slowing forward with S gives only red lamps")
  # Gear changes take up to half a second. Hold S through the stop
  # and verify each frame, including any pending shift in a heavy vehicle.
  var follows_gear=true
  for tick in 180:
   if d==motor:d.update(1./60.,maxf(0.,4.-tick*.1),-1.,false,false)
   else:d.update(1./60.,-1.,0.,false,0.,0.,1.)
   lamps.player(self)
   follows_gear=follows_gear and (pair.visible==(d.gear==-1))
   if d.gear==-1 and not red.visible:break
  check(follows_gear and d.gear==-1 and pair.is_visible_in_tree() and not red.visible and (d==motor or d.speed>=-.01),key+" automatic R lights both whites before moving")
  var colour=pair.get_child(0).material_override.emission
  check(colour.r>.95 and colour.g>.87 and colour.b>.78,key+" white reverse lens")
  if d==motor:d.update(.55,0.,0.,true,false)
  else:
   for i in 3:d.update(.2,0.,0.,true,0.,0.,1.)
  var saved_darkening=darkening
  darkening=1.
  lamps.update(self,true)
  var beam=lamps.reverse_beam
  var beam_position=art.to_local(beam.global_position)
  var direction=art.global_basis.inverse()*(-beam.global_basis.z)
  check(beam.visible and beam_position.z<pair.get_child(0).position.z and direction.z<-.8 and direction.y<0.,key+" night light shines down behind the bumper")
  darkening=saved_darkening
  lamps.indicate(self,KEY_SLASH)
  var lit=red.visible and red.get_meta("level")==2 and pair.visible and lamps.player_unit.on==3
  game_time+=.41
  lamps.player(self)
  check(lit and red.visible and pair.visible and lamps.player_unit.on==0,key+" steady reverse and brake through hazard flash")
  lamps.indicate(self,KEY_SLASH)
  d.automatic=false
  if d==motor:d.change(0,0.)
  else:d.change(0)
  lamps.player(self)
  check(d.gear==0 and not pair.visible and not lamps.reverse_beam.visible,key+" neutral cuts reverse immediately")
  d.shift=0.
  if d==motor:d.change(-1,0.)
  else:d.change(-1)
  lamps.player(self)
  check(pair.visible,key+" manual R illuminates at rest")
  var stored=d.charge
  d.charge=0.
  lamps.player(self)
  check(not pair.visible,key+" no reverse light on flat battery")
  d.charge=stored
  d.running=false
  lamps.player(self)
  check(not pair.visible,key+" ignition off")
  d.running=true
  lamps.player(self)
  if d==motor:mode="foot"
  else:loan.disengage()
  lamps.player(self)
  check(not pair.visible,key+" stepping out clears reverse")

func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 call_deferred("run")
func run():root.add_child(Trial.new())
