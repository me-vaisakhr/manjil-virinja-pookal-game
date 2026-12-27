extends RefCounted
# A bounded, world-anchored approximation of foliage shadowing in humid air.
# Palms come from the generated landscape; broadleaf crowns from wind_trees.
# No additional shadow camera, screen-colour copy, or allocation per frame.
const SIZE=160
const WIDTH=104.
const PIXEL=WIDTH/SIZE
const LAYER=1<<18
const CELL=32.
var grid={}
var crown_y=Vector2.ZERO
var crown_radius=0.
var last_candidates=0
var shader:ShaderMaterial
var panel:MeshInstance3D
var image:Image
var shadow:ImageTexture
var field=PackedByteArray()
var crowns=[]
var centre=Vector2(INF,INF)
var axis=Vector3.ZERO
var rebuilds=0
var compact=false
var humidity=.0
var scatter=.0
var allowed=false
var active_sun=Vector3.UP
var palette=Color.WHITE
var warm=Color.WHITE
var ceiling=11.
var height=3.6

# The low-end path uses the renderer's existing fog pass; no depth overlay.
static func profile(alt:float,cloud:float,wet:float,morning:bool)->Vector3:
 var low=(1.-smoothstep(.14,.64,alt))*smoothstep(-.15,.10,alt)
 var dawn=low*(1. if morning else .48)
 var rain=clampf(maxf(cloud,wet),0.,1.)
 var humid=.0035+.016*dawn+.013*rain
 var rays=.039*low*smoothstep(.075,.18,alt)*pow(1.-rain,2.5)
 var floor_height=lerpf(2.9,5.4,rain)+1.1*dawn
 return Vector3(humid,rays,floor_height)

func install(g):
 if panel:return
 crowns=g.air_crowns.duplicate()
 for p in g.wind_trees:crowns.append(Vector4(p.x,p.y,p.z,-3.6))
 index_crowns()
 image=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RG8)
 image.fill(Color.BLACK)
 field.resize(SIZE*SIZE*2)
 shadow=ImageTexture.create_from_image(image)
 shader=ShaderMaterial.new()
 shader.shader=preload("res://air_volume.gdshader")
 shader.render_priority=12
 shader.set_shader_parameter("canopy",shadow)
 panel=MeshInstance3D.new()
 panel.name="Humid air — canopy scattering"
 var quad=QuadMesh.new()
 quad.size=Vector2(2,2)
 panel.mesh=quad
 panel.material_override=shader
 panel.layers=LAYER
 panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 panel.extra_cull_margin=100000.
 panel.visible=false
 g.cam.add_child(panel)

func update(g,sun:Vector3,cloud:float,night:float,mist:Color,beam:Color,small:bool):
 if not panel:install(g)
 compact=small
 active_sun=sun
 var p=profile(sun.y,cloud,g.weather_amount,g.mins<744.)
 humidity=p.x
 scatter=p.y
 height=p.z
 palette=mist.lerp(Color("c9d4d1"),.52*(1.-night))
 warm=beam.lerp(Color("ffe0a2"),.35)
 # Base fog still shades transparent water, glass and effects.
 # Compact deliberately uses only the existing depth/height fog pass.
 g.env.fog_height=1.8
 g.env.fog_height_density=humidity*.5 if small else 0.
 g.env.fog_density+=humidity*.35 if small else .0009
 shader.set_shader_parameter("humidity",humidity)
 shader.set_shader_parameter("scatter",scatter)
 shader.set_shader_parameter("fog_height",height)
 shader.set_shader_parameter("air_color",palette)
 shader.set_shader_parameter("beam_color",warm)
 shader.set_shader_parameter("sun_dir",sun)
 shader.set_shader_parameter("ceiling",ceiling)
 present(g)

func present(g):
 if not panel:return
 allowed=not compact and g.env.fog_enabled and (humidity>.007 or scatter>.001) and not g.in_house and (g.cam.environment==null or g.cam.environment==g.env) and g.cam.current
 panel.visible=allowed
 if not allowed or scatter<.001:return
 var eye=g.cam.global_position
 var slope=Vector2(active_sun.x,active_sun.z)/maxf(active_sun.y,.12)
 var origin=Vector2(eye.x,eye.z)-slope*eye.y
 if origin.distance_to(centre)<7. and axis.distance_to(active_sun)<.025:return
 rebuild(origin,active_sun)

