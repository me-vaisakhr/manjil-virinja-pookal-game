extends RefCounted

# Smile, brow height, resting jaw aperture. The remaining expression
# (including the difference between a grimace and a scowl) is sculpted
# in the lids, brows and lips. All state lives on the individual rig.
const TONE={
 "love":Vector3(.88,.33,.0),
 "joy":Vector3(1.,.59,.36),
 "sorrow":Vector3(0.,.76,.085),
 "anger":Vector3(.0,-.93,.23),
 "resolve":Vector3(.0,-.76,.0),
 "fear":Vector3(.0,.96,.52),
 "disgust":Vector3(.0,-.23,.17),
 "wonder":Vector3(.06,.92,.84),
 "peace":Vector3(.21,.02,.0)
}
const FAMILY={
 "neutral":"love","warm":"love","grateful":"love","happy":"joy",
 "thoughtful":"resolve","worried":"sorrow","wary":"resolve"
}

# Interpolate the whole set with one factor so that an interrupted
# reaction cannot add two full shapes together. Keep the idle path small.
static func _blend(weights,mood,strength,dt):
 if mood=="" and weights.is_empty():return
 var speed=7.6 if mood=="" else (16. if mood in ["fear","wonder","anger"] else 10.)
 var blend=1.-exp(-dt*speed)
 for key in TONE:
  if key!=mood and not weights.has(key):continue
  var w=lerpf(weights.get(key,0.),strength if key==mood else 0.,blend)
  if w<.0008:weights.erase(key)
  else:weights[key]=w

# Articulate syllables in groups. A rounded vowel and a spread vowel
# use different lips even when they have the same jaw aperture. Keep a
# separate stream so a long line cannot alter the next blink or gesture.
static func speech(s,dt:float,speaking:bool,rate:float):
 var opening=0.
 var rounded=0.
 var spread=0.
 if not speaking and not s.speaking and s.mouth<.001 and not s.expression.has("round") and not s.expression.has("spread"):
  s.mouth=0.
  return
 if speaking:
  if not s.has("voice"):
   s.voice=RandomNumberGenerator.new()
   s.voice.seed=hash("Kadavu/voice/"+str(s.seed))
  if not s.speaking:
   s.beat=0.
   s.words=0
   s.vowel=0
  s.beat-=dt
  if s.beat<=0.:
   var voice:RandomNumberGenerator=s.voice
   s.words+=1
   var breath=s.words>=4 and (s.words>=8 or voice.randf()<.27)
   s.syllable=voice.randf_range(.16,.29)/rate
   s.volume=voice.randf_range(.57,.99)
   s.vowel=(s.vowel+voice.randi_range(1,3))%4
   if breath:
    s.syllable*=1.21
    s.words=0
    s.volume=0.
    # Shift an imminent blink into a phrase break. Do not synchronise
    # people on every pause or cut a blink short.
    if s.blink_age>1.2 and s.blink_in<1.35:s.blink_in=minf(s.blink_in,.037)
   elif s.words==1:
    s.volume=.97
    s.syllable*=1.14
   s.beat+=s.syllable
  var t=clampf(1.-s.beat/s.syllable,0.,1.)
  var envelope=smoothstep(.02,.34,t)-smoothstep(.53,.96,t)
  var vowel=smoothstep(0.,.24,t)-smoothstep(.61,1.,t)
  opening=s.volume*envelope
  if s.vowel==1:
   rounded=s.volume*vowel
   opening*=.81
  elif s.vowel==2:
   spread=s.volume*vowel
   opening*=.56
  elif s.vowel==3:
   opening*=smoothstep(.19,.47,t)
 s.speaking=speaking
 var ease=1.-exp(-36.*dt)
 s.mouth=lerpf(s.mouth,opening,ease)
 var weights=s.expression
 for key in ["round","spread"]:
  var target=rounded if key=="round" else spread
  if target==0. and not weights.has(key):continue
  var v=lerpf(weights.get(key,0.),target,ease)
  if v<.001:weights.erase(key)
  else:weights[key]=v

static func tone(m,s,base,dt,family):
 var mood=""
 var amount=0.
 if m.has("face_cue"):
  var cue=m.face_cue
  mood=cue.mood
  amount=cue.strength
  cue.left-=dt
  if cue.left<=0.:m.erase("face_cue")
 elif family:
  mood=FAMILY.get(family.mood,family.mood)
  if not TONE.has(mood):mood=""
  amount=family.strength
  base=base.lerp(Vector3(.24,.03,.0),family.focus)
 elif s.affect>.01:
  # A listener acknowledges a speaker, without a permanent grin.
  mood="love"
  amount=s.affect*[.38,.61,.23,.11][m.profile.expression]
 _blend(s.expression,mood,amount,dt)
 var result=base
 for key in s.expression:
  if not TONE.has(key):continue
  var weight=s.expression[key]
  result+=(TONE[key]-base)*weight
 # Keep emotion through a phrase while allowing the lips to meet.
 result.z=s.mouth if s.speaking else maxf(result.z,s.mouth)
 if not s.speaking and s.expression.has("joy"):
  result.z+=s.expression.joy*.42*pow(maxf(0.,sin(s.time*13.)),2.)
 if family:
  result.z*=1.-family.bite
  if family.silent:result.z=0.
 return result
