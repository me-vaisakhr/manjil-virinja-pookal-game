extends RefCounted
# Contact history is independent of the current mesh resolution and livery.
const Finish=preload("res://vehicle_finish.gd")
const Lattice=preload("res://soft_body.gd")
const SKIN=preload("res://crumple.gdshader")
const SCUFF=preload("res://damage_marks.gdshader")
const PANELS=["Body","FrontR","RearR","FrontL","RearL","Bonnet","Fork","CabL","BusDoor"]
const FINISHES=["paint","alloy","lens","matte","wood"]
const TWO=["bike","scooter","bullet"]
const SINGLE=TWO+["auto","pinkauto"]
const COACH=["bus","privatebus"]
# Pressed round lamp openings (centre, minimum z, glass radius) in cars.py.
# The flutes in front of the bulb are baked into other material batches.
const ROUND_LAMPS={"taxi":Vector4(.617,.416,1.96,.09),"saloon":Vector4(.561,.399,1.77,.08)}
const WIDTH={"bike":.32,"scooter":.34,"bullet":.37,"auto":.64,"pinkauto":.66,"jeep":.77,"taxi":.84,"saloon":.74,"matador":1.01,"lorry":1.19,"goods":1.19,"classic":1.19,"bus":1.25,"privatebus":1.25}
const FLAGS=["lamp_l","lamp_r","bumper","bonnet","door_l","door_r","radiator","wheel",
 "windscreen","glass_left","glass_right","glass_shattered"]
const PANES=preload("res://windscreen.gd").SCREENS
const LIMIT=3

