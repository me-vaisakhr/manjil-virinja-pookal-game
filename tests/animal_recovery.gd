extends SceneTree
# Exercise the support phase on a slope and a full field-to-field flight.
class Bank extends "res://living.gd":
 var day=1
 var mins=680.
 func surface_height(x,z):return x*.04-z*.12

var failed=0
var passed=0
func check(ok,label):
 if ok:passed+=1
 else:
  failed+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func run():
 var g=Bank.new()
 root.add_child(g)
 var herd=preload("res://fauna.gd").new()
 herd.setup(g)
 for r in herd.herd:
  r.walk=1.
  var worst=0.
  var planted=0
  var floor_error=0.
  for i in 180:
   r.root.rotation.y+=.004
   r.root.position-=r.root.basis.z*r.height*(1.62 if r.squirrel else .86)/60.
   var at=r.root.position
   r.root.position.y=g.surface_height(at.x,at.z)
   r.clock+=1./60.
   r.stride=fposmod(r.stride+1./60.,1.)
   herd.pose(g,r,1./60.)
   for leg in r.legs:
    if not leg.has("plant") or leg.contact_phase>(.31 if r.squirrel else .46):continue
    var point=leg.foot.global_position
    planted+=1
    worst=maxf(worst,Vector2(point.x-leg.plant.x,point.z-leg.plant.z).length())
    floor_error=maxf(floor_error,absf(point.y-.1*r.height-g.surface_height(point.x,point.z)))
  check(planted>150 and worst<.0001,r.title+" planted paw drift")
  check(floor_error<.004,r.title+" sloping ground")
 var birds=preload("res://wildlife.gd").new()
 birds.midday=true
 birds._pond(g,Vector3.ZERO,0.,0)
 var bird=g.egret_flock[0]
 birds.pond.pose(bird,1.,0.,0.)
 var tip=bird.head.to_global(Vector3(0,-.018,-.155))
 check(absf(tip.y)<.012,"bill touches the water on a strike")
 birds._flush(bird,g,Vector3.ZERO)
 var extended=false
 var flexed=false
 var glide=false
 for i in 650:
  birds._bird(bird,g,1./60.,Vector3.ZERO,i/60.)
  var wrist=bird.wings[0].get_blend_shape_value(0)
  if bird.flight>.09 and bird.flight<.22:
   extended=extended or wrist<.1
   flexed=flexed or wrist>.9
  if bird.flight>.44 and bird.flight<.61:glide=glide or (wrist<.01 and bird.legs.rotation.x< -1.4)
  if bird.flight<=0.:break
 check(extended and flexed,"wrist folds and extends on successive strokes")
 check(glide,"glide with straight primaries and trailing legs")
 check(birds.landings==1 and bird.body.position==bird.target and not bird.wings[0].visible,"heron settles at new nest")
 check(bird.legs.rotation.is_zero_approx() and bird.neck.get_blend_shape_value(1)==0.,"wading posture restored")
 print("Recovery ",passed," passed, ",failed," failed")
 quit(int(failed>0))
