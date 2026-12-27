extends SceneTree

# Compare the front projection of the actual animated meshes on a fixed
# head. Camera movement, a nod or glancing aside cannot win this check.
const Identity=preload("res://identity.gd")
const Nuance=preload("res://nuance.gd")
const Rig=preload("res://village_rig.gd")
const DT=1./60.
const MOODS=["love","joy","sorrow","anger","resolve","fear","disgust","wonder","peace"]
const PRESETS=[0,2,4,11,13,14]
class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.

var failures=0
var frames=0
var pairs=0
var closest=INF
var which=""
var max_step=0.
var drift=0.

func _initialize():run.call_deferred()

func check(ok,msg):
 if ok:return
 if failures<12:printerr("FAIL ",msg)
 failures+=1

# Keep the base and relative targets shared, exactly as they are for
# streamed villagers. Only the weights and transforms belong to an actor.
func buffers(m):
 var f=m.face_anim
 var data=[]
 for part in [f.mouth,f.brows,f.lids]:
  var mesh=part.mesh
  check(mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE,"relative facial targets")
  var deltas=[]
  for shape in mesh.surface_get_blend_shape_arrays(0):
   deltas.append(shape[Mesh.ARRAY_VERTEX])
  data.append([mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],deltas])
 return data

func projection(m,data,only=-1):
 var f=m.face_anim
 var out=PackedVector2Array()
 var parts=[f.mouth,f.brows,f.lids]
 for j in parts.size():
  if only>=0 and only!=j:continue
  var part=parts[j]
  var pts:PackedVector3Array=data[j][0].duplicate()
  for i in data[j][1].size():
   var w=part.get_blend_shape_value(i)
   if absf(w)<.00001:continue
   var d:PackedVector3Array=data[j][1][i]
   for k in pts.size():pts[k]+=d[k]*w
  var local=part.transform
  for v in pts:
   var pt=local*v
   out.append(Vector2(pt.x,pt.y))
 return out

func rms(a:PackedVector2Array,b:PackedVector2Array):
 var sum=0.
 for i in a.size():sum+=a[i].distance_squared_to(b[i])
 return sqrt(sum/a.size())

# Swapping cues would still produce distinct shapes. Check that the
# inner brows actually rise in sorrow and knit downwards in anger.
func brow_shape(m,data,mood):
 var inner=0.
 var outer=0.
 var skew=0.
 var n=0
 var k=0
 var pts=projection(m,data,1)
 for pt in pts:
  skew+=signf(pt.x)*pt.y
  if absf(pt.x)<.03:
   inner+=pt.y
   n+=1
  elif absf(pt.x)>.073:
   outer+=pt.y
   k+=1
 check(n>0 and k>0,"brow endpoints missing")
 var slope=inner/maxi(1,n)-outer/maxi(1,k)
 if mood=="anger":check(slope<-.006,"anger lacks converging brows")
 if mood=="sorrow":check(slope>.008,"sorrow lacks raised inner brows")
 if mood=="disgust":check(absf(skew)*2./pts.size()>.006,"disgust lacks brow asymmetry")

func tick(g,m,speaking=false,idle=false):
 g.pose(m,DT,0.)
 var feet=[m.feet[0].global_position,m.feet[1].global_position]
 var wrist=m.hands[0].global_transform
 g.small_motion(m,DT,idle or speaking,speaking,idle)
 for i in 2:drift=maxf(drift,feet[i].distance_to(m.feet[i].global_position))
 if not idle:check(m.hands[0].global_transform.is_equal_approx(wrist),"busy wrist displaced")
 frames+=1

func warm(g,m,idle=false):
 m.pedestrian=true
 tick(g,m,false,idle)
 # Disable unrelated random events for the comparison window.
 var s=m.nuance
 s.next=20.
 s.elapsed=9.
 s.blink_in=20.
 s.focus_in=20.
 s.focus=Vector2.ZERO
 s.follow=Vector2.ZERO
 s.fix_in=20.
 s.fix=Vector2.ZERO
 for n in 32:tick(g,m,false,idle)

