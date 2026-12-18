extends SceneTree
var game
var failures=0
func _init():
 if not OS.get_user_data_dir().contains(".probe-home"):
  print("Wrong user directory, aborting")
  quit(2)
  return
 call_deferred("go")
func expect(ok,n):
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",n)
func tap(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 game._unhandled_input(e)
func go():
 game=preload("res://game.gd").new()
 var path="user://monsoon211.json"
 var before=FileAccess.get_file_as_string(path)
 var d=JSON.parse_string(before)
 root.add_child(game)
 var g=game
 var j=g.jeep
 print("Day/stock ",g.day," ",g.stock," ",d.stock," ",g.mins," ",g.cash)
 expect(g.SAVE=="user://monsoon223.json" and g.cash==d.cash and g.day==d.day and absf(g.mins-d.mins)<.005 and JSON.parse_string(JSON.stringify(g.stock))==d.stock and g.fruit==d.fruit,"Legacy economy, time, inventory and day")
 expect(g.roadside.legacy and g.damage.loss("jeep")==1. and g.dialogue!="" and not g.passengers.chosen,"Offer without assuming the passenger")
 g.save_game()
 expect(JSON.parse_string(FileAccess.get_file_as_string(g.SAVE)).get("offer_school_recovery",false),"Focus loss keeps unanswered offer")
 tap(KEY_1)
 for i in 62:await physics_frame
 print("Restored at ",g.pos," jeep ",j.position," action ",g.active," prompt ",g.prompt," mode ",g.mode)
 expect(g.passengers.school_active() and g.damage.loss("jeep")==0 and j.position.distance_to(Vector3(d.x,0,d.z))<18. and g.active=="Jeep","Nearby restored jeep and passenger")
 expect(g.cash==d.cash and JSON.parse_string(JSON.stringify(g.stock))==d.stock and g.damage.loss("scooter")>0.,"Recovery preserves balance and other damage")
 g.damage.restore(d.damage)
 tap(KEY_U)
 expect(g.damage.loss("jeep")==0. and not g.bonnet and g.passengers.school_active(),"U at closed bonnet on foot preserves passenger")
 tap(KEY_E)
 for i in 340:
  await physics_frame
  if g.mode=="jeep" and g.board.is_empty():break
 print("Boarded ",g.mode, " ",g.objective," ",g.prompt)
 expect(g.mode=="jeep" and g.board.is_empty(),"E enters restored jeep")
 g.damage.restore(d.damage)
 await physics_frame
 tap(KEY_I)
 expect(g.motor.crank_time==0. and g.damage.loss("jeep")==1.,"Ignition explains disabled engine")
 tap(KEY_U)
 expect(g.damage.loss("jeep")==0. and g.passengers.school_active(),"U from driver seat repairs disabled jeep")
 tap(KEY_G)
 expect(g.dialogue!="" and g.actions.size()==3,"G school options from jeep")
 tap(KEY_1)
 tap(KEY_I)
 for i in 50:await physics_frame
 expect(g.motor.running,"I starts repaired engine")
 var from=j.position
 var throttle=InputEventKey.new()
 throttle.keycode=KEY_W
 throttle.pressed=true
 Input.parse_input_event(throttle)
 await physics_frame
 print("W key ",Input.is_key_pressed(KEY_W)," game held ",g.jeep.freeze)
 for i in 95:
  if i%30==0:print("Check force ",j.engine_force," velocity ",j.linear_velocity," rpm ",g.motor.rpm," gear ",g.motor.gear, " ",g.notice)
  await physics_frame
 throttle.pressed=false
 Input.parse_input_event(throttle)
 print("Vehicle moved ",from.distance_to(j.position)," m")
 expect(from.distance_to(j.position)>.8,"Repaired jeep drives")
 tap(KEY_U)
 expect(g.motor.running and g.motor.status!="Serviced","No servicing moving jeep")
 g.save_game()
 var saved=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
 expect(saved.school_trip.get("active")==true and saved.parked_jeep.get("driver")==true,"Save mid-drive with Balan aboard")
 g.set_physics_process(false)
 g.leave_vehicle(g.START)
 g.reset_car()
 g.load_game()
 expect(g.passengers.school_active() and g.pos.distance_to(j.position)<3.1 and j.position.distance_to(g.truck_start)>30.,"Reload beside jeep with Balan")
 g.reset_car()
 g.load_game()
 tap(KEY_R)
 expect(g.mode=="foot" and g.passengers.school_active() and g.pos.distance_to(j.position)<3.1,"R tows to shoulder without dropping Balan")
 g.update_prompt()
 tap(KEY_G)
 tap(KEY_2)
 expect(g.passengers.school_active() and j.position.distance_to(g.truck_start)<.2,"Restart lift at banyan")
 tap(KEY_G)
 tap(KEY_3)
 expect(not g.passengers.chosen and g.cash==d.cash and not g.flags.has("school_lift"),"Cancel clears trip with no fare")
 expect(FileAccess.get_file_as_string(path)==before,"21.1 save is byte-for-byte intact")
 print("RESTORE failures = ",failures)
 quit(0 if failures==0 else 1)
