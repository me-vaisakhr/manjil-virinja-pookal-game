extends RefCounted

# A continuous sheet pays out from the eaves. Only the free lower edge
# travels. The window, stitching and studs must never stretch with it.
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const CLOTH="""shader_type spatial;
render_mode cull_disabled;
uniform float drop = 0.;
varying float distance_down;
void vertex() {
 distance_down = -VERTEX.y;
}
void fragment() {
 if (distance_down > drop) discard;
 ALBEDO = COLOR.rgb;
 ROUGHNESS = .87;
 if (!FRONT_FACING) NORMAL = -NORMAL;
}
"""
const FIT={
 # x, eave, foot, rear, leading edge, cloth, binding
 "jeep":[.751,1.205,.336,-.347,.481,Color("948263"),Color("594934")],
 "auto":[.677,1.143,-.115,-.712,.659,Color("c79462"),Color("875132")],
 "pinkauto":[.683,1.162,-.115,-.746,.664,Color("d1b196"),Color("774851")]}
var root
var side
var height
var roll
var sheet
var glazing
var down=false
var amount=0.
var model
var span_z
var fit
var dye
var seam
var outer_r
static var shaders={}

func point(u,v):
 var x=side*(.008*sin(22.*u+v*1.9)+.004*sin(43.*u-v*4.))
 x+=side*(.009 if model=="jeep" else -.041)*v
 var z=span_z*u
 if model=="jeep":z+=u*.089*minf(v*1.32,1.)
 return Vector3(x,-height*v,z)

func edge(b,a,c,r,col):
 var prev=point(a.x,a.y)
 for j in range(1,15):
  var f=a.lerp(c,float(j)/14.)
  var next=point(f.x,f.y)
  b.rod(prev,next,r,col,-1.,5)
  prev=next

func material(clear):
 var mat=ShaderMaterial.new()
 if shaders.has(clear):
  mat.shader=shaders[clear]
  return mat
 var shader=Shader.new()
 var code=CLOTH
 if clear:code=code.replace("ROUGHNESS = .87;","ROUGHNESS = .21; ALPHA = .22;")
 shader.code=code
 shaders[clear]=shader
 mat.shader=shader
 return mat

func attach(art,key,direction):
 side=direction
 model=key
 fit=FIT[key]
 dye=fit[5]
 seam=fit[6]
 height=fit[1]-fit[2]
 span_z=fit[4]-fit[3]
 root=Node3D.new()
 art.add_child(root)
 root.name="PaduthaLeft" if side>0 else "PaduthaRight"
 root.position=Vector3(side*fit[0],fit[1],fit[3])
 outer_r=.046 if model!="pinkauto" else .033
 var b=Craft.new()
 var pvc=Craft.new()
 # The autos have a second, narrow pane by the driver.
 var panes=[[2,22]] if model=="jeep" else [[2,11],[13,22]]
 for j in 24:
  for k in 20:
   var u=j/24.
   var v=k/20.
   var glass=false
   for p in panes:
    if j>=p[0] and j<p[1] and k>=3 and k<12:glass=true
   var builder=pvc if glass else b
   var shade=.041*(.5+.5*sin(j*1.81))
   var col=Color("b9d7d8") if glass else dye.darkened(shade)
   builder.face(point(u,v),point(u,v+.05),point(u+1./24.,v+.05),point(u+1./24.,v),col)
 for p in panes:
  var x0=p[0]/24.
  var x1=p[1]/24.
  for u in [x0,x1]:edge(b,Vector2(u,.15),Vector2(u,.6),.009,seam)
  for v in [.15,.6]:edge(b,Vector2(x0,v),Vector2(x1,v),.009,seam)
 for u in [.008,.992]:
  edge(b,Vector2(u,0.),Vector2(u,1.),.01,seam)
  for j in 5:
   var p=point(u,.086+j*.192)
   b.rod(p-X*.011,p+X*.011,.014,seam)
   b.rod(p-X*.013,p+X*.013,.009,Color("b8a47d"))
 edge(b,Vector2(.008,.952),Vector2(.992,.952),.006,seam)
 sheet=b.flush(root)
 sheet.material_override=material(false)
 glazing=pvc.flush(root)
 glazing.material_override=material(true)
 glazing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # The submitted pink auto already has a fabric valance and leather straps.
 # Its moving inner roller seats inside the existing outer cover.
 if model!="pinkauto":
  for f in [.124,.857]:
   var from=Vector3(-side*.045,.042,span_z*f)
   b.rod(from,from+X*side*.065,.016,seam)
   b.rod(from+X*side*.065,from+X*side*.065-Y*.058,.012,seam)
   b.egg(from+X*side*.066-Y*.055,Vector3.ONE*.011,Color("e7ca94"))
  b.flush(root)
 b.rod(Vector3.ZERO,Z*span_z,outer_r,dye,-1.,18)
 b.rod(Y*outer_r,Y*outer_r+Z*span_z,.004,seam)
 for u in [0.,1.]:
  var a=Z*(u*span_z+(2.*u-1.)*.001)
  var prev=a
  for j in range(1,35):
   var v=j/34.
   var p=a+(X*cos(12.5*v)+Y*sin(12.5*v))*v*outer_r
   b.rod(prev,p,.003,seam,-1.,5)
   prev=p
 roll=b.flush(root)
 apply()

func apply():
 var t=smoothstep(0.,1.,amount)
 for mesh in [sheet,glazing]:
  mesh.visible=t>.002
  mesh.material_override.set_shader_parameter("drop",height*t)
 var r=sqrt(lerpf(outer_r*outer_r,.013*.013,t))
 var a=point(0.,t)
 var c=point(1.,t)
 roll.position=Vector3((a.x+c.x)*.5,a.y,0.)
 roll.rotation.z=side*t*height*2./(outer_r+r)
 roll.scale=Vector3(r/outer_r,r/outer_r,c.z/span_z)

func advance(dt):
 var target=1. if down else 0.
 if target==amount:return
 amount=move_toward(amount,target,dt*1.03)
 apply()

func clear():
 if is_instance_valid(root):root.free()
