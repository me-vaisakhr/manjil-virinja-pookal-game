extends RefCounted
# A single shared world-space batch. Wind and inertia act on airborne particles
# after they leave the vehicle. No per-wheel emitters or per-particle nodes.
const Air=preload("res://breeze.gd")
const LIMIT=192
const DROP=4
const DUST=0
const SMOKE=1
const FIRE=2
const SPARK=3
const TINT=[Color(.74,.57,.39,.32),Color(.24,.218,.197,.48),Color(2.6,.95,.19,.93),Color(3.4,1.65,.41,1.),Color(.77,.92,1.04,.88)]
var rng=RandomNumberGenerator.new()
var live=[]
var cloud=MultiMeshInstance3D.new()
var batch=MultiMesh.new()
var light=OmniLight3D.new()
var phase=0.
var burn=0.
var ash=0.
var trail=0.


func setup(g):
 var gradient=Gradient.new()
 gradient.offsets=PackedFloat32Array([0.,.24,.57,1.])
 gradient.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.8),Color(1.,1.,1.,.32),Color(1.,1.,1.,0.)])
 var tex=GradientTexture2D.new()
 tex.width=48
 tex.height=48
 tex.gradient=gradient
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(1.,.5)
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.albedo_texture=tex
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 var plane=QuadMesh.new()
 plane.material=mat
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.mesh=plane
 batch.instance_count=LIMIT
 batch.visible_instance_count=0
 cloud.multimesh=batch
 cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 cloud.name="Road spray"
 cloud.hide()
 g.add_child(cloud)
 light.light_color=Color("ff8c37")
 light.omni_range=3.4
 light.shadow_enabled=false
 light.hide()
 g.add_child(light)

func clear():
 live.clear()
 cloud.hide()
 light.hide()
 batch.visible_instance_count=0
 trail=0.
 ash=0.
 burn=0.

func spawn(kind,p:Vector3,v:Vector3,life:float,width:float):
 if live.size()>=LIMIT:
  if kind!=SPARK:return
  live.pop_front()
 live.append({"k":kind,"p":p,"v":v,"life":life,"age":0.,"width":width})

func impact(point:Vector3,direction:Vector3,severity:float):
 for i in roundi(4.+severity*13.):
  var velocity=direction*rng.randf_range(.3,2.2)+Vector3(rng.randf_range(-2.,2.),rng.randf_range(.15,2.5),rng.randf_range(-2.,2.))
  spawn(SPARK,point,velocity,rng.randf_range(.12,.35),rng.randf_range(.03,.065))

func tyre(g,xf:Transform3D,speed:float,rear:float,track:float,dt:float,slip:=0.,contact:=3):
 if absf(speed)<2.1 or g.weather_amount>.22 or contact==0:return
 var scrub=smoothstep(.18,2.6,absf(slip))
 trail+=minf(absf(speed)*1.38+scrub*4.,18.)*dt
 if trail<1.:return
 trail=fmod(trail,1.)
 for i in (1 if track==0. else 2):
  if not (contact & (1<<i)):continue
  var side=2.*i-1.
  var at=xf*Vector3(side*track*.5,0.,rear)
  if g.road_distance(at.x,at.z)<2.85:continue
  at.y=g.surface_height(at.x,at.z)+.085
  if at.y<-.06:continue
  var drift=xf.basis.x*(side*rng.randf_range(.02,.31)-slip*.32)+Vector3.UP*rng.randf_range(.24,.61)
  var width=.43+minf(.44,absf(speed)*.032)+scrub*.48
  spawn(DUST,at,drift-xf.basis.z*speed*.075,rng.randf_range(.73,1.23)+scrub*.27,width*rng.randf_range(.86,1.22))

func engine(at:Vector3,intensity:float,flame:bool,dt:float):
 if flame:
  light.global_position=at+Vector3.UP*.28
  light.light_energy=rng.randf_range(.96,1.64)
  light.show()
  burn+=dt*42.
  while burn>=1.:
   burn-=1.
   var offset=Vector3(rng.randf_range(-.18,.18),-.04,rng.randf_range(-.12,.12))
   spawn(FIRE,at+offset,Vector3.UP*rng.randf_range(1.,1.86),rng.randf_range(.17,.43),rng.randf_range(.22,.46))
 ash+=dt*(4.+intensity*9.)
 if ash>=1.:
  ash=fmod(ash,1.)
  var drift=Vector3(rng.randf_range(-.23,.23),rng.randf_range(.87,1.38),rng.randf_range(-.23,.23))
  spawn(SMOKE,at+Vector3.UP*(.19 if flame else 0.),drift,rng.randf_range(.87,1.8),rng.randf_range(.56,.95))

func tick(g,dt:float):
 if live.is_empty():return
 phase+=dt
 var wind=Air.sample(phase,live[0].p,g.weather_amount)*1.36
 var cam=g.cam.global_basis
 var n=0
 for i in range(live.size()-1,-1,-1):
  var a=live[i]
  a.age+=dt
  var f=a.age/a.life
  if f>=1.:
   live.remove_at(i)
   continue
  var col:Color=TINT[a.k]
  var size=a.width
  var stretch=1.
  var frame=cam
  if a.k==SPARK or a.k==DROP:
   a.v.y-=dt*9.8
   stretch=2.5 if a.k==SPARK else clampf(.52+a.v.length()*.59,1.,4.)
   frame=cam*Basis(Vector3.BACK,atan2(-a.v.dot(cam.x),a.v.dot(cam.y)))
  else:
   a.v+=wind*dt
   if a.k==FIRE:
    size*=1.-.85*f
    stretch=1.8
    col.g*=1.-f
   else:
    size*=.31+.98*f
    col.a*=smoothstep(0.,.15,f)
  a.p+=a.v*dt
  col.a*=1.-smoothstep(.15,1.,f)
  batch.set_instance_transform(n,Transform3D(frame*Basis.from_scale(Vector3(size,size*stretch,1.)),a.p))
  batch.set_instance_color(n,col)
  n+=1
 batch.visible_instance_count=n
 cloud.visible=n>0
