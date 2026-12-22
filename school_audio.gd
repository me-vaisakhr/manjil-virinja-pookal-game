extends RefCounted

# Small, dry mono one-shots. Keep the bell on its own source so a passing
# bus, a kick or a cupboard sound cannot cut off its decay.
const Source=preload("res://soundscape.gd")
const RATE=12000
const LENGTH={"bell":2.15,"slate":.53,"paper":.41,"tiffin":.48,"kick":.22,"bat":.19,"claps":.84}
var bank={}
var bell
var voices=[]
var rng=RandomNumberGenerator.new()
var wait=0.
var model
var delivery=false
var last_kick=0.
var goals=0
var runs=0

func setup(g,mixer):
 rng.seed=51429
 bell=mixer.player(g,true)
 for i in 3:voices.append(mixer.player(g,true))
 for key in LENGTH:bank[key]=sample(key)
 bank["chatter"]=chatter()
 for key in ["shoe","wood"]:
  if "bank" in g.contacts and g.contacts.bank.has(key):bank[key]=g.contacts.bank[key]
 bell.stream=bank.bell

static func sample(key):
 var r=RandomNumberGenerator.new()
 r.seed=key.hash()
 var duration=LENGTH[key]
 var count=roundi(duration*RATE)
 var out=PackedFloat32Array()
 out.resize(count)
 var low=0.
 var soft=0.
 var burst=0.
 for i in count:
  var t=i/float(RATE)
  var u=t/duration
  var a=TAU*t
  var raw=r.randf_range(-1.,1.)
  low+=.54*(raw-low)
  soft+=.16*(low-soft)
  var value=0.
  match key:
   "bell":
    # Inharmonic modes of a hanging brass bell. The slightly split pair
    # beats as it decays, while the clapper and upper partials die quickly.
    var body=.2*sin(a*229.)+.42*sin(a*467.)+.17*sin(a*469.8)
    var rim=.25*sin(a*556.)+.36*sin(a*713.)+.49*sin(a*970.)
    var hit=.43*sin(a*1298.)+.29*sin(a*1591.)+.19*sin(a*2019.)+.12*sin(a*2806.)
    value=body*exp(-t*2.25)+rim*exp(-t*3.7)+hit*exp(-t*7.)+.75*low*exp(-t*119.)
   "slate":
    var scratch=(.24+.76*absf(sin(29.*t+.65*sin(47.*t))))*(low-soft+.08*raw)
    value=(scratch*.27+soft)*sin(u*PI)*(.54+.27*sin(t*57.)+.18*sin(t*347.))
   "paper":
    var fold=exp(-absf(t-.075)*28.)+.52*exp(-absf(t-.29)*48.)
    value=(.42*low+soft)*sin(u*PI)*(.31+fold)+raw*fold*.16
   "tiffin":
    # The lid catches the metal rim twice.
    for offset in [0.,.117]:
     var d=t-offset
     if d>=0.:
      value+=(.71*low+.52*sin(d*5573.)+.61*sin(d*12013.)+.48*sin(d*15986.)+.31*sin(d*21786.))*exp(-d*26.)*(1. if offset==0. else .45)
   "kick":
    value=(.8*sin(a*(122.-145.*t))+soft)*exp(-t*28.)+low*.65*exp(-t*89.)
   "bat":
    value=(.75*sin(a*306.)+.58*sin(a*723.)+.31*sin(a*1545.))*exp(-t*42.)+raw*exp(-t*98.)
   "claps":
    if t>.04 and t<.65 and r.randf()<.002:burst=r.randf_range(.32,1.)
    burst*=.996
    value=(.47*low+soft)*burst
  out[i]=value*minf(t/.002,1.)*minf((duration-t)/.038,1.)
 if key=="bell":
  # Each return of the swinging clapper is quieter. Walk backwards so
  # every strike uses the dry hit and cannot feed the earlier echoes.
  var interval=roundi(PI*RATE/15.)
  for i in range(count-1,interval,-1):
   var tail=.66*out[i-interval]
   if i>=interval*2:tail+=.31*out[i-interval*2]
   out[i]+=tail*minf(1.,(count-i)/(RATE*.05))
 var result=Source.wav(out,false,.136)
 result.mix_rate=RATE
 return result