func reactions(g,source,id):
 var data=buffers(source)
 var poses={}
 var original=projection(source,data)
 for mood in MOODS:
  var m=Rig.clone(g,source)
  var portrait=m.head.get_node("Portrait")
  var mount=portrait.transform
  warm(g,m)
  var base=projection(m,data)
  Nuance.feel(m,mood,1.05)
  var prev=base
  for n in 132:
   tick(g,m)
   var now=projection(m,data)
   max_step=maxf(max_step,rms(now,prev))
   if n==32:
    poses[mood]=now
    if mood in ["anger","sorrow","disgust"]:brow_shape(m,data,mood)
   prev=now
  check(rms(base,prev)<.001,"did not settle %s %d"%[mood,id])
  check(m.profile==source.profile and mount.is_equal_approx(portrait.transform),"identity changed")
  check(m.face_anim.mouth.mesh==source.face_anim.mouth.mesh,"replaced mouth geometry")
  m.root.free()
 check(rms(original,projection(source,data))<.000001,"another villager's face moved")
 if id==2:
  # A time-sensitive event can interrupt a longer one. Check the path
  # against the two independent end poses, including the very first frame.
  var m=Rig.clone(g,source)
  warm(g,m)
  Nuance.feel(m,"anger",3.)
  for n in 33:tick(g,m)
  var span=rms(poses.anger,poses.wonder)
  var prev=projection(m,data)
  Nuance.feel(m,"wonder",1.)
  for n in 33:
   tick(g,m)
   var now=projection(m,data)
   var step=rms(prev,now)
   check(step<span*.45,"abrupt anger to wonder transition")
   max_step=maxf(max_step,step)
   prev=now
  check(rms(prev,poses.wonder)<.001,"new cue did not replace the old one")
  m.root.free()
 for i in MOODS.size():
  for j in i:
   var dist=rms(poses[MOODS[i]],poses[MOODS[j]])
   var label="%s / %s on %d"%[MOODS[i],MOODS[j],id]
   check(is_finite(dist) and dist>.0015,"indistinct expressions "+label)
   if dist<closest:
    closest=dist
    which=label
   pairs+=1

func gaze(g,m):
 warm(g,m,true)
 var eyes=m.face_anim.pupils
 var initial=eyes[0][0].position.x
 var yaw=m.head.rotation.y
 var eye_first=-1
 var neck_first=-1
 m.gaze_target=m.head.get_node("Portrait").to_global(Vector3(.72,.15,-1.))
 m.gaze_ttl=.9
 m.gaze_weight=1.
 for n in 60:
  tick(g,m,false,true)
  if eye_first<0 and eyes[0][0].position.x>initial+.001:eye_first=n
  if neck_first<0 and m.head.rotation.y<yaw-.025:neck_first=n
 check(eye_first>=0 and neck_first>eye_first and neck_first<30,"eyes should lead neck")
 check(not m.has("gaze_target"),"stale gaze")
 var data=buffers(m)
 var open_lids=projection(m,data,2)
 m.nuance.blink_in=DT
 var shut=0
 for n in 29:
  tick(g,m,false,true)
  if not m.face_anim.shell.visible and m.face_anim.lids.get_blend_shape_value(0)>.92:
   check(rms(open_lids,projection(m,data,2))>.001,"eyelid geometry did not close")
   shut+=1
 check(shut>0 and shut<10 and m.face_anim.shell.visible,"incomplete blink")
 print("Gaze onset frames, eye ",eye_first,", neck ",neck_first,", fully closed ",shut)

func speech(g,m):
 warm(g,m)
 var data=buffers(m)
 var lips=m.face_anim.mouth
 var o=lips.find_blend_shape_by_name("Round")
 var e=lips.find_blend_shape_by_name("Spread")
 check(o>=0 and e>=0,"missing vowel shapes")
 if o<0 or e<0:return
 var wide=0.
 var round0=0.
 var widest=0.
 var narrowest=INF
 var beats=0
 var opened=false
 for n in 360:
  tick(g,m,true)
  var jaw=lips.get_blend_shape_value(1)
  var contrast=lips.get_blend_shape_value(o)-lips.get_blend_shape_value(e)
  if absf(contrast)>.1:
   var pts=projection(m,data,0)
   var box=Rect2(pts[0],Vector2.ZERO)
   for pt in pts:box=box.expand(pt)
   if contrast>0.:narrowest=minf(narrowest,box.size.x)
   else:widest=maxf(widest,box.size.x)
  round0=maxf(round0,contrast)
  wide=maxf(wide,-contrast)
  if jaw>.24 and not opened:
   beats+=1
   opened=true
  if jaw<.13:opened=false
 check(beats>=6 and wide>.1 and round0>.1,"speech lacks separate beats and vowel shapes")
 check(widest-narrowest>.004,"spread and rounded vowels have the same lip width")
 for n in 40:tick(g,m)
 for k in [1,o,e]:check(lips.get_blend_shape_value(k)<.02,"mouth still speaking")
 print("Speech pulses ",beats,", rounded ",round0,", spread ",wide)

func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 for id in PRESETS:
  var p=Identity.preset(id)
  var m=g.person(Vector3(.7,0.,-.85),p.shirt,p.cloth,p.hair,p.female,.23,p)
  var seed0=g.rng.state
  reactions(g,m,id)
  if id==0:gaze(g,m)
  if id==2:speech(g,m)
  check(g.rng.state==seed0,"reaction consumed world random stream")
  m.root.free()
 check(max_step<.004,"one-frame jump in facial geometry")
 check(drift<.0001,"face action moved a foot")
 print("Closest pair ",which,", RMS ",closest*1000.," mm in portrait space. Peak step ",max_step*1000.," mm. Foot drift ",drift)
 print("H7 faces ",PRESETS.size()," profiles, ",pairs," expression pairs, ",frames," frames, ",failures," failures")
 g.free()
 quit(int(failures>0))
