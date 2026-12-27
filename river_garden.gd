extends RefCounted
# Surveyed freshwater margins. Build compact shoals in local coordinates
# so that distant stretches of river do not keep all the leaves visible.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SEA=-.225
const GREENS=["539638","77b342","329569","b2c94e","447740","448548","277866"]
const BROAD=["499d52","488450","318567","599436","359361","95ad4a"]
const REDS=["c34d35","db783b","ad453b","e09949"]
const ROCKS=["59634e","857b65","455b53","68745c","647768"]
var rng=RandomNumberGenerator.new()
var bed:ShaderMaterial
var reeds=ShaderMaterial.new()
var lilies=ShaderMaterial.new()
var patches=[]
var lens=0.
var mist:Environment
var previous:Environment
var previous_near=.05
var underwater=false

func rr(a,b):return rng.randf_range(a,b)
func pick(colors):return Color(colors[rng.randi_range(0,colors.size()-1)])

func setup(g):
 rng.seed=7771362
 air_pockets(g)
 reeds.shader=preload("res://river_leaves.gdshader")
 reeds.set_shader_parameter("silt",g.water_mat.get_shader_parameter("currents"))
 # A continuous belt through the village, with pockets on the bends.
 for k in range(-5,7):
  for west in [true,false]:
   shelf(g,west,k*8.+3.5,19 if k in [-2,-1,0,1,2] else 9)
 for port in g.PORTS:
  if absf(port[0])>52.:shelf(g,port[1],port[0],10)
 for z in g.SPANS:
  if absf(z)>52.:
   for west in [true,false]:shelf(g,west,z+5.,11)
 # Reuse the same little groves along the distant reaches.
 var source:Mesh
 for k in range(-62,63):
  var z=k*16.
  if absf(z)<55. or absf(z-g.closest_span(z))<11.:continue
  var west=k%2==0
  var x=g.bank_at(z,west)+(5. if west else -5.)
  # One stone and reed rosette, aligned to the sampled bed.
  var root=Vector3(x,g.river_bed(x,z),z)
  if not source:
   var c=Craft.new()
   tuft(c,Vector3.ZERO,.64,0)
   stone(c,Vector3.ZERO,.235)
   source=finish(g,c,root).mesh
  else:
   var m=MeshInstance3D.new()
   m.mesh=source
   g.add_child(m)
   place(m,root)
   m.rotation.y=rr(-PI,PI)
   m.scale=Vector3.ONE*rr(.65,1.25)

# Draw a shallow cupped leaf with a slit and a cordate base. Local UVs
# carry radial veins. All pads stay in one batch, moving with the waves.
func lily(c,p,r,angle):
 var base=Color("365929").lerp(Color("688438"),.5+.48*sin(angle*23.))
 var last=Vector3.ZERO
 for i in 21:
  var a=lerpf(.11,TAU-.11,i/20.)
  var dir=Vector3(cos(a),0.,sin(a))
  var radial=dir.rotated(U,angle)*r*(1.+.13*dir.x+.04*sin(a*5.+angle))
  var rim=radial+U*r*(.071+.024*sin(a*6.)+.13*pow(maxf(dir.x,0.),8.))
  if i>0:
   c.face(p,p+rim,p+last,p,base)
   c.bend.resize(c.vertices.size())
   c.bend[-3]=Vector2(rim.x,rim.z)/r
   c.bend[-2]=Vector2(last.x,last.z)/r
  last=rim

func place(m,at):
 m.position=at
 m.name="RiverGarden"
 m.material_override=reeds
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 m.visibility_range_end=39.
 m.visibility_range_end_margin=4.
 m.extra_cull_margin=.15
 patches.append(m)

func finish(g,c,at):
 var mesh=c.flush(g)
 place(mesh,at)
 return mesh

