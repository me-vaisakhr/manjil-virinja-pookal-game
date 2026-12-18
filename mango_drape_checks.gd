extends SceneTree

# Exercise the same sequence as game.gd. Stale uniforms used to rotate
# an upright wrap with the torso and project its hem behind the player.
const Drape=preload("res://mango_drape.gd")
const Throw=preload("res://throw_motion.gd")
const Looks=preload("res://identity.gd")
class Host extends "res://cast.gd":
 var mode="foot"
 var board={}
 var mins=780.
 var slope=0.
 func surface_height(_x,z):return slope*z

func _initialize():call_deferred("run")

func run():
 var g=Host.new()
 root.add_child(g)
 var slip=0.
 var grip=0.
 var error=0.
 var reset_ok=true
 var count=0
 for index in [0,1,2,6,7,11,13,14]:
  var p=Looks.preset(index)
  for height in [108.,178.,190.]:
   p.height=height
   var m=g.person(Vector3.ZERO,p.shirt,p.cloth,0,false,0.,p)
   m.avatar=true
   var mat=m.wrap.mesh.surface_get_material(0)
   for incline in [-.13,0.,.13]:
    g.slope=incline
    var at=m.root.to_global(Vector3(.32,0.,-.53))
    at.y=g.surface_height(at.x,at.z)+.035
    for frame in 25:
     g.pose(m,1./60.,0.)
     g.finish_clothes(m)
     var t=frame/24.
     var a=smoothstep(0.,.49,t)*(1.-smoothstep(.54,1.,t))
     Drape.bend(g,m,a,at)
     var target=m.root.to_global(Throw.READY).lerp(at,a)
     Throw.reach(g,m,target,Vector3(1.,-.64,.75))
     if frame==12:
      grip=maxf(grip,m.fore[1].to_global(Throw.PEBBLE).distance_to(at))
      if m.has_wrap and mat.get_shader_parameter(&"squat")!=1.:reset_ok=false
     for j in 2:
      var q=m.root.to_local(m.feet[j].global_position)
      slip=maxf(slip,Vector2(q.x-(j*2.-1.)*.112,q.z).length())
      if not m.has_wrap:continue
      var knee=mat.get_shader_parameter(&"kl" if j==0 else &"kr")
      var foot=mat.get_shader_parameter(&"al" if j==0 else &"ar")
      error=maxf(error,knee.distance_to(m.hips.to_local(m.knees[j].global_position)))
      error=maxf(error,foot.distance_to(m.hips.to_local(m.feet[j].global_position)))
    # Cancelling the game in a deep bend must release the cloth.
    Drape.bend(g,m,1.,at)
    g.pose(m,1./60.,0.)
    g.finish_clothes(m)
    if m.has_wrap and mat.get_shader_parameter(&"squat")!=0.:reset_ok=false
    count+=1
   g.cast.pop_back()
   m.root.free()
 g.free()
 var ok=error<.0001 and grip<.001 and slip<.001 and reset_ok
 print("PASS " if ok else "FAIL ",count," pickups. Joint error ",error," m, hand error ",grip," m, foot drift ",slip," m, resets ",reset_ok)
 quit(0 if ok else 1)
