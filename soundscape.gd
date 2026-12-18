extends RefCounted

# Original mono sources. A ring contains complete engine cycles so crank
# phase and the order of the firing cylinders match at the loop boundary.
# Two recordings per motor keep the resonances of the metal, airbox and
# exhaust closer to fixed frequencies as the speed changes.
const RATE=24000
# idle reference RPM, working reference RPM, pulses per 2 turns, exhaust
# resonance, inlet resonance, combustion edge, cam chatter, irregularity.
const TYPES={
 "taxi":[960,2640,4,92.,213.,.27,.18,.027],
 "saloon":[1080,3000,4,123.,276.,.33,.16,.023],
 "jeep":[960,2520,4,108.,247.,.48,.44,.049],
 "auto":[1440,3600,2,169.,452.,.84,.30,.054],
 "pinkauto":[1320,3480,2,148.,405.,.72,.32,.063],
 "matador":[960,2280,4,86.,189.,.78,.81,.051],
 "lorry":[840,1800,6,72.,161.,.81,.93,.041],
 "goods":[840,1680,6,64.,146.,.87,.95,.045],
 "classic":[840,1680,6,81.,178.,.89,.92,.054],
 "bus":[840,1800,6,69.,144.,.75,.74,.039],
 "privatebus":[840,1920,6,78.,162.,.78,.72,.036],
 "scooter":[1440,3840,2,197.,539.,.67,.23,.05],
 "bullet":[960,2880,1,83.,183.,.64,.50,.057]
}
const LENGTH={"starter":.56,"kick":.26,"catch":.32,"stop":.45,"shift":.21,
 "hiss":.93,"brake":.48,"thump":.41,"clack":.29,"horn":.47,
 "airhorn":.58,"beep":.34,"koel":1.68,"myna":.95,"thunder":3.2,
 "water":3.1,"insects":3.6,"rain":2.83,"leaves":3.7,"tyres":1.4,"spokes":.86}
const LOOPED=["water","insects","rain","leaves","tyres","spokes"]
var loops={}
var samples={}

static func wav(samples0:PackedFloat32Array,repeat:bool,target:float):
 var n=samples0.size()
 var sum=0.
 var peak=0.
 var mean=0.
 for v in samples0:mean+=v
 mean/=n
 for v in samples0:
  var amplitude=v-mean
  sum+=amplitude*amplitude
  peak=maxf(peak,absf(amplitude))
 var gain=minf(.95/maxf(peak,.0001),target/sqrt(maxf(.000001,sum/n)))
 var pcm=PackedByteArray()
 pcm.resize(n*2)
 for i in n:
  pcm.encode_s16(i*2,roundi((samples0[i]-mean)*gain*32767.))
 var out=AudioStreamWAV.new()
 out.mix_rate=RATE
 out.format=AudioStreamWAV.FORMAT_16_BITS
 out.data=pcm
 if repeat:
  out.loop_mode=AudioStreamWAV.LOOP_FORWARD
  out.loop_end=n
 return out

# Band-limit the valve and combustion transients before pitch shifting them.
# The five-tap binomial kernel wraps across the same seam as the player.
# This runs once at load time, never in a physics or rendering tick.
static func condition_motor(source:AudioStreamWAV):
 var pcm=source.data
 var n=pcm.size()
 if n<12:return source
 var a=pcm.decode_s16(n-4)
 var b=pcm.decode_s16(n-2)
 var c=pcm.decode_s16(0)
 var d=pcm.decode_s16(2)
 var first=c
 var second=d
 for i in range(0,n-4,2):
  var e=pcm.decode_s16(i+4)
  pcm.encode_s16(i,(a+4*b+6*c+4*d+e)>>4)
  a=b
  b=c
  c=d
  d=e
 # Keep the circular filter symmetric without reading back filtered samples.
 pcm.encode_s16(n-4,(a+4*b+6*c+4*d+first)>>4)
 pcm.encode_s16(n-2,(b+4*c+6*d+4*first+second)>>4)
 source.data=pcm
 return source

