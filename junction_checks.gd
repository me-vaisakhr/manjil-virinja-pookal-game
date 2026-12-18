extends SceneTree
# godot --headless --path . --fixed-fps 60 --script res://junction_checks.gd -- --test
# Reproduce the Kadavu queue with a parked Bullet at the pedestrian exit.
# Keep every walker and vehicle in the world. Never open a player's save.
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  day=3
  mins=749.29
  leave_vehicle(Vector3(2.723477,.06,-10.344471))
  actor.position.y=surface_height(actor.position.x,actor.position.z)+.04
  oars_and_pedals.restore_bicycle(self,4.82374477,13.511318,-2.69978857)
  var bullet=riding.machines[1]
  var corner=Vector3(-5.17532253,0.,-7.72730255)
  riding.park(self,bullet,corner,-1.38054527)
  var mary=routines.regulars.filter(func(w):return w.who=="Mary").front()
  var auto_car=traffic.filter(func(c):return c.driver=="Basheer").front()
  traffic_brain.reuse_in_test=true
  var dt=1./12.
  var gap=INF
  var auto_gap=INF
  var met=false
  var walked=false
  var visible=true
  var bus_crossed=false
  var before=0
  # Require the original traffic throughput and pickup expiry within 90 s.
  # A departing auto still owns its bay until its tail clears the merge.
  for i in 1177:
   # Reserve the exact auto from the queue instead of choosing the
   # closest driver, who can be in the lane going the other way.
   if i==336:
    check(traffic_brain.kerb.reserve(self,auto_car),"Hail Basheer while traffic waits at the crossing")
    if not auto_car.has("bay"):
     get_tree().quit(1)
     return
    auto_car.called=true
    auto_car.hold=32.
    hailed=auto_car
    var original=auto_car.body.position
    var reservation=auto_car.bay
    check(traffic_brain.kerb._walk(pos,reservation.door)<=20.,"Junction pickup is within a short walk of the passenger")
    cancel_hail()
    check(not hailed and not auto_car.called and auto_car.hold==0. and auto_car.body.position==original and not traffic_brain.jobs.bays.has(reservation),"Cancel future pickup without repositioning the auto or holding its bay")
    check(traffic_brain.kerb.reserve(self,auto_car),"Basheer can take a new hail immediately after cancellation")
    if not auto_car.has("bay"):
     get_tree().quit(1)
     return
    auto_car.called=true
    auto_car.hold=32.
    hailed=auto_car
    before=crossings
   if i==384:
    actor.position=Vector3(5.5,surface_height(5.5,-5.5)+.04,-5.5)
   if i==516 and hailed and hailed.has("bay"):
    actor.position=hailed.bay.get("door",hailed.bay.pos)
    actor.position.y=surface_height(actor.position.x,actor.position.z)+.04
   pos=actor.position
   game_time+=dt
   mins+=.24*dt
   move_bus(dt,true)
   traffic_tick(dt,actor.position,false,false)
   if i%2==0:
    routines.tick(self)
    walk_people(dt*2)
    update_life(dt*2)
   if bus.position.z< -18.:bus_crossed=true
   if hailed and traffic_brain.kerb.parked(hailed) and near_door(hailed,pos):met=true
   var walker_pos=mary.m.root.position
   if walker_pos.z> -6. and walker_pos.z< -4.:walked=true
   visible=visible and mary.m.root.visible and bullet.art.visible and auto_car.body.visible
   var h=traffic_brain.by_body[bullet.art]
   var r=traffic_brain.flat(walker_pos)-h.p
   gap=minf(gap,maxf(absf(r.dot(h.x))-h.h.x,absf(r.cross(h.x))-h.h.y))
   var vehicle=traffic_brain.by_body[auto_car.body]
   auto_gap=minf(auto_gap,-preload("res://separation.gd").depth(vehicle.p,vehicle.x,vehicle.h,h.p,h.x,h.h))
   if i==1080:check(crossings>=before+5 and not hailed and auto_car.hold<=0.,"Pickup expires and traffic moves within 90 seconds")
   if i>=1080 and not auto_car.has("pickup"):break
  check(visible and bullet.art.position.distance_to(corner)<.05,"No despawn or relocation to clear the junction")
  check(walked and gap>=traffic_brain.WALKER_CLEARANCE,"Mary walks around the parked Bullet and reaches the shelter")
  check(bus_crossed,"Parked two-wheeler does not claim crossing priority over the bus")
  check(met and auto_gap>.05,"Auto pulls in clear of the motorcycle and the player reaches its door")
  check(not auto_car.has("pickup"),"The departing auto finishes merging and releases the stop")
  get_tree().quit(failures)
func _init():
 if not OS.get_cmdline_user_args().has("--test"):
  printerr("Run with -- --test")
  quit(2)
  return
 call_deferred("run_it")
func run_it():root.add_child(Trial.new())
