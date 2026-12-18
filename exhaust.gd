extends RefCounted

# Eight unevenly spaced firing pulses per loop. The Chetak two-stroke has
# one pulse per crank revolution. The Bullet four-stroke has one per two.
var voice:AudioStreamPlayer
var banks={}
var current=""
func setup(g):
 voice=AudioStreamPlayer.new()
 g.add_child(voice)
 voice.volume_db=-50.
 for kind in ["bullet","scooter"]:banks[kind]=cycle(kind=="bullet")

func cycle(iron):
 var wav=AudioStreamWAV.new()
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.mix_rate=32000
 var n=32000 if iron else 12800
 wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wav.loop_end=n
 var data=PackedByteArray()
 data.resize(n*2)
 var rand0=RandomNumberGenerator.new()
 rand0.seed=809 if iron else 702
 var hiss=0.
 for j in 8:
  var start=roundi(float(j)/8.*n)
  var strength=rand0.randf_range(.87,1.)
  var duration=.125 if iron else .05
  for k in range(n/8):
   var t=float(k)/32000.
   var u=t/duration
   var noise=rand0.randf_range(-1.,1.)
   hiss=lerpf(hiss,noise,.233)
   var phase=TAU*((62. if iron else 131.)*t+.51*(1.-exp(-t*162.)))
   var pulse=(.58*sin(phase)+.25*sin(phase*1.708)+.13*sin(phase*3.27)+hiss*.33)
   var breath=sin(phase*.605)*.237*exp(-u*2.3)
   var pop=(pulse*exp(-u*6.75)+breath)*minf(t*1250.,1.)
   if not iron:pop+=sin(phase*2.91)*.104*exp(-u*2.4)
   if u>.48:pop+=sin((u-.48)*39.)*.044*exp(-(u-.48)*13.)
   data.encode_s16((start+k)*2,roundi(clampf(pop*strength*(1.-smoothstep(.82,1.,u)),-1.,1.)*31304.))
 wav.data=data
 return wav

func tick(g,dt):
 var m=g.riding.active
 if g.test or g.muted or not m or not m.running or g.mode!="moto" or g.frozen or g.show_map or g.help or g.viewer or g.dialogue!="":
  if voice.playing:voice.stop()
  current=""
  return
 if current!=m.kind:
  current=m.kind
  voice.stream=banks[current]
  voice.pitch_scale=1.
  voice.volume_db=-31.
  voice.play()
 voice.pitch_scale=lerpf(voice.pitch_scale,clampf(m.rpm/(960. if current=="bullet" else 1200.),.68,5.1),1.-exp(-dt*26.))
 voice.volume_db=lerpf(voice.volume_db,(-10. if current=="bullet" else -16.)+m.throttle*5.-(2. if g.travel_view else 0.),1.-exp(-dt*12.))
