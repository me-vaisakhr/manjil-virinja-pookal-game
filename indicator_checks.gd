extends SceneTree

# Run with --headless --script res://indicator_checks.gd -- --test.
# Use disposable mounted vehicles and never touch an existing save.
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  var lamps=atmosphere.lamps
  var tested={}
  board.clear()
  mode="jeep"
  motor.charge=1.
  motor.brake_request=true
  lights(lamps,jeep_art,lamps.jeep_rear,"jeep")
  tested.jeep=true
  motor.charge=0.
  lamps.indicate(self,KEY_COMMA)
  check(not lamps.jeep_rear.visible and not lamps.player_unit.on,"Flat battery stops brake and indicators")
  lamps.indicate(self,KEY_COMMA)
  motor.charge=1.
  motor.brake_request=false
  # Exercise the ordinary key handler. Steering alone in a queue must
  # not cancel, and small angles at road speed still make a real turn.
  var original=jeep_art.transform
  for direction in [1.,-1.]:
   var key=KEY_COMMA if direction>0. else KEY_PERIOD
   var side=lamps.LEFT if direction>0. else lamps.RIGHT
   jeep_art.rotation.y=direction*(PI-.06)
   tap(key)
   tap(key,true)
   car_steer=.32*direction
   lamps.player(self)
   car_steer=0.
   lamps.player(self)
   check(lamps.command==side,"Steering at rest keeps the selected signal, including key repeat "+str(direction))
   car_steer=.025*direction
   jeep_art.rotate_y(.35*direction)
   lamps.player(self)
   check(lamps.command==side,"Still flashing through a fast corner "+str(direction))
   car_steer=0.
   lamps.player(self)
   check(lamps.command==0,"Fast corner cancels across the heading wrap "+str(direction))
  jeep_art.transform=original
  tap(KEY_SLASH)
  motor.update(.016,4.,0.,true,false)
  lamps.update(self,false)
  check(lamps.player_brake and lamps.jeep_rear.visible and lamps.player_unit.on==lamps.BOTH,"Brake pedal and hazards work together by day")
  game_time+=.4
  lamps.player(self)
  check(lamps.player_brake and lamps.jeep_rear.visible and not lamps.player_unit.on,"Steady red stop lamps during the dark half of a hazard flash")
  motor.update(.016,4.,0.,false,false)
  game_time+=.3
  lamps.player(self)
  check(not lamps.player_brake and not lamps.jeep_rear.visible and lamps.player_unit.on==lamps.BOTH,"Releasing the pedal leaves the hazards flashing")
  mode="foot"
  lamps.player(self)
  check(not lamps.player_unit and lamps.command==0 and not jeep_art.get_meta(&"turn_pair").on,"Stepping out clears hazards")
  mode="moto"
  for m in riding.machines:
   riding.active=m
   m.state="ride"
   m.brake=true
   lights(lamps,m.art,lamps.drive_lens[m.kind][1],m.kind)
   lamps.update(self,false)
   m.reverse=.4
   riding.integrate(self,m,1./120.,Vector2(0,-1),false)
   lamps.player(self)
   check(not lamps.player_brake and not lamps.drive_lens[m.kind][1].visible,m.kind+" pushing back releases the brake")
   riding.integrate(self,m,1./120.,Vector2.ZERO,true)
   lamps.player(self)
   check(lamps.player_brake and lamps.drive_lens[m.kind][1].visible,m.kind+" braking while backing up lights the stop lamp")
   tested[m.kind]=true
   m.state="park"
   m.brake=false
  riding.active=null
  mode="foot"
  lamps.update(self,false)
  for c in traffic:
   if tested.has(c.model):continue
   c.body.visible=true
   c.resting=false
   c.brake_lit=true
   lamps.update(self,false)
   check(c.rear.visible and c.rear.get_meta("level")==2 and not c.front.visible,c.model+" traffic brake by day")
   c.brake_lit=false
   lamps.update(self,true)
   check(c.rear.get_meta("level")==1,c.model+" running lights by night")
   if not loan.begin(c.model,c,false):
    check(false,c.model+" could not borrow")
    continue
   loan.dyn.braking=true
   lights(lamps,c.art,loan.rear,c.model)
   tested[c.model]=true
   loan.release(true)
  for key in ["bus","privatebus"]:
   select_service(key)
   lamps.update(self,false)
   check(lamps.coach_rear.visible and lamps.coach_rear.get_meta("level")==2,key+" service stop lights")
   bus_wait=0.
   bus_speed=-1.25
   game_time+=1.
   lamps.update(self,false)
   check(not lamps.coach_rear.visible,key+" reversing with no braking")
   bus_speed=-.88
   game_time+=.15
   lamps.update(self,false)
   check(lamps.coach_rear.visible and lamps.coach_rear.get_meta("level")==2,key+" slowing while reversing")
   if not loan.begin(key,null,false):
    check(false,key+" could not borrow")
    continue
   loan.dyn.braking=true
   lights(lamps,bus_art,loan.rear,key)
   tested[key]=true
   loan.release(true)
  check(tested.size()==13,"All thirteen motor vehicles checked")
  var c=traffic[0]
  var unit=c.art.get_meta(&"turn_pair")
  c.bay={"d":c.d+4.,"span":9.}
  c.pickup="pulling"
  check(lamps._traffic(self,c,unit)==lamps.LEFT,"Kerb approach signals left")
  c.pickup="parked"
  check(lamps._traffic(self,c,unit)==0,"Indicators stop after parking")
  c.pickup="leaving"
  check(lamps._traffic(self,c,unit)==lamps.RIGHT,"Kerb merge signals right")
  c.erase("pickup")
  c.erase("bay")
  for s in [-1.,1.]:
   var curve=Curve3D.new()
   for p in [Vector3.ZERO,Vector3(0,0,4),Vector3(14*s,0,4)]:curve.add_point(p)
   var sample={"path":curve,"d":0.,"loop":false}
   var side=lamps.LEFT if s>0 else lamps.RIGHT
   check(lamps._curve(self,sample,unit,6.)==side,"Anticipate turn "+str(s))
   sample.d=curve.get_baked_length()-2.
   game_time+=1.
   check(lamps._curve(self,sample,unit,6.)==0,"No signal toward the start of an open path")
   sample.d=2.
   sample.plan={"from":0.,"taper":8.,"exit":12.,"end":20.,"shift":s}
   check(lamps._curve(self,sample,unit,6.)==side,"Lane change signals toward the open side")
  print("SIGNAL failures = ",failures)
  get_tree().quit(1 if failures else 0)

 func tap(key,echo=false):
  var button=InputEventKey.new()
  button.pressed=true
  button.echo=echo
  button.keycode=key
  _unhandled_input(button)

 func lights(lamps,model,tail,key):
  lamps.update(self,false)
  var unit=model.get_meta(&"turn_pair")
  var result=tail.visible and tail.get_meta("level")==2
  lamps.indicate(self,KEY_COMMA)
  for pair in [unit.nose,unit.tail]:
   result=result and pair.visible and pair.get_child(0).visible and not pair.get_child(1).visible
  game_time+=.41
  lamps.player(self)
  result=result and not unit.nose.visible and not unit.tail.visible and tail.visible
  game_time+=.29
  lamps.player(self)
  result=result and unit.nose.visible and unit.tail.visible
  lamps.indicate(self,KEY_PERIOD)
  result=result and not unit.nose.get_child(0).visible and unit.tail.get_child(1).visible
  lamps.indicate(self,KEY_SLASH)
  result=result and unit.on==3 and unit.nose.get_child(0).visible and unit.tail.get_child(1).visible
  lamps.indicate(self,KEY_SLASH)
  result=result and unit.on==0
  lamps.indicate(self,KEY_COMMA)
  var before=model.transform
  model.rotate_y(.38)
  lamps._manual(model,.25,true,game_time)
  lamps._manual(model,0.,true,game_time+.15)
  model.transform=before
  result=result and unit.mask==0
  lamps.update(self,true)
  check(result and tail.visible and tail.get_meta("level")==2,key+" driving stop, left, flash, right, hazards, cancellation and night brake")
func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 call_deferred("run")
func run():root.add_child(Trial.new())