func shelf(g,west,z0,count):
 var offset=1. if west else -1.
 var origin=Vector3(g.bank_at(z0,west)+offset*5.,0,z0)
 var c=Craft.new()
 for i in count:
  var z=z0+rr(-4.,4.)
  var inward=rr(3.25,7.9)
  var x=g.bank_at(z,west)+inward*offset
  var root=Vector3(x,g.river_bed(x,z),z)
  var family=0 if rng.randf()<.54 else (1 if rng.randf()<.69 else 2)
  var stone_size=rr(.12,.48)
  if i%2==0:stone(c,root-origin,stone_size)
  for j in rng.randi_range(3,6):
   var point=root+Vector3(rr(-.54,.54),0,rr(-.59,.59))
   point.y=g.river_bed(point.x,point.z)-.033
   var depth=SEA-point.y
   if depth<.34:continue
   if j==0 or j==1:stone(c,point-origin,rr(.052,.19))
   var h=minf(1.34,depth-.14)*rr(.57,.91)
   tuft(c,point-origin,h,family if j>0 else 0)
  if i%5==1 and root.y<-.92:stem(c,root-origin,minf(1.,SEA-root.y-.24))
 finish(g,c,origin)

func stone(c,p,r):
 var rock=pick(ROCKS)
 rock.a=0.
 # Worn river stones use the batcher's ellipsoid normals.
 var smooth=c.anatomical
 c.anatomical=true
 c.egg(p,Vector3(rr(.74,1.3),rr(.48,.81),rr(.67,1.29))*r,rock,7,4)
 c.anatomical=smooth

func tuft(c,root,h,family):
 var a=rr(0.,TAU)
 var base=pick(GREENS if family==0 else (BROAD if family==1 else REDS))
 var count=7 if family==0 else 5
 for i in count:
  a+=2.39996
  var dir=Vector3(cos(a),0,sin(a))
  var extent=h*rr(.52,1.)
  var span=rr(.029,.067) if family==0 else rr(.068,.128)
  var reach=rr(.12,.54)*(1.3 if family==1 else 1.)
  var color=base.lerp(pick(GREENS if family!=2 else REDS),rr(.0,.35))
  blade(c,root+dir*.045,dir,extent,span,reach,color,family!=0)

func blade(c,p,dir,h,width,reach,col,round_leaf):
 var across=dir.cross(U)
 var left=p-across*.005
 var right=p+across*.005
 var bend=rr(.096,.24)
 var normal=across.cross(U)
 # Join adjacent bands with continuous colour and a curved normal.
 # Alpha stores row 1..5 on the left and 6..10 on the right.
 var base=col*Color(.73,.51,.32)
 var bottom=base*.40
 for k in 4:
  var u=(k+1)*.25
  var axis=p+h*(U*(u-.19*reach*u*u)+dir*(reach*u*u)+Z*(bend*u*u+.028*sin(u*TAU)))
  var spread=width*([.21,.71,.63,.012][k] if round_leaf else [.56,.59,.38,.009][k])
  var edge=(across+dir*(.53*u)+U*.18)*spread
  var tint=base*(.40+.55*u)
  c.face(left,right,axis+edge,axis-edge,tint)
  var n=c.colors.size()-4
  c.normals[n]=normal
  c.normals[n+1]=normal
  normal=edge.cross(U*(1.-.38*reach*u)+dir*(2.*reach*u)+Z*(2.*bend*u)).normalized()
  c.normals[n+2]=normal
  c.normals[n+3]=normal
  bottom.a=(k+1)*.1
  c.colors[n]=bottom
  bottom.a=(k+6)*.1
  c.colors[n+1]=bottom
  tint.a=(k+7)*.1
  c.colors[n+2]=tint
  tint.a=(k+2)*.1
  c.colors[n+3]=tint
  bottom=tint
  left=axis-edge
  right=axis+edge

func stem(c,p,h):
 var tip=p+U*h+Z*.046
 c.rod(p,tip,.009,Color(.31,.48,.14,0.),.004,4)
 for k in 6:
  var d=X.rotated(U,k*2.4)
  var bud=p.lerp(tip,.25+k*.143)
  blade(c,bud,d,.105,.028,1.15,Color("a3b745"),true)
  if k>=3:c.egg(bud+d*.087+U*.105,Vector3(.027,.037,.035),Color(.99,.81,.38,0.),5,3)

