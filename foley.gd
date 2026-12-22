extends RefCounted
# Short one-shots, synthesised once. Each contact is a noise impulse and
# a damped resonance. Separate emitters allow wood, shoes and water to overlap.
var bank={}
var emitters=[]
var cursor=0
const RATE=24000
func setup(g):
 if g.test or DisplayServer.get_name()=="headless":return
 for i in 6:
  var emitter=AudioStreamPlayer3D.new()
  g.add_child(emitter)
  emitter.unit_size=3.5
  emitter.max_distance=22.
  emitter.max_db=-5.
  emitters.append(emitter)
 for kind in ["wood","shoe","wet","latch","splash","pull","tea","glass","sizzle","sand"]:bank[kind]=make_sample(kind)

 for kind in DINING:
  bank[kind]=make_sample(kind)
  alternate[kind]=_food(kind,1)

# Contact is the mouth touching the rim or the bite leaving the fingers.
# Each sound dies away before the glass or hand is lowered. Cache a second
# articulation so repeated sips do not play the same noise back to back.
const DINING={"sip":.59,"bite":.35,"crunch":.40}
var alternate={}
func _food(kind:String,variant:int):
 var frames=roundi(DINING[kind]*RATE)
 var pcm=PackedFloat32Array()
 pcm.resize(frames)
 var random=RandomNumberGenerator.new()
 random.seed=kind.hash()+variant*167
 var sip=kind=="sip"
 var crisp=kind=="crunch"
 var throat=0.
 var middle=0.
 var high=0.
 var next=.036
 var impulse=0.
 var frequency=0.
 var resonance=0.
 var jaw=0.
 var swallowed_at=.345+random.randf_range(-.028,.028)
 for i in frames:
  var t=i/float(RATE)
  var u=i/float(frames)
  var raw=random.randf_range(-1.,1.)
  high+=.34*(raw-high)
  middle+=.094*(high-middle)
  throat+=.048*(middle-throat)
  # Each air pocket or fragment excites a different mouth resonance.
  if t>=next:
   next=t+random.randf_range(.008,.042) if crisp else t+random.randf_range(.013,.055)
   impulse=random.randf_range(.46,1.)
   frequency=random.randf_range(1180.,2380.) if crisp else random.randf_range(332.,860.)
   resonance=0.
  impulse*=.984 if crisp else .992
  resonance+=TAU*frequency*(1.37-impulse*.77)/RATE
  var v=0.
  if sip:
   var intake=smoothstep(0.,.061,t)*(1.-smoothstep(.23,.347,t))
   var air=(high-middle)*.037+middle*.153
   var hiss=(air+sin(resonance)*impulse*.113)*intake*(.32+.11*sin(55.*t)+.6*impulse)
   v=hiss
   var d=t-swallowed_at
   if d>=0.:
    var bob=sin(TAU*(179.*d+73.*d*d))
    var swallow=exp(-d*42.)+.45*exp(-absf(d-.072)*53.)
    v+=(.46*throat+.09*middle+.071*bob)*swallow*minf(1.,d*151.)
  else:
   var attack=exp(-absf(t-.045)*43.)
   var chew=exp(-absf(t-.192)*41.)
   jaw+=TAU*(140.+115.*attack+67.*chew+51.*middle)/RATE
   var pulp=middle*.245+throat*.18+sin(jaw)*.009
   v=(pulp+sin(resonance)*impulse*.087)*(attack+.47*chew)
   if crisp:
    var crackle=raw*.31+high*.69+middle*.38+sin(resonance)*.25
    v+=crackle*impulse*(1.-smoothstep(.12,.29,t))*.45
  if not crisp:
   var tap=.018 if not sip else .28
   var tx=t-tap
   if tx>0.:v+=sin(TAU*(456.*tx+5000.*tx*tx))*exp(-tx*135.)*.094
  pcm[i]=v*minf(1.,t/.008)*minf(1.,(1.-u)*7.)
 var wave=preload("res://soundscape.gd").wav(pcm,false,.104)
 # Re-fade the first and last 2 ms after removing the DC offset.
 var samples=wave.data
 for i in 48:
  for edge in [i,frames-1-i]:
   samples.encode_s16(2*edge,roundi(samples.decode_s16(2*edge)*i/48.))
 wave.data=samples
 return wave

