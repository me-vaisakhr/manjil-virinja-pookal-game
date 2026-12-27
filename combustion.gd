extends RefCounted
# Period fleet outlet positions. The two-wheelers use their authored
# silencer endpoints; the four-wheelers receive a small visible pipe.
const OUTLET={
 "bullet":Vector3(-.166,.216,-.998),"scooter":Vector3(.089,.134,-.755),
 "taxi":Vector3(-.60,-.14,-2.17),"saloon":Vector3(-.55,-.13,-1.99),
 "jeep":Vector3(-.53,-.10,-1.85),"matador":Vector3(-.69,-.18,-2.29),
 "auto":Vector3(.37,-.04,-1.30),"pinkauto":Vector3(.35,-.04,-1.33),
 "lorry":Vector3(-.70,-.17,-2.68),"goods":Vector3(-.70,-.17,-2.68),
 "classic":Vector3(-.70,-.17,-2.68),"bus":Vector3(-.81,.12,-5.19),"privatebus":Vector3(-.81,.12,-5.19)
}
const DIESEL=["lorry","goods","classic","bus","privatebus","matador"]
const TWO_STROKE=["scooter","auto","pinkauto"]
const INTERVAL=.085
const MAX_SOURCES=4
const MAX_EXHAUST=56
var carry={}
var timer=0.
var heat:MeshInstance3D
var heat_mat:ShaderMaterial
var pipe_mesh:CylinderMesh
var lip_mesh:CylinderMesh
var current=[]
var emitted=0
var full=true

static func rate(key:String,load:float,rain:float)->float:
 var pull=clampf(load,0.,1.)
 var wet=clampf(rain,0.,1.)
 if key in TWO_STROKE:return (4.+8.*pull)*(1.-.24*wet)
 if key in DIESEL:return (2.2+9.*pull*pull)*(1.-.31*wet)
 return (1.2+3.3*pull*pull)*(1.-.3*wet)

static func tint(key:String,load:float)->Color:
 var pull=clampf(load,0.,1.)
 if key in TWO_STROKE:return Color(.64,.71,.76,.36+.19*pull)
 if key in DIESEL:return Color(.44,.43,.415,.32+.25*pull).lerp(Color(.22,.205,.19,.67),pull*pull)
 return Color(.75,.76,.74,.18+.15*pull)

func setup(g):
 heat_mat=ShaderMaterial.new()
 heat_mat.shader=preload("res://heat_shimmer.gdshader")
 heat_mat.render_priority=-4
 heat=MeshInstance3D.new()
 var mesh=QuadMesh.new()
 mesh.size=Vector2(1.,1.)
 heat.mesh=mesh
 heat.material_override=heat_mat
 heat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 heat.name="Local hot air refraction"
 heat.layers=1<<17
 heat.hide()
 g.add_child(heat)
 var metal=StandardMaterial3D.new()
 metal.albedo_color=Color("494a46")
 metal.metallic=.68
 metal.roughness=.68
 pipe_mesh=CylinderMesh.new()
 pipe_mesh.top_radius=.034
 pipe_mesh.bottom_radius=.033
 pipe_mesh.height=.18
 pipe_mesh.radial_segments=12
 pipe_mesh.material=metal
 var dark=StandardMaterial3D.new()
 dark.albedo_color=Color("1b1a18")
 dark.roughness=.98
 lip_mesh=CylinderMesh.new()
 lip_mesh.top_radius=.026
 lip_mesh.bottom_radius=.026
 lip_mesh.height=.003
 lip_mesh.radial_segments=12
 lip_mesh.material=dark

func ensure_pipe(art,key):
 if key in ["bullet","scooter"] or art.has_node("ExhaustOutlet"):return
 var at:Vector3=OUTLET[key]
 var pivot=Node3D.new()
 pivot.name="ExhaustOutlet"
 art.add_child(pivot)
 pivot.position=at
 var tube=MeshInstance3D.new()
 tube.mesh=pipe_mesh
 pivot.add_child(tube)
 tube.rotation.x=PI*.5
 tube.position.z=.087
 tube.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var opening=MeshInstance3D.new()
 opening.mesh=lip_mesh
 pivot.add_child(opening)
 opening.rotation.x=PI*.5
 opening.position.z=-.004
 opening.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _candidate(art,key,running,speed,load,eye,radius):
 if not running or not is_instance_valid(art) or not art.is_visible_in_tree() or not OUTLET.has(key):return
 var distance=art.global_position.distance_squared_to(eye)
 if distance>radius*radius:return
 current.append({"art":art,"key":key,"speed":speed,"load":clampf(load,0.,1.),"d2":distance})

