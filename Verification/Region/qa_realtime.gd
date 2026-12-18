extends "./qa_npc.gd"

func go():
 dt=1./60.
 var args=OS.get_cmdline_user_args()
 trial_clock=Time.get_ticks_msec()
 setup()
 g.set_physics_process(true)
 g.jeep.freeze=false
 if args.has("private"):g.select_service("privatebus")
 observe()
 for frame in (180*60):
  await physics_frame
  clock=frame*dt
  observe()
  if frame%1800==1799:
   print("LIVE t=",g.game_time," elapsed=",Time.get_ticks_msec()-trial_clock," actor ",g.actor.position," bus ",g.bus.position," passes ",g.passed," stops ",stops.keys()," longest stop ",phase_wait.values().max()," wet ",g.weather_amount)
   if frame%3600==3599:show_state()
 check(absf(g.game_time-180.)<.1,"whole game ran at 60 physics frames per second")
 check(stops.size()==6,"all 6 directional bus stops with full simulation")
 check(g.passed.min()>=1,"all crossing directions progress")
 check(collision_log.is_empty(),"no vehicle body overlap")
 check(jumps==0,"no visible teleports")
 check(phase_distance.values().min()>90.,"all drivers advanced at least 90m")
 check(dead_movement.values().max()<90.,"no driver cycles in place")
 check(phase_wait.values().max()<80.,"no long stalls")
 print("LIVE QA ",failures," failures, pairs ",pair_checks," closest ",closest," bus queues ",queued," decisions ",g.traffic_brain.decisions)
 g.free()
 quit(1 if failures else 0)
