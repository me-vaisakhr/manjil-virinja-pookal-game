extends RefCounted
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const TEAK=Color("633925")
const PALETTE=[Color("ffc964"),Color("ff5550"),Color("fff4ae"),Color("38ede0"),Color("fff0bb"),Color("ff8359")]
var b=Craft.new()
var lit=Craft.new()
var glow=[]
var stars=[]
var eaves={}
var palms=[]
var haze=ShaderMaterial.new()
var rng=RandomNumberGenerator.new()

func light(node,pos,d,power,colour):
 var l=OmniLight3D.new()
 l.omni_range=d
 l.light_color=Color(colour)
 l.light_energy=power
 l.distance_fade_enabled=true
 l.distance_fade_begin=38.
 l.distance_fade_length=16.
 node.add_child(l)
 l.position=pos

func _batch(parent):
 if not b.vertices.is_empty():b.flush(parent)
 var bulbs
 if not lit.vertices.is_empty():
  bulbs=lit.flush(parent)
  bulbs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if glow.is_empty():return null
 # Inexpensive additive falloff. Each filament occupies one camera-facing quad.
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 var v=PackedVector3Array()
 var uv=PackedVector2Array()
 var colors=PackedColorArray()
 var index=PackedInt32Array()
 for l in glow:
  var k=v.size()
  for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
   v.append(l[0])
   uv.append(corner*l[1])
   colors.append(l[2])
  index.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+3,k]))
 data[Mesh.ARRAY_VERTEX]=v
 data[Mesh.ARRAY_TEX_UV]=uv
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_INDEX]=index
 var obj=MeshInstance3D.new()
 obj.mesh=ArrayMesh.new()
 obj.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 obj.material_override=haze
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 obj.extra_cull_margin=1.3
 parent.add_child(obj)
 glow.clear()
 return {"bulbs":bulbs,"halo":obj}

func _string(a,c,sag,count,offset=0):
 var p=a
 for i in range(1,count+1):
  var t=float(i)/count
  var end=a.lerp(c,t)-Y*(4.*t*(1.-t)*sag)
  b.rod(p,end,.012,Color("402d22"),-1,4)
  var q=end-Y*.068
  var col=PALETTE[(i+offset)%6] if offset>=0 else PALETTE[2]
  b.rod(end,q,.021,TEAK,-1,4)
  lit.egg(q,Vector3(.047,.065,.047),col,6,3)
  glow.append([q,.35,col])
  p=end

func _star(parent,p,r,colour,turn=0.):
 var obj=Node3D.new()
 parent.add_child(obj)
 obj.position=p
 obj.rotation.y=turn
 stars.append([obj,turn])
 var shape=Craft.new()
 shape.material=lit.material
 var ring=[]
 for i in 10:
  var u=TAU*i/10
  ring.append((X*sin(u)+Y*cos(u))*r*(1. if i%2==0 else .405))
 for side in [-1,1]:
  var center=Z*r*.31*side
  for i in 10:
   var a=ring[i]
   var c=ring[(i+1)%10]
   var hue=colour.lerp(Color("ffe79a"),.36 if i%2 else .06)
   shape.face(center,a,c,c,hue)
   shape.rod(a,c,r*.013,Color("f49633"),-1,4)
   for j in 4:
    var t=(j+1)*.155
    var q=center.lerp(a.lerp(c,.22 if i%2==0 else .78),t)+Z*.005*side
    shape.egg(q,Vector3.ONE*r*(.036-.004*j),Color("fffbd9"),5,3)
  shape.egg(center,Vector3.ONE*r*.113,Color("fffde5"),7,4)
 var star=shape.flush(obj)
 star.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 glow.append([p,r*1.95,colour])
 return star

func sync_power(g):
 # The decorations outlive the streamed interiors. Leave the paper and glass
 # in place when disconnected, without changing the shared festival material.
 for h in g.households.houses:
  var fixture=eaves.get(h.index)
  if not fixture:continue
  var on=g.switches.homes.powered(g,h)
  if on==fixture.halo.visible:continue
  fixture.halo.visible=on
  fixture.star.material_override=null if on else b.material
  fixture.bulbs.material_override=null if on else b.material

func animate(t):
 for i in stars.size():
  var star=stars[i]
  star[0].rotation.y=star[1]+.164*sin(t*1.34+i*1.37)
  star[0].rotation.z=.044*cos(t*1.65+i*1.68)

