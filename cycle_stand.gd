extends Node3D
# Twin legs swing back beside the rear mudguard. The upper eyes stay
# fixed on the axle as the feet follow the camber of the parking spot.
const Craft=preload("res://craft.gd")
const AXLE=Vector3(0,.357,.565)
const LENGTH=.364
var down=1.
var last_pose=Transform3D.IDENTITY
var ground=[LENGTH,LENGTH]
var legs=[]

static func install(art):
 var stand=new()
 stand.name="CentreStand"
 art.add_child(stand)
 stand.position=AXLE
 stand.build()
 return stand

func build():
 var steel=Color("393c3d")
 var bright=Color("a39b7f")
 for side in [-1.,1.]:
  var b=Craft.new()
  var hinge=Vector3(.107*side,0.,0.)
  var knee=Vector3(.124*side,-.133,.023)
  var foot=Vector3(.202*side,-LENGTH+.011,-.062)
  b.rod(hinge-Vector3.RIGHT*.025,hinge+Vector3.RIGHT*.025,.027,bright)
  b.rod(hinge,knee,.016,steel)
  b.rod(knee,foot,.014,steel)
  b.rod(knee,knee.lerp(foot,.27),.016,bright)
  b.box(foot,Vector3(.048,.022,.078),steel)
  if side>0:
   b.rod(foot+Vector3.UP*.042,foot+Vector3(.071,.048,.008),.012,bright)
   b.rod(foot+Vector3(.055,.048,.008),foot+Vector3(.092,.048,.008),.016,Color("181b19"))
  legs.append(b.flush(self))

func update(g,dt):
 var parked=g.mode!="bike" and not g.oars_and_pedals.pushing and not g.bicycle.has_meta("clearing")
 if parked and last_pose!=g.bicycle.global_transform:
  last_pose=g.bicycle.global_transform
  for i in 2:
   var foot=g.bicycle.to_global(AXLE+Vector3((i*2.-1.)*.202,-LENGTH,-.062))
   foot.y=g.surface_height(foot.x,foot.z)
   ground[i]=clampf(AXLE.y-g.bicycle.to_local(foot).y,.26,.52)
 elif down==(1. if parked else 0.):return
 down=move_toward(down,1. if parked else 0.,dt*(3.4 if parked else 5.5))
 var t=smoothstep(0.,1.,down)
 rotation.x=lerpf(-1.61,0.,t)
 for i in 2:legs[i].scale.y=lerpf(1.,ground[i]/LENGTH,t)