func motor(key:String,working:bool):
 var id=key+("+" if working else "-")
 if loops.has(id):return loops[id]
 var p=TYPES[key]
 var rpm=p[int(working)]
 var rng=RandomNumberGenerator.new()
 rng.seed=rpm*27+int(p[3])
 var buffer=PackedFloat32Array()
 buffer.resize(RATE)
 var count=rpm*p[2]/120
 var firing_hz=float(count)
 var duration=1./firing_hz
 var jitter=p[7]*(.41 if working else 1.)
 var rasp=p[5]
 var cam=p[6]
 var burst=.074 if p[2]>1 else .13
 var lows=0.
 var hiss=0.
 var duct=0.
 var tick=0.
 var clatter=0.
 # Each power stroke launches a shaped pressure wave followed by reflected
 # pulses in the pipe. Ring overlaps wrap onto the next beat.
 for n in count:
  var offset=roundi((n+jitter*(.65*sin(n*TAU*2./count)+.35*rng.randf_range(-1.,1.)))*RATE/count)
  var lift=(1.+.081*cos(TAU*n/p[2]))*rng.randf_range(.864,1.12)
  var growl=p[3]*rng.randf_range(.969,1.03)
  var spring=p[4]*rng.randf_range(.956,1.044)
  for j in int(burst*RATE):
   var t=j/float(RATE)
   var h=rng.randf_range(-1.,1.)
   hiss+=.49*(h-hiss)
   lows+=.083*(hiss-lows)
   var attack=minf(t*1650.,1.)*(1.-smoothstep(.72,1.,t/burst))
   var bend=.42*(1.-exp(-t*270.))
   var puff=sin(TAU*(growl*t+bend))*exp(-t*46.)*.85
   var shell=sin(TAU*(spring*t+bend*.61))*exp(-t*71.)*(.27+.44*rasp)
   var pipe=sin(TAU*(growl*.61*t+bend*.41))*exp(-t*35.)*.38
   var hot=(hiss*.48+lows*1.18+sin(TAU*(spring*2.18*t+bend))*.35)*exp(-t*105.)*rasp
   var knock=(h*.28+sin(TAU*spring*4.24*t)*.35)*exp(-t*350.)*cam
   var v=lift*attack*(puff+shell+pipe+hot+knock)
   var valve=maxf(0.,t-minf(.013,duration*.51))
   v+=minf(1.,valve*3100.)*exp(-valve*455.)*(.31*sin(TAU*1654.*valve)+h*.31)*cam
   var i=posmod(offset+j,RATE)
   buffer[i]+=v
 for i in RATE:
  var t=i/float(RATE)
  var rotor=TAU*firing_hz*t+.064*sin(TAU*3.*t)+.024*sin(TAU*11.*t)
  var gear=TAU*t*rpm/60.
  var h=rng.randf_range(-1.,1.)
  tick+=.245*(h-tick)
  duct+=.039*(tick-duct)
  clatter+=.48*(tick-clatter)
  # Mid harmonics make the body of the motor audible on small speakers.
  var roar=sin(rotor)*.22+sin(2.*rotor-.45)*.19+sin(3.*rotor+.31)*.112+sin(4.*rotor+.9)*.069
  if p[2]==1:roar*=.38
  var fan=sin(gear*4.+.06*sin(gear))*.057+sin(gear*9.)*.027
  var air=(duct*.59+clatter*.106)*(.79+.21*cos(rotor))
  buffer[i]=tanh((buffer[i]+roar+fan+air*(1.52 if working else .64))*1.31)
 var sample=condition_motor(wav(buffer,true,.264 if working else .239))
 loops[id]=sample
 return sample