func tick(g,dt:float):
 timer+=dt
 if timer<INTERVAL:return
 var step=minf(timer,.20)
 timer=0.
 full=not g.atmosphere.compact
 var eye=g.cam.global_position
 var radius=24. if full else 14.
 current.clear()
 _candidate(g.jeep_art,"jeep",g.motor.running,g.car_velocity,g.motor.throttle,eye,radius)
 if g.loan.active and g.loan.art:
  _candidate(g.loan.art,g.loan.key,g.loan.dyn.running,g.loan.dyn.speed,g.loan.dyn.throttle,eye,radius)
 for m in g.riding.machines:
  _candidate(m.art,m.kind,m.running,m.speed,m.throttle,eye,radius)
 for c in g.traffic:
  if c.get("borrowed",false) or c.get("resting",false) or absf(c.vel)<.25:continue
  _candidate(c.art,c.model,true,c.vel,clampf(absf(c.vel)/8.5,.12,.78),eye,radius)
 _candidate(g.bus_art,"bus",g.bus_speed>.25,g.bus_speed,clampf(g.bus_speed/11.,.14,.83),eye,radius)
 current.sort_custom(func(a,b):return a.d2<b.d2)
 if current.size()>(MAX_SOURCES if full else 2):current.resize(MAX_SOURCES if full else 2)
 var fx=g.damage.effects
 var count=0
 for a in fx.live:
  if a.k==fx.EXHAUST:count+=1
 var next={}
 for c in current:
  var id=c.art.get_instance_id()
  var acc=carry.get(id,0.)+rate(c.key,c.load,g.weather_amount)*step*(1. if full else .62)
  ensure_pipe(c.art,c.key)
  while acc>=1.:
   acc-=1.
   if count>=(MAX_EXHAUST if full else 24) or fx.live.size()>=fx.LIMIT:break
   var at=c.art.to_global(OUTLET[c.key]+Vector3(0,0,-.025))
   var v=c.art.global_basis.z*(c.speed*.35-1.1-1.6*c.load)+Vector3.UP*(.12+.22*c.load)
   v+=c.art.global_basis.x*fx.rng.randf_range(-.13,.13)
   var width=(.25 if c.key in TWO_STROKE else .27 if c.key in DIESEL else .18)*fx.rng.randf_range(.86,1.17)
   fx.spawn(fx.EXHAUST,at,v,fx.rng.randf_range(.88,1.58)*(1.-.25*g.weather_amount),width,tint(c.key,c.load))
   count+=1
   emitted+=1
  next[id]=minf(acc,.99)
 carry=next

func present(g):
 if not heat:return
 heat.hide()
 if g.atmosphere.compact or (g.cam.environment!=null and g.cam.environment!=g.env) or not g.cam.current:return
 var eye=g.cam.global_position
 var best=3.4*3.4
 var source=Vector3.ZERO
 var extent=Vector2(.38,.58)
 var power=.0024
 if g.stove_flame.visible:
  var p=g.stove_flame.global_position+Vector3.UP*.19
  var d=eye.distance_squared_to(p)
  if d<best:
   best=d
   source=p
 if g.waiter.kitchen.parts.has("fire") and g.waiter.kitchen.parts.fire.visible:
  var k=g.waiter.kitchen
  var p=k.shell.to_global(preload("res://kitchen_art.gd").PAN+Vector3.UP*.16)
  var d=eye.distance_squared_to(p)
  if d<best:
   best=d
   source=p
   extent=Vector2(.44,.52)
 for c in current:
  if not is_instance_valid(c.art):continue
  var p=c.art.to_global(OUTLET[c.key])+Vector3.UP*.29
  var d=eye.distance_squared_to(p)
  if d<best and c.load>.38:
   best=d
   source=p
   extent=Vector2(.36,.44)
   power=.0016+.0012*c.load
 if source==Vector3.ZERO:return
 heat.global_transform=Transform3D(g.cam.global_basis.orthonormalized().scaled(Vector3(extent.x,extent.y,1.)),source)
 heat_mat.set_shader_parameter("strength",power)
 heat.show()