func _home(parent,x,z,turn,paint):
 var node=Node3D.new()
 parent.add_child(node)
 node.name="RoadsideHome"
 node.position=Vector3(x,0,z)
 node.rotation.y=turn
 for j in 3:b.box(Vector3(0,.052*(3-j),3.46+.31*j),Vector3(2.14,.106*(3-j),.33),Color("804631"))
 b.box(Y*.17,Vector3(8.3,.34,6.6),Color("966750"))
 b.box(Y*1.78-Z*.69,Vector3(8.08,2.84,4.94),Color(paint))
 for side in [-1,1]:
  var q=X*side*2.36+Y*1.76+Z*1.8
  b.box(q,Vector3(1.6,1.48,.19),TEAK)
  lit.box(q+Z*.12,Vector3(1.47,1.34,.015),Color("ffbc5e"))
  for i in range(-3,4):b.box(q+X*i*.19+Z*.14,Vector3(.039,1.36,.045),TEAK)
  for i in range(-1,2):b.box(q+Y*i*.43+Z*.14,Vector3(1.48,.033,.05),TEAK)
  for a in [1.32,3.81]:
   var p=X*side*a+Z*3.
   b.box(p+Y*1.69,Vector3(.156,2.69,.156),TEAK)
   for k in range(3):
    b.box(p+Y*(.44+k*.15),Vector3(.37-.054*k,.154,.37-.054*k),Color("ece0be"))
  var v=Y*4.66-Z*.25
  var end=Y*2.95+Z*side*3.74
  b.face(v-X*4.52,v+X*4.52,end+X*4.52,end-X*4.52,Color("8d3826"))
  for i in range(-31,32):
   var c=Color("b4522d").lerp(Color("823325"),rng.randf())
   b.rod(v+X*.144*i,end+X*.144*i,.078,c,-1,6)
  b.face(X*4.025*side+Y*3.-Z*3.22,X*4.025*side+v,X*4.025*side+Y*3.+Z*3.21,X*4.025*side+Y*3.+Z*3.21,Color(paint))
 b.rod(Y*4.65-Z*.25-X*4.59,Y*4.65-Z*.25+X*4.59,.144,TEAK)
 b.box(Y*1.53+Z*1.8,Vector3(1.62,2.31,.17),TEAK)
 lit.box(Y*1.494+Z*1.9,Vector3(1.32,2.22,.12),Color("ffb85b"))
 b.box(Y*1.49+Z*1.99,Vector3(.92,2.22,.08),Color("783720"),Basis(Y,.4))
 _string(Vector3(-4.37,3.,3.78),Vector3(4.37,3.,3.78),.21,27,2)
 _star(node,Vector3(2.5,2.21,3.85),.55,PALETTE[1 if x>0 else 3])
 b.rod(Vector3(2.5,3.,3.85),Vector3(2.5,2.62,3.85),.017,TEAK)
 _batch(node)
 light(node,Vector3(0,2.6,3.3),5.3,1.22,"ffad59")

func _palm(parent,x,z,scale_factor):
 var m=MeshInstance3D.new()
 parent.add_child(m)
 m.mesh=palms[rng.randi_range(0,2)]
 m.material_override=parent.get_parent().arbor_shader
 m.position=Vector3(x,-.18,z)
 m.rotation.y=rng.randf()*TAU
 m.scale=Vector3.ONE*scale_factor
 var shape=CollisionShape3D.new()
 shape.shape=CylinderShape3D.new()
 shape.shape.radius=.24
 shape.shape.height=4.
 parent.get_node("Walls").add_child(shape)
 shape.position=Vector3(x,2.,z)

func _garden(parent):
 for side in [-1,1]:
  for a in range(9):
   var p=Vector3(side*(7.05+rng.randf_range(.0,.34)),0,a*2.5-6.)
   b.egg(p+Y*.41,Vector3(.59,.71,1.27),Color("46752b")*rng.randf_range(.76,1.2),7,4)
   for k in 9:
    var v=Vector3(rng.randf_range(-.85,.85),rng.randf_range(.72,1.14),rng.randf_range(-.8,.8))
    b.egg(p+v,Vector3.ONE*.093,Color("f25437") if a%2 else Color("ffc02a"),5,3)
  for j in range(3):_palm(parent,side*(9.5+rng.randf_range(.25,2.9)),-9.+j*5.,.84+rng.randf_range(0.,.43))
  for j in range(3):_palm(parent,side*(.9+j*4.),-11.-rng.randf()*2.8,.83+rng.randf_range(.0,.5))
 _batch(parent)

