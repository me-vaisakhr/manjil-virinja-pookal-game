extends SceneTree
class Bench extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  traffic_brain.reuse_in_test=true
  day=3
  mins=749.29
  leave_vehicle(Vector3(2.723477,.06,-10.344471))
  riding.restore(self,[[-6.75,12.35,1.57,5.0],[-5.17532253,-7.72730255,-1.38054527,9.981]])
  for step in 2:
   if step:
    for j in 372:
     move_bus(1./12.,true)
     traffic_tick(1./12.,actor.position,false,false)
   var times=[]
   var totals=[0,0,0,0,0]
   for i in 90:
    var t=Time.get_ticks_usec()
    var dt=1./60.
    game_time+=dt
    atmosphere.advance(self,dt)
    paddy.tick(self,dt)
    groves.tick(self,dt)
    shops.tick(self)
    bazaar.tick(self)
    routines.tick(self)
    var start=Time.get_ticks_usec()
    totals[0]+=start-t
    move_bus(dt,true)
    traffic_tick(dt,actor.position,false,false)
    var t2=Time.get_ticks_usec()
    totals[1]+=t2-start
    district_life.tick(self,dt)
    walk_people(dt)
    update_life(dt)
    var t3=Time.get_ticks_usec()
    totals[2]+=t3-t2
    finish_people(dt)
    fauna.animate(self,dt)
    village_dog.animate(self,dt)
    groves.animate(self,dt)
    paddy.animate(self,dt)
    staff_jobs.tick(self,dt)
    commons.tick(self,dt)
    hunger.tick(self,dt)
    tea_service.tick(self,dt)
    waiter.tick(self,dt)
    cafe.tick(self,dt)
    var t4=Time.get_ticks_usec()
    totals[3]+=t4-t3
    update_goal()
    update_prompt()
    update_camera(dt)
    totals[4]+=Time.get_ticks_usec()-t4
    times.append(Time.get_ticks_usec()-t)
   times.sort()
   print("Time per system us ",totals.map(func(v):return int(v/90.))," Median ",times[45]," p95 ",times[85]," max ",times.back())
  get_tree().quit()
func _init():call_deferred("go")
func go():root.add_child(Bench.new())