func make_sample(kind):
 if kind in DINING:return _food(kind,0)
 var length={"wet":.24,"wood":.22,"shoe":.18,"latch":.32,"splash":.32,"pull":.424,"tea":1.09,"glass":.32,"sizzle":1.72,"sand":.53}[kind]
 var wav=AudioStreamWAV.new()
 wav.mix_rate=RATE
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 var n=int(length*RATE)
 var data=PackedByteArray()
 data.resize(n*2)
 var rand0=RandomNumberGenerator.new()
 rand0.seed=457
 var low=0.
 var soft=0.
 var phase=0.
 for i in n:
  var t=float(i)/RATE
  var u=t/length
  var a=rand0.randf_range(-1.,1.)
  low=lerpf(low,a,.32)
  soft=lerpf(soft,low,.097)
  var v=0.
  if kind=="sizzle":
   # High hiss from the hot iron with short, irregular bursts of steam.
   phase*=.952
   if absf(a)>.994:phase=.45+.32*absf(low)
   v=((a-low)*(.14+phase)+.17*(low-soft))*smoothstep(0.,.065,u)*(1.-smoothstep(.29,1.,u))
  elif kind=="tea":
   phase+=TAU*(440.+900.*u+low*450.)/RATE
   var bubbles=sin(phase)*.065+sin(phase*2.26)*.031
   v=(bubbles+.42*soft+.22*(low-soft)+a*.036)*pow(maxf(0.,sin(PI*u)),.67)
  elif kind=="glass":
   v=(.45*sin(TAU*1674.*t)+.21*sin(TAU*3321.*t))*exp(-t*19.)+.76*a*exp(-t*205.)
  elif kind=="sand":
   # A short granular rush with a soft thud as the wet load lands.
   var fall=smoothstep(0.,.12,u)*(1.-smoothstep(.21,1.,u))
   v=(soft*.78+(low-soft)*.46+(a-low)*.095)*fall
   v+=sin(t*439.)*.14*exp(-18.*t)
  elif kind=="wood":
   v=(sin(818.*t)*.53+sin(1511.*t)*.21)*exp(-t*31.)+low*exp(-t*69.)
  elif kind=="shoe":
   v=(sin(t*565.)*.51+soft)*exp(-t*31.)+low*.32*exp(-t*18.)+a*.24*exp(-t*130.)
  elif kind=="wet":
   v=(.63*sin(t*522.)+soft)*exp(-t*33.)
   v+=(.35*a+.71*low)*sin(PI*u)*exp(-u*2.3)
   if u>.21:v+=.068*sin((2244.+1168.*u)*t)*exp(-11.*(u-.21))
  elif kind=="latch":
   var d=maxf(0.,t-.062)
   v=low*exp(-t*131.)+.22*sin(t*10621.)*exp(-t*86.)
   if t>.062:v+=(soft*.745+.57*sin(558.*d)+.25*sin(782.*d))*exp(-d*21.)+.48*a*exp(-d*90.)
  else:
   var w=sin(pow(u,.66)*PI)
   var hi=kind=="splash"
   phase+=TAU*(387.+755.*u+soft*951.)/RATE
   v=(soft*1.21+(low-soft)*(.63 if hi else .24)+sin(phase)*.039)*w*(1.14-.52*u)
  data.encode_s16(i*2,int(clampf(v*minf(t/.0025,1.)*minf((length-t)*72.,1.),-.98,.98)*26200.))
 wav.data=data
 return wav

func emit(g,kind,point,volume=-9.):
 if g.muted or emitters.is_empty() or g.cam.global_position.distance_to(point)>23.:return
 var p=emitters[cursor]
 cursor=(cursor+1)%emitters.size()
 p.stream=bank[kind]
 if alternate.has(kind):
  bank[kind]=alternate[kind]
  alternate[kind]=p.stream
 p.volume_db=volume
 p.pitch_scale=1.+.057*sin(g.game_time*23.)
 p.position=point
 p.play()

func contacts(g,kind,old,now,m):
 var beats={"bus":[.235,.322,.402,.474,.546,.64,.74,.855],"boat":[.267,.568,.751],"jeep":[.232,.551,.819],"lorry":[.253,.51,.732],"other":[.258,.664,.871]}
 if kind=="bus" and g.bus_entry(g.bus_art)<0.:
  var count=12 if m==g.hero else 7
  var across=.796 if m==g.hero else .758
  beats.bus.resize(5)
  for j in range(1,count+1):beats.bus.append(lerpf(.546,across,float(j)/count))
  beats.bus.append(.862)
 for beat in beats.get(kind,beats.other):
  if (old<beat and now>=beat) or (old>=beat and now<beat):
   emit(g,"wood" if kind=="boat" else "shoe",m.hips.global_position-Vector3.UP*.47,-10.)

