extends RefCounted

# Original KV vertex spans [start,end) for the baked rods and rubber.
# Preserve the index stream used by service panels, paint and instruments.
const BAKED={
 "jeep":{"alloy":[26242,18570,18612,18804,18846],"matte":[21030,14542,14622]},
 "taxi":{"alloy":[48096,12344,12384,12840,12880],"matte":[26493,6040,6712]},
 "saloon":{"alloy":[49142,11420,11460,11916,11956],"matte":[18448,6040,6712]},
 "auto":{"alloy":[10782,8030,8072],"matte":[8892,7322,7952]},
 "pinkauto":{"alloy":[10771,7600,7642],"matte":[13282,10728,11358]},
 "lorry":{"alloy":[38134,28800,28884],"matte":[14184,5744,5786]},
 "goods":{"alloy":[33226,28538,28622],"matte":[13192,5296,5338]},
 "classic":{"alloy":[31775,21686,21726,24241,24281],"matte":[18490,4820,4860,5688,5728]},
 "matador":{"paint":[67850,28844,29054,29374,29584],"matte":[30362,19952,20036,21616,21700]},
 "bus":{"alloy":[29518,12716,12756],"matte":[84650,64792,64956]},
 "privatebus":{"alloy":[68796,51311,51351,52604,52644],"matte":[87160,68782,68822,74066,74106]}}
# Least-squares fit to each windscreen in vehicle art coordinates.
# z = c0 + c1*h + c2*x*x + c3*h*h, h measured above its base.
const SHAPE={
 "jeep":Vector4(.568,-.18,0.,0.),
 "taxi":Vector4(.960,-.517,-.30,-.364),"saloon":Vector4(.934,-.456,-.342,-.426),
 "auto":Vector4(1.049,-.278,-.909,.023),"pinkauto":Vector4(1.061,-.172,-.761,.025),
 "matador":Vector4(2.173,-.249,-.085,.043),"lorry":Vector4(2.317,-.185,-.045,.001),
 "goods":Vector4(2.313,-.185,-.045,.001),"classic":Vector4(2.325,-.175,-.039,0.),
 "bus":Vector4(3.432,-.178,-.033,0.),"privatebus":Vector4(3.436,-.079,-.032,-.007)}
const SCREENS={
 "jeep":Vector4(.61,.705,1.149,.46),
 "taxi":Vector4(.618,.620,1.04,.60),
 "saloon":Vector4(.548,.602,1.013,.58),
 "auto":Vector4(.461,.553,1.072,.74),
 "pinkauto":Vector4(.433,.604,1.062,.84),
 "matador":Vector4(.764,.855,1.438,1.99),
 "lorry":Vector4(.887,1.264,1.784,2.18),
 "classic":Vector4(.892,1.211,1.873,2.17),
 "goods":Vector4(.885,1.288,1.759,2.18),
 "bus":Vector4(1.070,1.558,2.425,3.23),
 "privatebus":Vector4(1.094,1.46,2.351,3.26)}
const BLADE="""shader_type spatial;
render_mode cull_disabled;
uniform vec4 curve;
uniform vec4 mount;
uniform float bottom;
uniform float angle=-1.415;
void vertex(){
 float mid=sign(VERTEX.x)*mount.x;
 float cross_dist=VERTEX.x-mid;
 vec2 dir=vec2(sin(angle),cos(angle));
 vec2 pt=vec2(mid,mount.y)+(dir*VERTEX.y+vec2(dir.y,-dir.x)*cross_dist)*vec2(1.,mount.w);
 float y=pt.y-bottom;
 float z=curve.x+curve.y*y+curve.z*pt.x*pt.x+curve.w*y*y;
 VERTEX=vec3(pt,z+VERTEX.z);
 vec2 n=(dir*NORMAL.y+vec2(dir.y,-dir.x)*NORMAL.x)*vec2(1.,mount.w);
 NORMAL=normalize(vec3(n-vec2(2.*curve.z*pt.x,curve.y+2.*curve.w*y)*NORMAL.z,NORMAL.z));
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.52;
 METALLIC=.28;
}
"""
static var mesh_cache={}
static var shader:Shader
static var last_angle=-1.415
static func hide_baked(model,label,kind,points):
 if label!="Body" or not BAKED.has(model) or not BAKED[model].has(kind):return
 var spec=BAKED[model][kind]
 if points.size()!=spec[0]:
  push_error("Wiper face data needs a refresh for "+model)
  return
 for k in range(1,spec.size(),2):
  var v=points[spec[k]]
  for i in range(spec[k],spec[k+1]):points[i]=v

static func pivot(key):
 var a=SCREENS[key]
 var single=key in ["auto","pinkauto"]
 var top=key in ["jeep","auto","pinkauto","lorry","goods","bus"]
 return Vector4(0. if single else a.x*.5,a.z+.009 if top else a.y-.009,minf((a.z-a.y)*.955,a.x*(.86 if single else .45)),-1. if top else 1.)

static func install(art,key):
 if not SCREENS.has(key):return
 var w
 var p=pivot(key)
 if not mesh_cache.has(key):
  if not shader:
   shader=Shader.new()
   shader.code=BLADE
  var mat=ShaderMaterial.new()
  mat.shader=shader
  mat.set_shader_parameter("curve",SHAPE[key])
  mat.set_shader_parameter("mount",p)
  mat.set_shader_parameter("bottom",SCREENS[key].y)
  mat.set_shader_parameter("angle",last_angle)
  var c=preload("res://craft.gd").new()
  for hand in ([0.] if p.x==0. else [-p.x,p.x]):
   var hinge=Vector3(hand,0.,.015)
   var steel=Color("555d60")
   var black=Color("14191a")
   c.rod(hinge-Vector3.BACK*.024,hinge+Vector3.BACK*.022,.015,steel,.012,10)
   c.rod(hinge+Vector3.BACK*.014,hinge+Vector3(0.,p.z*.57,.016),.008,black,.005,7)
   c.box(hinge+Vector3(0.,p.z*.57,.009),Vector3(.022,.035,.014),steel)
   for i in 10:
    var t=(i+.5)/10.
    var at=Vector3(hand,p.z*(.15+.85*t),.014)
    c.box(at,Vector3(.014,p.z*.086,.012),black)
    c.box(at+Vector3.BACK*(.007+.003*sin(PI*t)),Vector3(.008,p.z*.086,.005),steel)
  w=c.flush(art)
  w.mesh.surface_set_material(0,mat)
  mesh_cache[key]=w.mesh
 else:
  w=MeshInstance3D.new()
  w.mesh=mesh_cache[key]
  art.add_child(w)
 w.name="Wipers"
 var a=SCREENS[key]
 w.custom_aabb=AABB(Vector3(-a.x,a.y-.065,a.w-.07),Vector3(a.x*2.,a.z-a.y+.13,.58))
 w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 w.visibility_range_end=38.

static func drive(phase):
 var angle=-.075-1.34*cos(TAU*minf(1.,phase/.85))
 if is_equal_approx(angle,last_angle):return
 last_angle=angle
 for mesh in mesh_cache.values():mesh.surface_get_material(0).set_shader_parameter("angle",angle)
