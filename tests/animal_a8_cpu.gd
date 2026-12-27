extends SceneTree
# Run against each PCK separately. No rendering, physics-server stepping,
# NPC traffic or frame limiter is timed. The existing distance tiers stay on.
const DT=1./60.
const COUNT=1200
var g
var elapsed=0.

func _initialize():run.call_deferred()

func sample():
 elapsed+=DT
 g.mins+=DT*.24
 g.game_time=elapsed
 g.fauna.tick(g,DT)
 g.wildlife.village.tick(g,DT,g.pos,elapsed)
 g.village_dog.tick(g,DT,g.pos,true,false,false)
 g.village_dog.animate(g,DT)

func run():
 seed(19860421)
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.test=true
 g.muted=true
 g.day=1
 g.leave_vehicle(Vector3(2.,0.,12.))
 g.pos=Vector3(2.,g.surface_height(2.,12.),12.)
 g.actor.position=g.pos
 g.wildlife.village.rng.seed=2634
 g.fauna.rng.seed=5892
 g.village_dog.rng.seed=91
 g.wander_rng.seed=217
 g.mode="foot"
 g.speed=0.
 var stats={}
 for phase in ["day","rain","dusk"]:
  g.mins={"day":830.,"rain":940.,"dusk":1082.}[phase]
  g.raining=phase=="rain"
  g.weather_amount=1. if g.raining else 0.
  for i in 120:sample()
  var start=Time.get_ticks_usec()
  for i in COUNT:sample()
  stats[phase]=(Time.get_ticks_usec()-start)/(1000.*COUNT)
 print("CPU ",JSON.stringify({"a8":"routines" in g.fauna,"birds":g.wildlife.village.flock.size(),"herd":g.fauna.herd.size(),"dog":1,"ticks_per_phase":COUNT,"ms_per_tick":stats}))
 quit()