func build(g,church,temple,mosque,marker):
 rng.seed=1225
 lit.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 haze.shader=Shader.new()
 haze.shader.code="""shader_type spatial;
 render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
 varying vec2 radial;
 void vertex(){
  radial=sign(UV);
  vec4 p=MODELVIEW_MATRIX*vec4(VERTEX,1.);
  p.xyz+=vec3(UV,.074);
  POSITION=PROJECTION_MATRIX*p;
 }
 void fragment(){
  float d=length(radial);
  ALBEDO=COLOR.rgb;
  ALPHA=pow(max(0.,1.-d),3.)*.49;
 }"""
 for k in 3:
  var m=g.palm_model()
  palms.append(m.mesh)
  m.free()
 _garden(church)
 # Paved path is level with the village soil. Leave the crossroad open.
 b.box(Vector3(0,-.062,15.33),Vector3(16.,.132,20.8),Color("9b5e42"))
 for i in range(9):
  for j in 28:
   var p=Vector3((i-4)*.88,.005,5.61+j*.724)
   var c=Color("b57c57").lerp(Color("edc082"),rng.randf()*.5)
   b.box(p,Vector3(.861,.019,.713),c)
 for s in [-1,1]:
  for z in [8.,15.8,23.6]:
   var p=Vector3(6.98*s,0,z)
   b.rod(p,p+Y*6.65,.09,TEAK,.069)
   for i in 22:
    lit.egg(p+Y*(.55+i*.28)+X*.077*s,Vector3.ONE*.048,PALETTE[i%6],5,3)
   lit.egg(p+Y*6.7,Vector3.ONE*.147,PALETTE[2])
   b.box(p+Y*.3,Vector3(.39,.6,.39),Color("a5754a"))
  for j in 2:
   for y in [3.1,5.25]:
    var a=Vector3(6.98*s,y,8.+7.8*j)
    _string(a,a+Z*7.8,.68,24,1 if y<4 else -1)
 for j in range(3):
  var z=8.+j*7.8
  _string(Vector3(-6.98,6.56,z),Vector3(6.98,6.56,z),1.19,45,j)
  for k in range(-2,3):
   var x=k*2.58
   var y=4.54+.19*absf(k)
   var r=.53 if k==0 else .42
   _star(church,Vector3(x,y,z),r,PALETTE[(j*3+k+6)%6])
   b.rod(Vector3(x,y+r,z),Vector3(x,5.37+1.19*pow(x/6.98,2),z),.012,TEAK,-1,4)
  light(church,Vector3(0,4.1,z),8.,1.27,"ffc078")
 for side in [-1,1]:
  light(church,Vector3(4.6*side,5.94,8.3),10.6,2.85,"ffe7b9")
  light(church,Vector3(5.*side,10.65,6.9),5.8,1.74,"ffdd9f")
 _batch(church)
 b.rod(Vector3.ZERO,Y*2.64,.044,TEAK)
 b.box(Y*1.33,Vector3(1.45,.47,.094),Color("154133"))
 _star(marker,Y*2.16,.49,Color("ff6e37"))
 g.text3(marker,Y*1.33+Z*.055,"CAROL   ·   F6",.0036)
 _batch(marker)
 # Stars hang just outside the eaves at family homes and at the tea shop.
 for i in g.VILLAGE_PLAN.size():
  var data=g.VILLAGE_PLAN[i]
  if data.size()>4 and data[4] not in ["CHAYA","HOME"]:continue
  var node=Node3D.new()
  g.add_child(node)
  node.position=Vector3(data[0],g.height_at(data[0],data[1]),data[1])
  node.rotation.y=data[2]*PI*.5
  var star=_star(node,Vector3(2.56,2.48,4.),.494,PALETTE[rng.randi_range(0,5)])
  b.rod(Vector3(2.56,2.83,4.),Vector3(2.56,3.22,3.3),.014,TEAK)
  _string(Vector3(-4.,3.24,3.96),Vector3(4.,3.24,3.96),.28,26,2)
  var fixture=_batch(node)
  if data.size()==4 or data[4]=="HOME":
   fixture.star=star
   eaves[i]=fixture
 # Saved breakers are read before the festival is built.
 sync_power(g)