# Short overlapping syllables without intelligible words. Shape individual
# breaths with two vowel resonances, rather than looping a pitched tone.
static func chatter():
 var r=RandomNumberGenerator.new()
 r.seed=91813
 var out=PackedFloat32Array()
 out.resize(roundi(1.38*RATE))
 for j in 8:
  var start=r.randf_range(.0,.47)
  var pitch=r.randf_range(186.,285.)
  for k in 3:
   var length=r.randf_range(.12,.25)
   var first=2.*cos(TAU*r.randf_range(460.,880.)/RATE)*.953
   var second=2.*cos(TAU*r.randf_range(1180.,2420.)/RATE)*.934
   var rise=r.randf_range(-.17,.20)
   var phase=0.
   var x=0.
   var y=0.
   var z=0.
   var w=0.
   var index=roundi(start*RATE)
   for i in roundi(length*RATE):
    var u=i/(length*RATE)
    phase+=pitch*(1.+rise*u)/RATE
    var air=r.randf_range(-.08,.08)
    if phase>=1.:
     phase-=1.
     air+=1.
    var a=air+first*x-.953*.953*y
    var b=air+second*z-.934*.934*w
    y=x
    x=a
    w=z
    z=b
    out[index+i]+=(x+.47*z)*sin(PI*u)
   start+=length+r.randf_range(.01,.065)
 var wave=Source.wav(out,false,.119)
 wave.mix_rate=RATE
 return wave

func stop():
 bell.stop()
 for p in voices:p.stop()
 model=null
 wait=0.

static func level(distance:float,radius:float)->float:
 return (1.-smoothstep(2.,radius,distance))/sqrt(1.+.023*distance*distance)

func ring(g,point:Vector3):
 var gain=.52*level(g.actor.global_position.distance_to(point),46.)
 if gain<.003:return
 bell.global_position=point
 bell.volume_db=linear_to_db(gain)
 bell.pitch_scale=rng.randf_range(.996,1.004)
 bell.play()

func _play(key,point,volume):
 if volume<.003 or not bank.has(key):return
 for p in voices:
  if p.playing:continue
  p.global_position=point
  p.stream=bank[key]
  p.volume_db=linear_to_db(volume)
  p.pitch_scale=rng.randf_range(.91,1.09)
  p.play()
  break

# Only audible actions of visible people are candidates. Cap the number of
# contacts independently of class size and scan at the pace of the sounds.
func _room(s,ear,outdoor):
 var chosen=""
 var source=Vector3.ZERO
 var best=0.
 var volume=0.
 for person in s.people.people:
  if not person.root.visible:continue
  var point=person.root.global_position
  var gain=level(point.distance_to(ear),14.)
  if gain<.025:continue
  var key=""
  match person.school_pose:
   "chalk","wipe":
    key="slate"
    gain*=.21
    point.y+=1.4
   "write","hand","roll":
    key="paper"
    gain*=.096
    point.y+=.66
   "eat":
    key="tiffin"
    gain*=.14
    point.y+=.66
   "walk","run","hop","carry":
    key="shoe"
    gain*=.16
   "cheer":
    key="chatter"
    gain*=.142
    point.y+=1.15
   "sit":
    key="wood"
    gain*=.069
   _:
    continue
  var score=rng.randf()*gain
  if score>best:
   best=score
   chosen=key
   source=point
   volume=gain
 if chosen!="":
  _play(chosen,source,volume*outdoor)
 wait=rng.randf_range(.37,1.24) if chosen=="shoe" else rng.randf_range(1.1,3.6)

# Watch actual ball contacts in both player and NPC matches, never an
# independent crowd soundtrack. The player camera follows the pitch.
func _match(s,ear,outdoor):
 var sim=s.sim
 var football=s.pitch.field=="Football"
 if sim!=model:
  model=sim
  delivery=false
  last_kick=0.
  goals=0
  runs=0
 var center=s.pitch.ground.global_position
 var point=center+sim.ball
 var impact=""
 var cheer=false
 if football:
  var kick=sim.kick[sim._last]
  if kick>last_kick and sim._flight.length_squared()>1.:impact="kick"
  last_kick=kick
  var score=sim._goals[0]+sim._goals[1]
  cheer=score>goals
  goals=score
 else:
  if delivery and sim.phase=="live":impact="bat"
  delivery=sim.phase=="delivery"
  cheer=sim.runs-runs>=4
  runs=sim.runs
 if impact!="":_play(impact,point,.36*outdoor*level(ear.distance_to(point),30.))
 if cheer:
  var crowd=center+Vector3(0.,1.,9.5)
  _play("claps",crowd,.29*outdoor*level(ear.distance_to(crowd),32.))

func tick(g,dt,outdoor):
 var s=g.school
 var ear=g.actor.global_position
 if bell.playing:
  var gain=.52*level(ear.distance_to(bell.global_position),46.)
  if gain<.003:bell.stop()
  else:bell.volume_db=linear_to_db(gain)
 if not s.nearby or not s.ready or s.stage=="Closed":
  if model or wait>0.:
   for p in voices:p.stop()
   model=null
   wait=0.
  return
 if s.playing:ear=s.pitch.ground.global_position
 if s.sim and not s.assembling:_match(s,ear,outdoor)
 else:model=null
 wait-=dt
 if wait<=0.:_room(s,ear,outdoor)
