extends SceneTree

const Meter=preload("res://frame_meter.gd")

func _initialize():
 var m=Meter.new()
 var now=0
 assert(m.sample(now)==null)
 # 95 regular intervals, 4 slower frames and one brief stall.
 var timing
 for i in 100:
  now+=19000 if i%20 else (99000 if i==60 else 24000)
  timing=m.sample(now)
  if i<99:assert(timing==null)
 assert(is_equal_approx(timing.p95,19.) and is_equal_approx(timing.peak,99.))
 assert(is_equal_approx(timing.fps,50.))
 assert(m.intervals.is_empty())
 # A new window carries the boundary timestamp and no old spikes.
 for i in 100:
  now+=20000
  timing=m.sample(now)
 assert(timing.fps==50. and timing.p95==20. and timing.peak==20.)
 m.sample(now+1000)
 m.reset()
 assert(m.intervals.is_empty() and m.sample(now+10000000)==null)
 now+=10000000
 # Fast rendering cannot grow the window without bound.
 for i in Meter.CAPACITY:
  now+=1000
  timing=m.sample(now)
 assert(timing.fps==1000. and timing.p95==1. and timing.peak==1.)
 assert(Meter.reading("GPU",0.,"ms")=="" and Meter.reading("GPU",NAN,"ms")=="")
 assert(Meter.reading("GPU",6.3,"ms")=="GPU 6.3ms")
 m.free()
 var game=Node.new()
 Meter.install(game)
 assert(game.get_child_count()==0)
 game.free()
 print("PASS drawn-frame p95, stalls, reset, bounded storage, unavailable monitors and default off")
 quit()
