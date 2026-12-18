extends RefCounted

const Source=preload("res://soundscape.gd")
const Mix=preload("res://road_voice.gd")
const Data=preload("res://road_dynamics.gd")

static func run(g):
 if not g.test:return
 var s=Source.new()
 var ok=s.read_bank()
 g.check(ok and s.loops.size()==26 and s.samples.size()==21,"PCM bank has two engine ranges per motor and 21 environmental and control recordings")
 if not ok:return
 var distinct={}
 var energy=true
 var edges=true
 for key in s.loops:
  var src=s.loops[key]
  var pcm=src.data
  distinct[pcm.hex_encode().sha256_text()]=true
  var rms=0.
  var high=0.
  for i in range(0,pcm.size(),6):
   var v=pcm.decode_s16(i)/32768.
   rms+=v*v
   high=maxf(high,absf(v))
  var level=sqrt(rms/(pcm.size()/6.))
  energy=energy and level>.105 and level<.31 and high<.99
  edges=edges and src.loop_mode==AudioStreamWAV.LOOP_FORWARD and src.loop_end==Source.RATE and src.mix_rate==Source.RATE
 g.check(energy and distinct.size()==26 and edges,"every idle and power loop is distinct, audible and unclipped")
 var slots=[{"gain":.13},{"gain":.19},{"gain":.29},{"gain":.31},{"gain":.35}]
 Mix.trim_crowd(slots)
 var energy_sum=0.
 for slot in slots:energy_sum+=slot.gain*slot.gain
 g.check(is_equal_approx(sqrt(energy_sum),Mix.CROWD_BUDGET) and is_equal_approx(slots[0].gain/slots[-1].gain,.13/.35),"Five engines share peak headroom without reversing their distance balance")
 var quiet=[{"gain":.18}]
 Mix.trim_crowd(quiet)
 g.check(quiet[0].gain==.18,"One nearby engine keeps its natural level")
 var test_wave=AudioStreamWAV.new()
 var data=PackedByteArray()
 data.resize(48)
 data.encode_s16(0,16000)
 test_wave.data=data
 var filtered=Source.condition_motor(test_wave).data
 g.check(filtered.decode_s16(0)==6000 and filtered.decode_s16(2)==4000 and filtered.decode_s16(46)==4000 and filtered.decode_s16(44)==1000,"Motor smoothing wraps symmetrically across the loop seam")
 for i in 24:data.encode_s16(i*2,8000 if i%2==0 else -8000)
 test_wave.data=data
 var chatter=Source.condition_motor(test_wave).data
 var clean=true
 for i in 24:
  if chatter.decode_s16(i*2)!=0:clean=false
 g.check(clean,"Out-of-band valve noise filtered before high RPM playback")
 var valid=true
 var all_gears=true
 for key in Data.ENGINES:
  var gear=1
  var prev=0.
  for i in 250:
   var frame=Mix.rolling_rpm(key,i*.11,gear)
   valid=valid and frame.x<=Data.ENGINES[key][3] and frame.x>=Data.ENGINES[key][2]-.1 and frame.is_finite()
   all_gears=all_gears and int(frame.y)>=gear and int(frame.y)<=gear+1
   gear=int(frame.y)
   prev=frame.x
  valid=valid and prev>Data.ENGINES[key][2] and gear>1
 g.check(valid and all_gears,"traffic gear estimates climb through each vehicle’s own ratios")
 g.check(Mix.attenuation(1.)>Mix.attenuation(15.) and Mix.attenuation(61.)==0. and Mix.level_at(1.,0.)>Mix.level_at(1.,.2),"nearby voices attenuate and gear changes interrupt engine load")
 var patch=g.loan.voice
 var flags={"muted":false,"frozen":false,"show_map":false,"viewer":null,"wardrobe":null,"help":false}
 var latch=not patch.silenced(flags)
 for key in flags:
  var old=flags[key]
  flags[key]=true
  latch=latch and patch.silenced(flags)
  flags[key]=old
 g.check(latch,"mute, pause, map, studio and help consistently silence the mixer")
 var wet=preload("res://foley.gd").new().make_sample("wet")
 g.check(wet.data.size()>7000 and s.effect("water").loop_end>0 and s.effect("rain").loop_end>0 and s.effect("insects").loop_end>0,"wet footsteps and river, rain and night layers present")