# Ensure malformed or old saves cannot upload invalid GPU uniforms.
static func load_sites(rows):
 var kept=[]
 if rows is Array:
  for row in rows:
   if kept.size()==LIMIT:break
   if not row is Array or row.size() not in [9,10,11]:continue
   if row.size()==11:
    if typeof(row[9]) not in [TYPE_FLOAT,TYPE_INT] or row[9]!=0. or typeof(row[10]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(row[10]) or row[10]<=0. or row[10]>1.5:continue
   if row.size()==10:
    if typeof(row[9]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(row[9]) or row[9]<.055 or row[9]>.32:continue
   var ok=true
   for i in [0,1,2,3,4,5,6,8]:
    if typeof(row[i]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(row[i]) or absf(row[i])>8.:ok=false
   if not ok or not row[7] is String or not Color.html_is_valid(row[7]):continue
   if row[5]<.1 or row[5]>2. or row[6]<0. or row[6]>.65:continue
   if absf(Vector2(row[3],row[4]).length_squared()-1.)>.01:continue
   kept.append(row.duplicate())
 return kept

static func location(row):
 return Vector3(row[0],row[1],row[2])

static func record(d,key,ends,p:Vector3,contact,v,slide,strength):
 var width=WIDTH[key]
 p.x=clampf(p.x,-width,width)
 p.z=clampf(p.z,-ends.y,ends.x)
 p.y=clampf(p.y,ends.z-.16,ends.z+.65)
 var n:Vector3=contact.get("normal",Vector3.ZERO)
 n.y=0.
 if n.length_squared()<.04:
  n=Vector3.RIGHT*signf(p.x) if absf(p.x)>width*.85 and p.z<ends.x-.28 and p.z> -ends.y+.28 else Vector3.BACK*signf(p.z)
 if n.is_zero_approx():n=Vector3.BACK
 n=n.normalized()
 if n.dot(p)>0.:n=-n
 var direct=absf(n.z)>.62
 var frontal=direct and (p.z< -ends.y*.68 if key=="bike" else p.z>ends.x*.68)
 var colour:Color=contact.get("paint",Color.TRANSPARENT)
 var scrape=maxf(colour.a,.55)*smoothstep(1.,5.5,slide)
 if colour.a<.01:colour=Color(.18,.16,.13)
 var radius=clampf(.33+sqrt(strength)*.88+slide*.036,.38,1.42)
 if key in TWO:radius*=.6
 var limit=.13 if key in TWO else (.195 if not direct or key in COACH else .33)
 var depth=limit*smoothstep(2.65,17.7,v)
 var sites=d.sites
 # Accumulate blows to the same sheet instead of pushing it through the cab.
 for i in sites.size():
  var old=sites[i]
  if p.distance_to(location(old))<radius*.63:
   depth=minf(limit,maxf(old[6],depth)+minf(old[6],depth)*.44)
   radius=maxf(radius,old[5])
   sites.remove_at(i)
   break
 if sites.size()>=LIMIT:
  var weakest=0
  for i in sites.size():
   if sites[i][6]<sites[weakest][6]:weakest=i
  sites.remove_at(weakest)
 var site=[p.x,p.y,p.z,n.x,n.z,radius,depth,colour.to_html(false),scrape]
 # Only the swept chassis supplies a measured post half-width. A nine
 # element record still represents a broad hit, including pre-update saves.
 if contact.has("post"):site.append(contact.post)
 elif contact.get("span",0.)>0.:site.append_array([0.,minf(1.5,contact.span)])
 sites.push_front(site)
 var c=d.parts
 # Remember the cracked pane independently of the three latest dents.
 # Contact velocity is the normal component after sharing the impulse.
 if PANES.has(key) and ((frontal and v>=8.) or (not direct and p.z>0. and v>=12.)):
  c.windscreen=true
  if p.x>=0.:c.glass_left=true
  else:c.glass_right=true
  if v>=12.:c.glass_shattered=true
 if frontal and v>6. and key!="bike":
  if key in SINGLE or p.x>=-.12:c.lamp_l=true
  if key in SINGLE or p.x<=.12:c.lamp_r=true
 if direct and v>8. and key not in TWO:c.bumper=true
 if frontal and key not in SINGLE:
  if v>10.2 and absf(p.x)<width*.87:c.radiator=true
  if v>10.6 and key not in COACH:c.bonnet=true
 if key not in SINGLE and key not in COACH and v>12. and (not direct or (frontal and v>16.)):
  if p.x>=0.:c.door_l=true
  else:c.door_r=true
 if v>7. and (key in TWO or absf(p.x)>width*.49):
  c.wheel=true
  d.pull=1. if p.x>=0. else -1.

# A fractured laminated sheet stays in its frame. Project a small shared
# fracture map onto the real glass surface, using the wiper calibration to
# exclude rear and side windows. A second pass below rain keeps the original
# tint and both views of the cracks as the player gets in and out.
const FRACTURE="""shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D fissures:filter_linear_mipmap, repeat_disable;
uniform vec3 pivot;
uniform vec4 pane;
uniform vec2 sides;
uniform bool shattered;
uniform bool split_pane;
uniform float onset = 1.0;
varying vec3 local;
void vertex() {
 local = VERTEX + pivot;
}
float splinter(vec2 q) {
 vec2 uv = vec2(0.25,0.375) + q*vec2(0.21875,0.4375);
 float fault = texture(fissures,uv).r;
 // Grow from the stressed lower corner, leaving the far side clearer.
 float reach = mix(0.03,shattered ? 2.95 : 0.68,onset);
 return fault * (1.0-smoothstep(reach*0.55,reach,length(q)));
}
void fragment() {
 if (local.z<pane.w || abs(local.x)>pane.x+0.008 || local.y<pane.y || local.y>pane.z) discard;
 float h = pane.z-pane.y;
 vec2 q = vec2(local.x,local.y-pane.y)/h;
 float edge = 0.57*pane.x/h;
 float a = splinter(vec2(edge-q.x,q.y-0.32))*sides.x;
 float b = splinter(vec2(edge+q.x,0.45-q.y))*sides.y;
 float opacity = split_pane ? (q.x>0.0 ? a : b) : max(a,b);
 ALBEDO = vec3(0.83,0.95,0.98);
 ROUGHNESS = 0.38;
 ALPHA = min(0.97,opacity*1.65);
}
"""
static var fracture_shader:Shader
static var fracture_map:ImageTexture

static func _line(img:Image,a:Vector2,b:Vector2,light:float):
 var length=ceili(a.distance_to(b))
 for i in length:
  var p=Vector2i(a.lerp(b,float(i)/length))
  if p.x<2 or p.x>=510 or p.y<2 or p.y>=254:continue
  img.set_pixelv(p,Color(light,0.,0.))
  if light>.72:img.set_pixel(p.x,p.y+1,Color(.38,0.,0.))

static func _fractures():
 # A fixed local seed prevents a load, repair or LOD swap from redrawing
 # the splinters differently. No per-frame geometry or texture uploads.
 var rng=RandomNumberGenerator.new()
 rng.seed=217
 var img=Image.create(512,256,false,Image.FORMAT_R8)
 var start=Vector2(128,96)
 var previous=[]
 for i in 18:
  var angle=TAU*(i+rng.randf_range(-.32,.32))/18.
  var a=start
  var spoke=[]
  for radius in [4.,10.,17.,32.,51.,72.,99.,132.,185.,254.,355.]:
   var b=start+Vector2.from_angle(angle)*radius*rng.randf_range(.86,1.11)
   var joint=a.lerp(b,.5)+Vector2.from_angle(angle+PI*.5)*rng.randf_range(-.1,.1)*(b-a).length()
   var light=rng.randf_range(.67,1.)
   _line(img,a,joint,light)
   _line(img,joint,b,light)
   if previous and radius<104. and (radius<19. or rng.randf()<.54):
    _line(img,b,previous[spoke.size()],rng.randf_range(.38,.75))
   if radius>12. and rng.randf()<.43:
    _line(img,joint,joint+Vector2.from_angle(angle+rng.randf_range(-.97,.97))*radius*.44,.54)
   spoke.append(b)
   a=b
   angle+=rng.randf_range(-.09,.09)
   if radius>74. and rng.randf()<.18:break
  previous=spoke
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)

static func _glass(art,item,c,onset):
 # Private Ambassador commuters have no commercial fleet paint key.
 var key=art.get_meta("fleet_key",art.get_meta("stream_key","taxi"))
 var pane=art.get_meta("paint_parts").get("Body/glass")
 if not PANES.has(key) or not is_instance_valid(pane) or pane.material_override:return
 if not fracture_shader:
  fracture_shader=Shader.new()
  fracture_shader.code=FRACTURE
  fracture_map=_fractures()
 var original=pane.get_surface_override_material(0)
 if not original:original=pane.mesh.surface_get_material(0)
 var finish=original.duplicate()
 var cracks=ShaderMaterial.new()
 cracks.shader=fracture_shader
 cracks.render_priority=1
 cracks.set_shader_parameter("fissures",fracture_map)
 cracks.set_shader_parameter("pane",PANES[key])
 cracks.set_shader_parameter("pivot",pane.get_parent().position)
 cracks.set_shader_parameter("shattered",c.has("glass_shattered"))
 cracks.set_shader_parameter("split_pane",key in COACH or key in ["lorry","classic","goods"])
 cracks.set_shader_parameter("sides",Vector2(float(c.has("glass_left")),float(c.has("glass_right"))))
 cracks.set_shader_parameter("onset",onset)
 if finish is ShaderMaterial:Finish.track(finish)
 finish.next_pass=cracks
 pane.material_override=finish
 if onset<1.:item.materials.append(cracks)
 item.nodes.append([pane,finish,null])

static func material(shader,pivot,d,sites,pushes,onset,item):
 var m=ShaderMaterial.new()
 m.shader=shader
 m.set_shader_parameter("pivot",pivot)
 m.set_shader_parameter("count",d.sites.size())
 m.set_shader_parameter("cells",item.lattice.texture)
 m.set_shader_parameter("cell_bounds",item.bounds)
 m.set_shader_parameter("sites",sites)
 m.set_shader_parameter("pushes",pushes)
 m.set_shader_parameter("onset",onset)
 return m

static func bind(art,d,animate,before={}):
 var sites=PackedVector4Array()
 var pushes=PackedVector4Array()
 var paint=PackedVector4Array()
 for row in d.sites:
  sites.append(Vector4(row[0],row[1],row[2],row[5]))
  pushes.append(Vector4(row[3],row[9] if row.size()==10 else 0.,row[4],row[6]))
  var col=Color(row[7])
  if RenderingServer.get_current_rendering_method()!="gl_compatibility":col=col.srgb_to_linear()
  paint.append(Vector4(col.r,col.g,col.b,row[8]))
 sites.resize(LIMIT)
 pushes.resize(LIMIT)
 paint.resize(LIMIT)
 var lights=Vector2(float(d.parts.has("lamp_l")),float(d.parts.has("lamp_r")))
 var socket=ROUND_LAMPS.get(art.get_meta("fleet_key",""),Vector4.ZERO)
 var onset=.04 if animate else 1.
 var item={"art":art,"nodes":[],"materials":[],"hinges":[],"dark":[],"age":0. if animate else 4.}
 item.lattice=Lattice.new()
 item.bounds=item.lattice.bind(d.sites,animate)
 if d.parts.has("windscreen"):
  _glass(art,item,d.parts,1. if before.has("windscreen") else onset)
 var newest=d.sites[0]
 if animate and newest.size()==10 and newest[6]>.01:
  # The sweep stops the collision hull on contact. Only the sprung artwork
  # travels into the space freed by the *new* dent, then rebounds.
  item.rest=art.position
  var normal=Vector3(newest[3],0.,newest[4])
  var reach=minf(.31,newest[6])
  # The rounded front corners sit slightly behind the central bumper.
  # Keep a flat wall, a side swipe or a broadside impact out of this case.
  if art.get_meta("fleet_key","") in ["taxi","saloon"] and normal.z<-.95:
   reach+=.03*smoothstep(.25,.58,absf(newest[0]))
  item.travel=art.basis*(-normal)*reach
 var layers={}
 for path in art.get_meta("paint_parts"):
  var group=path.get_slice("/",0)
  if group not in PANELS:continue
  var obj=art.get_meta("paint_parts")[path]
  if not is_instance_valid(obj):continue
  var hinge=(group=="Bonnet" and d.parts.has("bonnet")) or (group=="FrontL" and d.parts.has("door_l")) or (group=="FrontR" and d.parts.has("door_r"))
  if hinge:item.hinges.append([obj,obj.transform,group])
  var kind=path.get_slice("/",1)
  if kind not in FINISHES or obj.material_override or obj.material_overlay:continue
  var pivot=obj.get_parent().position
  if group!="Body":
   var bounds=obj.mesh.get_aabb()
   bounds.position+=pivot
   var touches=false
   for site in d.sites:
    if bounds.grow(site[5]*1.2).has_point(location(site)):touches=true
   if not touches:continue
  if not layers.has(group):
   var mark=material(SCUFF,pivot,d,sites,pushes,onset,item)
   mark.set_shader_parameter("transfer",paint)
   layers[group]=mark
   item.materials.append(mark)
  var skin=material(SKIN,pivot,d,sites,pushes,onset,item)
  var finish=obj.get_surface_override_material(0)
  if not finish:finish=obj.mesh.surface_get_material(0)
  Finish.damaged(skin,finish)
  skin.set_shader_parameter("lens",kind=="lens")
  skin.set_shader_parameter("lamps",lights)
  skin.set_shader_parameter("socket",socket)
  obj.material_override=skin
  obj.material_overlay=layers[group]
  item.materials.append(skin)
  item.nodes.append([obj,skin,layers[group]])
 return item

static func release(item):
 if item.has("rest") and is_instance_valid(item.art):item.art.position=item.rest
 for pair in item.nodes:
  Finish.untrack(pair[1])
  var obj=pair[0]
  if not is_instance_valid(obj):continue
  if obj.material_override==pair[1]:obj.material_override=null
  if obj.material_overlay==pair[2]:obj.material_overlay=null
 for hinge in item.hinges:
  if is_instance_valid(hinge[0]):hinge[0].transform=hinge[1]
 for lens in item.dark:
  if is_instance_valid(lens):lens.show()

# Move the sheet around its factory pivot independently of normal opening
# controls. A sprung latch must never permanently lock out driving or exit.
static func animate(item,dt):
 item.lattice.tick(dt)
 var t=item.age
 item.age+=dt
 if t<.095 or item.has("rest"):
  var onset=1.-.96*pow(1.-minf(1.,item.age/.095),2.)
  if t<.095:
   for m in item.materials:m.set_shader_parameter("onset",onset)
  if item.has("rest"):
   item.art.position=item.rest+item.travel*smoothstep(.007,.096,item.age)*(1.-smoothstep(.098,.36,item.age))
   if item.age>=.36:item.erase("rest")
 var wave=sin(minf(PI,item.age*5.8))*exp(-item.age*2.9)
 for hinge in item.hinges:
  var obj=hinge[0]
  if not is_instance_valid(obj):continue
  var group=hinge[2]
  var lid=group=="Bonnet"
  var angle=(.065+.24*wave) if lid else (.031+.39*wave)
  if group!="FrontR":angle*=-1.
  # When an occupant opens the door fully do not add another opening on top.
  var parent=obj.get_parent()
  var fraction=1.-smoothstep(.1,.9,absf(parent.rotation.x if lid else parent.rotation.y))
  obj.transform=Transform3D(Basis(Vector3.RIGHT if lid else Vector3.UP,angle*fraction),Vector3.ZERO)*hinge[1]

static func darken(item,parts,pair,beams):
 if not parts.has("lamp_l") and not parts.has("lamp_r"):return
 if is_instance_valid(pair):
  for lens in pair.get_children():
   if not lens is MeshInstance3D:continue
   if parts.has("lamp_l" if lens.position.x>=0. else "lamp_r"):
    lens.hide()
    if lens not in item.dark:item.dark.append(lens)
 for beam in beams:
  if is_instance_valid(beam) and parts.has("lamp_l" if beam.position.x>=0. else "lamp_r"):beam.hide()
