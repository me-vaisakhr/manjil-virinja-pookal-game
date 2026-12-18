extends SceneTree
class Sample extends Node3D:
 var loan={"voice":preload("res://road_voice.gd").new(),"active":false}
 var contacts={"emitters":[]}
 var audio
 var motor_sound
 var exhaust={"voice":null}
 var village_dog={"voice":AudioStreamPlayer3D.new()}
 var muted=false
 var playback=preload("res://playback.gd").new()
 var viewer
 var mode="foot"
 var test=true
func _init():call_deferred("run")
func run():
 var g=Sample.new()
 root.add_child(g)
 g.add_child(g.village_dog.voice)
 var mix=g.loan.voice
 mix.setup(g,true)
 g.playback.setup(g)
 var i=AudioServer.get_bus_index(mix.BUS)
 var peak=0.
 var sum=0.
 var count=0
 var clipped=0
 var capture=AudioEffectCapture.new()
 capture.buffer_length=2.
 AudioServer.add_bus_effect(i,capture)
 print("Bus ",AudioServer.get_bus_name(i)," output ",AudioServer.get_driver_name()," driver buffer ms ",ProjectSettings.get_setting("audio/driver/output_latency"))
 print("Stack ",AudioServer.get_bus_effect(i,0).get_class()," ",AudioServer.get_bus_effect(i,1).get_class()," gain dB ",g.playback.amplifier.volume_db)
 var valid=AudioServer.get_bus_effect(i,1) is AudioEffectHardLimiter and g.village_dog.voice.bus==mix.BUS and g.playback.amplifier.volume_db<0.
 g.playback.opened=true
 g.playback.sample_motor(g)
 var names=["lorry","auto","bullet","jeep","bus"]
 for k in names.size():
  var p=mix.shots[k]
  p.stream=mix.bank.motor(names[k],false)
  p.volume_db=linear_to_db(.18)
  p.play()
 var last=Time.get_ticks_usec()
 var start=last
 while last-start<3800000:
  await create_timer(.02).timeout
  var now=Time.get_ticks_usec()
  g.playback.step_preview(g,(now-last)*.000001)
  last=now
  var n=capture.get_frames_available()
  if n<=0:continue
  var buf=capture.get_buffer(n)
  for v in buf:
   var value=maxf(absf(v.x),absf(v.y))
   peak=maxf(peak,value)
   if value>=1.:clipped+=1
   sum+=v.length_squared()
   count+=1
 print("Captured ",count," frames  peak ",peak," RMS ",sqrt(sum/maxf(1.,2.*count))," clipped ",clipped," dropped ",capture.get_discarded_frames())
 valid=valid and peak>.02 and count>30000 and clipped==0 and capture.get_discarded_frames()==0
 print("PASS loaded engine and horn mix" if valid else "FAIL audio capture")
 AudioServer.remove_bus_effect(i,2)
 for player in mix.all:player.stop()
 g.playback.stop()
 g.queue_free()
 await create_timer(.45).timeout
 quit(0 if valid else 1)