func effect(key:String):
 if samples.has(key):return samples[key]
 var length=LENGTH[key]
 var n=roundi(RATE*length)
 var out=PackedFloat32Array()
 out.resize(n)
 var random=RandomNumberGenerator.new()
 random.seed=key.hash()
 var soft=0.
 var low=0.
 var air=0.
 var phase=0.
 var phase2=0.
 var drop=0.
 var drip=0.
 var tone=0.
 for i in n:
  var t=i/float(RATE)
  var u=t/length
  var raw=random.randf_range(-1.,1.)
  air+=.43*(raw-air)
  soft+=.104*(air-soft)
  low+=.023*(soft-low)
  var v=0.
  match key:
   "starter":
    phase+=TAU*(296.+67.*u+34.*sin(t*51.))/RATE
    var burst=pow(.5+.5*sin(51.*t),2.)
    v=(.5*sin(phase)+.34*sin(phase*2.)+.19*sin(phase*5.)+air*.8)*(.16+.41*burst)+burst*(sin(phase*.21)*.71+soft*.36)
   "kick","shift","clack","thump":
    var strike=.083 if key=="shift" else (.054 if key=="clack" else .041)
    var k=maxf(0.,t-strike)
    v=(air+sin(TAU*t*336.)*.37)*exp(-t*68.)
    if k>0.:
     var freq={"kick":132.,"shift":196.,"clack":103.,"thump":62.}[key]
     v+=(sin(TAU*k*freq)*.69+sin(TAU*k*freq*1.65)*.32+air+soft)*exp(-k*(17. if key=="thump" else 36.))
     if key=="kick":v+=.32*sin(904.*k+380.*k*k)*exp(-k*11.)
   "catch","stop":
    phase+=TAU*(72.+(126.*u if key=="catch" else 96.*(1.-u)))/RATE
    v=(sin(phase)+.43*sin(phase*1.5)+air*.36)*exp(-u*3.1)*(.6+.4*sin(t*87.))
   "hiss":v=(raw*.36+air+soft*.93)*pow(1.-u,2.)*(.85+.15*sin(37.*t))*minf(t*21.,1.)
   "brake":
    phase+=TAU*(1039.+49.*sin(t*23.)-80.*u)/RATE
    v=sin(PI*u)*(.31*sin(phase)+.087*sin(phase*2.)+air*.32+soft*.86)
   "airhorn","horn","beep":
    var f=151. if key=="airhorn" else (332. if key=="horn" else 442.)
    phase+=TAU*f*(1.-.08*exp(-t*86.)-.05*smoothstep(.83,1.,u))/RATE
    phase2+=TAU*f*(1.239 if key=="airhorn" else 1.189)/RATE
    v=tanh(1.32*(sin(phase)+.39*sin(phase*2.)+.51*sin(phase*3.)+.11*sin(phase*5.)+.72*sin(phase2)+.13*sin(phase2*4.)+air*.078))*(1.-smoothstep(.78,1.,u))
   "koel","myna":
    var period=.84 if key=="koel" else .239
    var b=fposmod(t,period)/period
    var hz=625.+285.*smoothstep(.27,.7,b)+41.*floor(t/period) if key=="koel" else 1930.+539.*sin(TAU*b*.76)+269.*sin(18.*t)
    phase+=TAU*(hz+23.*sin(55.*t))/RATE
    v=(sin(phase)+.21*sin(phase*2.)+.13*sin(phase*3.))*(smoothstep(.02,.16,b)-smoothstep(.51,.82,b))
   "thunder":
    var storm=exp(-u*2.3)*(.83+.2*sin(12.*t)+.19*sin(21.*t))
    v=(low*1.27+soft*exp(-t*4.)*.51+sin(TAU*49.*t+2.*sin(18.*t))*.041)*storm*minf(1.,t*9.)
   "water":
    if raw>.9982:
     drip=1.
     tone=random.randf_range(321.,719.)
    phase+=TAU*tone*(1.66-.66*drip)/RATE
    drip*=.9983
    v=(soft*.82+low*.94+air*.21)*(.84+.19*sin(TAU*u*4.)+.11*sin(TAU*u*9.))+sin(phase)*drip*.076
   "insects":
    var chirp=pow(.5+.5*sin(TAU*u*68.),4.)*smoothstep(.15,.45,sin(TAU*9.*u))
    v=(.64*sin(TAU*14362.*u)+.23*sin(TAU*15316.*u))*chirp+.19*sin(TAU*11928.*u)*pow(.5+.5*cos(TAU*41.*u),3.)+.15*(raw-air)
   "rain":
    if raw>.9989:drop=random.randf_range(.48,1.)
    drop*=.996
    v=air*.59+raw*.11+soft*.96+(raw-air)*drop*.6
   "leaves":v=(low*1.72+soft*.48+air*.091)*(.76+.2*cos(TAU*2.*u)+.13*sin(TAU*u*5.))
   "tyres":v=(low*1.29+soft*.61+air*.29+raw*.046)*(.86+.042*sin(TAU*16.*u))
   "spokes":
    var tooth=fposmod(u*33.,1.)
    v=(air*.55+sin(TAU*1714.*u)*.42)*exp(-8.*tooth)+soft*.35
  # Blend a short tail into the head for a seamless, non-gated ambience.
  if not key in LOOPED:v*=minf(1.,t/.005)*minf(1.,(length-t)/.032)
  out[i]=v
 if key in LOOPED:
  var count=roundi(.03*RATE)
  for i in count:out[i]=lerpf(out[n-count+i],out[i],smoothstep(0.,1.,i/float(count)))
  out.resize(n-count)
 samples[key]=wav(out,key in LOOPED,.185)
 return samples[key]

# Pre-bake with save_bank once for distribution. Flat signed 16-bit PCM
# avoids importing a directory of individual WAV resources. The same
# generators above can supply any missing bank on development builds.
const BANK_PATH="res://fleet/soundscape.kv"
const SCHEMA="KWAVE16C"
const LEGACY="KWAVE16B"
func save_bank(path=BANK_PATH):
 var f=FileAccess.open(path,FileAccess.WRITE)
 if not f:return false
 f.store_buffer(SCHEMA.to_ascii_buffer())
 for k in TYPES:
  for up in [false,true]:
   var data=motor(k,up).data
   f.store_32(data.size())
   f.store_buffer(data)
 for k in LENGTH:
  var data=effect(k).data
  f.store_32(data.size())
  f.store_buffer(data)
 f.close()
 return true

func read_bank(path=BANK_PATH):
 if not FileAccess.file_exists(path):return false
 var f=FileAccess.open(path,FileAccess.READ)
 if not f:return false
 var schema=f.get_buffer(SCHEMA.length()).get_string_from_ascii()
 if schema not in [SCHEMA,LEGACY]:return false
 var generated={}
 var hits={}
 var ids=[]
 for key in TYPES:ids.append_array([key+"-",key+"+"])
 for key in ids+LENGTH.keys():
  var loops0=key in ids
  var expected=RATE if loops0 else roundi(RATE*LENGTH[key])-(roundi(.03*RATE) if key in LOOPED else 0)
  var count=f.get_32()
  if count!=expected*2 or count>f.get_length()-f.get_position():return false
  var source=AudioStreamWAV.new()
  source.mix_rate=RATE
  source.format=AudioStreamWAV.FORMAT_16_BITS
  source.data=f.get_buffer(count)
  if loops0 or key in LOOPED:
   source.loop_mode=AudioStreamWAV.LOOP_FORWARD
   source.loop_end=expected
  if loops0:generated[key]=condition_motor(source) if schema==LEGACY else source
  else:hits[key]=source
 if f.get_position()!=f.get_length():return false
 loops=generated
 samples=hits
 return true