# Bounded broad phase: world-space cells never change once the village
# is built. Expand the projected footprint by the actual min/max crown
# elevation and widest radius; retain original blending order.
func index_crowns():
 grid.clear()
 crown_radius=0.
 crown_y=Vector2(INF,-INF)
 for i in crowns.size():
  var c=crowns[i]
  var key=Vector2i(floori(c.x/CELL),floori(c.z/CELL))
  if not grid.has(key):grid[key]=[]
  grid[key].append(i)
  crown_y.x=minf(crown_y.x,c.y)
  crown_y.y=maxf(crown_y.y,c.y)
  crown_radius=maxf(crown_radius,absf(c.w))

func candidates(low:Vector2,slope:Vector2,stretch:float):
 if grid.is_empty():index_crowns()
 var margin=Vector2.ONE*(crown_radius*stretch*1.65+PIXEL)
 var a=slope*crown_y.x
 var b=slope*crown_y.y
 var start=low+Vector2(minf(a.x,b.x),minf(a.y,b.y))-margin
 var end=low+Vector2.ONE*WIDTH+Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+margin
 var ids=[]
 for z in range(floori(start.y/CELL),floori(end.y/CELL)+1):
  for x in range(floori(start.x/CELL),floori(end.x/CELL)+1):
   var cell=grid.get(Vector2i(x,z))
   if cell!=null:ids.append_array(cell)
 ids.sort()
 last_candidates=ids.size()
 return ids

func rebuild(where:Vector2,sun:Vector3):
 centre=where
 axis=sun
 var low=centre-Vector2.ONE*WIDTH*.5
 var slope=Vector2(sun.x,sun.z)/maxf(sun.y,.12)
 # Reuse one tightly packed RG8 staging field, preserving the original
 # per-crown UNORM quantization. Avoid thousands of Image virtual calls
 # and redundant vector normalization during a camera turn.
 field.fill(0)
 var stretch=1.+.12*minf(3.,slope.length())
 var horizontal=slope.normalized()
 var skew=1.-1./stretch
 var slanted=slope.length_squared()>.01
 # Project actual crown centres along the sun vector to the common ground
 # plane. Radial gaps approximate palm fronds; broadleaf trees are denser.
 for id in candidates(low,slope,stretch):
  var c=crowns[id]
  var radius=absf(c.w)
  var at=(Vector2(c.x,c.z)-slope*c.y-low)/PIXEL
  var r=radius/PIXEL
  var ext=r*stretch*1.65
  if at.x+ext<0. or at.x-ext>=SIZE or at.y+ext<0. or at.y-ext>=SIZE:continue
  var seed=sin(c.x*1.81+c.z*.73)*7.
  for y in range(maxi(0,floori(at.y-ext)),mini(SIZE,ceili(at.y+ext)+1)):
   for x in range(maxi(0,floori(at.x-ext)),mini(SIZE,ceili(at.x+ext)+1)):
    var d=(Vector2(x+.5,y+.5)-at)/r
    if slanted:d-=horizontal*d.dot(horizontal)*skew
    var length=d.length()
    if length>=1.65:continue
    var leaf=.5+.5*cos(atan2(d.y,d.x)*9.+seed+length*4.)
    var shade=(1.-smoothstep(.39,1.,length))*(.42+.58*leaf if c.w>0. else .79+.21*leaf)
    var cover=1.-smoothstep(.75,1.65,length)
    var index=(y*SIZE+x)*2
    field[index]=roundi(255.*(1.-(1.-float(field[index])/255.)*(1.-shade)))
    field[index+1]=maxi(field[index+1],roundi(255.*cover))
 image.set_data(SIZE,SIZE,false,Image.FORMAT_RG8,field)
 shadow.update(image)
 shader.set_shader_parameter("field_min",low)
 shader.set_shader_parameter("field_size",WIDTH)
 rebuilds+=1