func hull(boat:Node3D)->Vector4:
 if not boat or not boat.visible:return Vector4.ZERO
 var axis=boat.basis.z
 return Vector4(boat.position.x,boat.position.z,axis.x,axis.z)

func update(g):
 var sun=g.atmosphere.sun_axis
 var light=.167+.833*smoothstep(-.12,.33,sun.y)
 lilies.set_shader_parameter("clock_s",g.water_clock)
 air.set_shader_parameter("clock_s",g.water_clock)
 air.set_shader_parameter("light",light)
 for mat in [bed,reeds]:
  if mat:
   mat.set_shader_parameter("sun_dir",sun)
   mat.set_shader_parameter("beam",smoothstep(.008,.46,sun.y)*(1.-.92*g.weather_amount))
   mat.set_shader_parameter("clock_s",g.water_clock)
 g.water_mat.set_shader_parameter("sun_dir",sun)
 g.water_mat.set_shader_parameter("light",light)
 g.water_mat.set_shader_parameter("hull_a",hull(g.canoe))
 g.water_mat.set_shader_parameter("hull_b",hull(g.shuttle.boat))
 if not g.floodbeds.is_empty():
  var m=g.floodbeds[0].material_override
  m.set_shader_parameter("sun_dir",sun)
  m.set_shader_parameter("light",light)

func waterline(g,below):
 if below!=underwater:
  if below:
   previous=g.cam.environment
   previous_near=g.cam.near
   if mist==null:
    mist=g.env.duplicate()
    mist.fog_enabled=true
    mist.fog_light_color=Color("326d65")
    mist.fog_sky_affect=1.
    mist.fog_sun_scatter=.13
    mist.fog_density=.163
    mist.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    mist.ambient_light_color=Color("a3ccad")
   g.cam.environment=mist
   g.cam.near=.034
  else:
   g.cam.environment=previous
   g.cam.near=previous_near
  underwater=below
 if underwater:
  mist.fog_light_energy=lerpf(.18,.9,1.-g.darkening)
  mist.ambient_light_energy=g.env.ambient_light_energy*1.47

# A submerged camera, not a change to buoyancy, breath or player position.
func view(g,dt,held):
 var able=g.mode=="foot" and g.swimming.wet and g.swimming.blend>.47 and g.board.is_empty()
 lens=move_toward(lens,1. if held and able else 0.,dt*2.55) if able else 0.
 if lens>0.:
  var front=Vector3(-sin(g.yaw),0,-cos(g.yaw))
  var eye=g.actor.position+front*.49
  var depth=g.river_depth(eye.x,eye.z)
  if depth<.59:
   eye=g.actor.position
   depth=g.river_depth(eye.x,eye.z)
  eye.y=SEA-minf(depth-.34,.68)
  var forward=front*cos(g.pitch)-U*sin(g.pitch)
  var w=smoothstep(0.,1.,lens)
  g.cam.position=g.cam.position.lerp(eye,w)
  g.cam.basis=g.cam.basis.slerp(Basis.looking_at(forward),w)
 waterline(g,lens>0. and g.cam.position.y<g.wave_height(g.cam.position,g.water_clock))

# Small pockets of air rising from vegetation. The shader advances each
# bubble independently, keeping the update cost independent of frame rate.
var air=ShaderMaterial.new()
func air_pockets(g):
 air.shader=preload("res://river_bubbles.gdshader")
 var c=Craft.new()
 var origin=Vector3(27.,0.,5.)
 for i in 35:
  var z=rr(-16.,27.)
  var x=g.bank_at(z,true)+rr(4.46,7.76)
  var p=Vector3(x,g.river_bed(x,z)+.11,z)-origin
  var size=rr(.008,.023)
  for k in 5:
   var q=p+X*rr(-.072,.072)+Z*rr(-.092,.092)
   var col=Color(rng.randf(),rr(.24,.73),size*34.,0.)
   c.egg(q,Vector3.ONE*size*rr(.46,1.),col,7,4)
 var mesh=c.flush(g,origin)
 mesh.material_override=air
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mesh.extra_cull_margin=2.2
 mesh.visibility_range_end=48.
