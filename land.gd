extends "res://country.gd"

const Craft=preload("res://craft.gd")
const Finish=preload("res://building_finish.gd")
const PorchShade=preload("res://porch_shade.gd")
const Platforms=preload("res://route12.gd")
var home_windows=preload("res://house_windows.gd").new()
var village_clock=preload("res://village_clock.gd").new()
const UP=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK
const wood=Color("603c29")
const dark=Color("302820")
const ivory=Color("f8e5b2")
const brass=Color("e1ae52")
const red=Color("a74328")
const teal=Color("398378")
const pale=Color("d8e1cf")
const tar=Color("68645b")
const bank=Color("935733")
const green=Color("598044")
const tile=Color("ae492b")
const earth=Color("ad7246")
const leaf=Color("6e943f")
var b=Craft.new()
var rng=RandomNumberGenerator.new()
var walls:StaticBody3D
var water_mat:ShaderMaterial
var river_life=preload("res://river_garden.gd").new()
var zone_marks=[]
var sprout=[]
var bulbs=[]
const Woods=preload("res://woodland.gd")
const Verge=preload("res://verge.gd")
var ixora_sites=PackedVector3Array()
var arbor_shader:ShaderMaterial
var wind_trees=[]
var mango_sites=[]
var plantains=preload("res://plantains.gd").new()
# Bound batches independently of the camera and graphics tier. Keep world
# coordinates for bent leaves so the wind phase is continuous between cells.
const PALM_CELL=20.
const GARDEN_CELL=16.
var palm_cells={}
var air_crowns=[]
var env:Environment
var sun:DirectionalLight3D
var clock_sky:ProceduralSkyMaterial
func rr(lo=0.0,hi=1.0): return rng.randf_range(lo,hi)
func ground(x,z): return Vector3(x,0,z)
func solid(x,z,w,d,h=3.2,y=0.0):
 var shape=BoxShape3D.new()
 shape.size=Vector3(w,h,d)
 var obj=CollisionShape3D.new()
 obj.shape=shape
 obj.position=Vector3(x,y+h/2,z)
 walls.add_child(obj)

func text3(parent,pos,words,size=.012,ang=0.0,col=ivory):
 var sign=Label3D.new()
 const labels={"CHAYA":"ചായക്കട","STORES":"പലചരക്കുകട","POST OFFICE":"തപാൽ ഓഫീസ്","SCHOOL":"സ്കൂൾ ഓഫീസ്","Kadavu":"കടവ്",
  "East bank":"കിഴക്കേക്കര","Post road":"പോസ്റ്റോഫീസ് വഴി","Paddy bend":"വയൽ വളവ്","North grove":"വടക്കേ തോപ്പ്",
  "Ferry camp":"കടവുകേന്ദ്രം","North crossing":"വടക്കേ കടവ്","Hill ferry":"മലക്കടവ്","Paddy ferry":"വയൽക്കടവ്","South crossing":"തെക്കേ കടവ്"}
 if labels.has(words):
  sign.font=preload("res://fonts/board.tres")
  sign.language="ml"
  sign.text=labels[words]
  var width=1. if words=="Kadavu" else (1.38 if words!=words.to_upper() else 3.12)
  size=minf(size,width/sign.font.get_string_size(sign.text,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x)
 else:sign.text=words
 sign.pixel_size=size
 sign.font_size=48
 sign.outline_size=3
 sign.modulate=col
 sign.outline_modulate=dark
 sign.double_sided=false
 sign.rotation.y=ang
 parent.add_child(sign)
 sign.position=pos
 return sign

func environment():
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 clock_sky=ProceduralSkyMaterial.new()
 clock_sky.sky_top_color=Color("377699")
 clock_sky.sky_horizon_color=Color("ffe2a1")
 clock_sky.ground_horizon_color=Color("c3b686")
 clock_sky.sky_curve=0.23
 clock_sky.sun_angle_max=12
 env.sky.sky_material=clock_sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d7e7ff")
 env.ambient_light_energy=.69
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=.98
 env.tonemap_white=3.7
 env.fog_enabled=true
 env.fog_density=.0063
 env.fog_light_color=Color("e1d9af")
 env.fog_sky_affect=.18
 env.fog_sun_scatter=.24
 var we=WorldEnvironment.new()
 we.environment=env
 add_child(we)
 sun=DirectionalLight3D.new()
 add_child(sun)
 sun.light_color=Color("ffdda5")
 sun.light_energy=1.65
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=49
 sun.rotation_degrees=Vector3(-36,-42,0)
 # Keep the two existing cascades and atlas. Reduce the air gap around
 # narrow posts and soften the transition to the unshadowed distance.
 sun.shadow_normal_bias=.78
 sun.directional_shadow_blend_splits=true
 sun.directional_shadow_fade_start=.82
 install_textures()
 water_mat=make_water()

func water(x,z,w,d,y):
 var m=MeshInstance3D.new()
 m.mesh=PlaneMesh.new()
 m.mesh.size=Vector2(w,d)
 m.mesh.subdivide_width=37 if d>30 else 26
 m.mesh.subdivide_depth=63 if d>30 else 30
 if d>30:
  # Keep the moving surface inside the channel, including on the outside bends.
  var surfaces=m.mesh.surface_get_arrays(0)
  var verts:PackedVector3Array=surfaces[Mesh.ARRAY_VERTEX]
  var banks=PackedVector2Array()
  banks.resize(verts.size())
  # Store flow and still depth in the existing surface, once. Each bank's
  # slope is sampled once per row. Interpolating those slopes across the
  # channel gives the centred difference in current_at at every vertex.
  var flow=PackedColorArray()
  flow.resize(verts.size())
  # Cache the survey interval for the entire row, including the two
  # interpolated bank rims. Avoid a per-vertex terrain search.
  var rows:PackedFloat32Array=survey.rows
  var rims=survey.rims
  var j=0
  var v=0.
  var edges=Vector2.ZERO
  var row=Vector2.ZERO
  var slopes=Vector2.ZERO
  var taper=0.
  var last_z=INF
  for k in verts.size():
   var tz:float=verts[k].z+z
   if tz!=last_z:
    row=Vector2(bank_at(tz,true),bank_at(tz,false))
    slopes=Vector2(bank_at(tz+.5,true)-bank_at(tz-.5,true),bank_at(tz+.5,false)-bank_at(tz-.5,false))
    taper=1.-smoothstep(CHANNEL_LIMIT-6.,CHANNEL_LIMIT,absf(tz))
    j=clampi(rows.bsearch(tz)-1,0,rows.size()-2)
    v=inverse_lerp(rows[j],rows[j+1],tz)
    edges=Vector2(lerpf(rims[0][j],rims[0][j+1],v),lerpf(rims[1][j],rims[1][j+1],v))
    last_z=tz
   banks[k]=row
   var tx=lerpf(row.x-.16,row.y+.16,verts[k].x/w+.5)
   verts[k].x=tx-x
   var u=inverse_lerp(row.x,row.y,tx)
   var along=taper*smoothstep(.035,.365,minf(u,1.-u))
   var turn=lerpf(slopes.x,slopes.y,u)
   # One RGBA8 attribute. Byte 128 is exactly straight, G is the
   # longitudinal speed fraction and B spans the 1.995 m deep bed.
   var distance=minf(tx-edges.x,edges.y-tx)
   var depth=0.
   if distance>0. and absf(tz)<=REGION_Z+4.:
    depth=maxf(0.,y-survey._bed(int(tx-edges.x>edges.y-tx),j,v,distance))
   flow[k]=Color((128.+roundf(63.*turn))/255.,along,depth*.5)
  surfaces[Mesh.ARRAY_COLOR]=flow
  surfaces[Mesh.ARRAY_TEX_UV2]=banks
  surfaces[Mesh.ARRAY_VERTEX]=verts
  m.mesh=ArrayMesh.new()
  m.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surfaces)
  m.material_override=water_mat
 else:
  # Every rice bed shares the same world-space rain and foot ripples.
  if floodbeds.is_empty():
   m.material_override=water_mat.duplicate()
   m.material_override.set_shader_parameter("pond",1.)
  else:m.material_override=floodbeds[0].material_override
  floodbeds.append(m)
 m.position=Vector3(x,y,z)
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(m)

# A low laterite wall follows the countryside limit. At the end of a
# district road, a paved turning apron and a painted board warn the driver.
func regional_boundary():
 for side in [-1.,1.]:
  for ns in [true,false]:
   var normal=(Z if ns else R)*side
   var edge=normal*(REGION_Z if ns else REGION_X)
   var at=edge+normal*.45
   var tangent=R if ns else Z
   var width=REGION_X if ns else REGION_Z
   solid(at.x,at.z,width*2.+2. if ns else .9,.9 if ns else width*2.+2.,80.,-5.)
   var last=Vector3.ZERO
   for j in range(-int(width),int(width)+1,3):
    var p=edge+tangent*j
    p.y=tyre_height(p.x,p.z)+1.06
    if j>-width and (not ns or j<bank_at(p.z,true) or j>bank_at(p.z,false)+3.):
     b.face(last,p,p-UP*2.1,last-UP*2.1,Color("8d5137")*(.93 if j%2 else 1.))
     b.rod(last,p,.119,Color("635040"))
    last=p
    if j> -width and j%192==0:b.flush(self)
   for i in 5:
    var p=edge+tangent*(road_x(i,edge.z) if ns else road_z(i,edge.x))-normal*.32
    p.y=tyre_height(p.x,p.z)+1.37
    b.box(p,tangent*5.9+UP*.71+normal.abs()*.11,red)
    for h in [-1.,1.]:b.rod(p+tangent*h*2.4,p+tangent*h*2.4-UP*1.51,.065,wood)
    text3(self,p-normal*.072,"ROAD ENDS   /   TURN HERE",.0051,atan2(-normal.x,-normal.z))
   b.flush(self)

func in_turnout(x,z):
 return (x>=-23. and x<=8. and absf(z)>45. and absf(z)<79.) or (z>=-20. and z<=13. and ((x>=-75. and x<=-42.) or (x>=62. and x<=96.)))

# Only change the uniform at start or when the graphics budget changes.
func set_relief_mode(mode:int):
 water_mat.set_shader_parameter("water_detail",mode)
 if not floodbeds.is_empty():floodbeds[0].material_override.set_shader_parameter("water_detail",mode)
 for surface in [ground_shader,bund_shader,river_life.bed,architecture]:
  surface.set_shader_parameter("relief_mode",mode)

func native_relief_mode(low=false):
 var args=OS.get_cmdline_user_args()
 if args.has("--safe-gpu"):return 0
 var compact=OS.has_feature("mobile") or args.has("--phone")
 return maxi(0,(1 if compact else 2)-int(low))

func terrain(progress=Callable()):
 walls=StaticBody3D.new()
 add_child(walls)
 await add_rolling_ground(progress)
 regional_boundary()
 var shore=ShaderMaterial.new()
 shore.shader=Finish.for_profile(preload("res://river_floor.gdshader"))
 river_life.bed=shore
 shore.set_shader_parameter("gravel",ground_shader.get_shader_parameter("gravel"))
 shore.set_shader_parameter("silt",water_mat.get_shader_parameter("currents"))
 shore.set_shader_parameter("gravel_depth",ground_shader.get_shader_parameter("gravel_depth"))
 set_relief_mode(native_relief_mode())
 for k in 2:
  var first_row=0
  for j in survey.rows.size()-1:
   # One colour draw per bank strip keeps the village seed stable.
   var clay=bank*rr(.975,1.025)
   for i in 4:
    var a=survey.section(k,j,i)
    var q=survey.section(k,j+1,i)
    var c=survey.section(k,j+1,i+1)
    var d=survey.section(k,j,i+1)
    if k==0:b.face(a,q,c,d,clay)
    else:b.face(a,d,c,q,clay)
   # A single bounds box used to submit the full 2 km bed at every bend.
   # Keep the exact survey triangles, including their shared edge rows.
   if survey.rows[j+1]-survey.rows[first_row]>=128. or j+2==survey.rows.size():
    var strip=b.flush(self)
    strip.name="RiverBed_%d_%d"%[k,first_row]
    strip.material_override=shore
    first_row=j+1
 # Same 3072 row intervals and 38 cross-channel intervals. A visible
 # bend no longer submits the other three quarters of a 170 m reach.
 for j in 48:water(CHANNEL_X,-1020.+(j+.5)*42.5,48.,42.5,-.225)
 var paving=Craft.new()
 for mid in SPANS:
  solid(CHANNEL_X,mid,DECK_HALF*2.,7.70,.39,DECK-.39)
  for dx in [-1.,1.]:
   var inner=Vector3(CHANNEL_X+dx*(DECK_HALF-.015),DECK+.003,mid)
   var outer=inner+R*dx*.65
   outer.y=tyre_height(outer.x,mid)+.003
   slope_piece(outer-Z*3.63,outer+Z*3.63,inner+Z*3.63,inner-Z*3.63)
   # Share the road material across the expansion joint. Stop the
   # concrete just below the wearing course so the two never flicker.
   var edge=Vector3(CHANNEL_X+dx*DECK_HALF,DECK+.013,mid)
   var lip=outer+UP*.01
   var side=Z*3.85*dx
   paving.face(edge-side,edge+side,lip+side,lip-side,tar)
  var center=Vector3(CHANNEL_X,DECK+.013,mid)
  var length0=R*DECK_HALF
  var width0=Z*3.85
  paving.face(center-length0-width0,center-length0+width0,center+length0+width0,center+length0-width0,tar)
  b.box(Vector3(CHANNEL_X,DECK-.213,mid),Vector3(DECK_HALF*2.,.354,7.70),Color("898371"))
  for side in [-1.,1.]:
   var z=mid+side*3.73
   solid(CHANNEL_X,z,DECK_HALF*2.-.03,.26,1.0,DECK)
   b.box(Vector3(CHANNEL_X,DECK+.94,z),Vector3(DECK_HALF*2.-.03,.15,.22),ivory)
   var bays=ceili(DECK_HALF*2./1.5)
   for j in bays+1:
    var x=CHANNEL_X+(DECK_HALF-.21)*(2.*j/bays-1.)
    b.box(Vector3(x,DECK+.49,z),Vector3(.19,1,.21),pale)
   for x in [CHANNEL_X-PIER_OFFSET,CHANNEL_X+PIER_OFFSET]:
    b.box(Vector3(x,.38,z-side*.53),Vector3(.84,3.6,1.08),Color("766552"))
    solid(x,z-side*.53,.84,1.08,3.6,-1.42)
 b.flush(self)
 paving.flush(self).material_override=ground_shader
 # Paddy bunds
 for z in [6.45,17.55]:
  for x in [8.8,16.5]:
   water(x,z,6.9,8.5,.011)
   var bank_faces=PackedVector3Array()
   var beds=preload("res://paddy_beds.gd")
   var index=(0 if z<10. else 2)+(0 if x<10. else 1)
   beds.bank(b,beds.VILLAGE_BEDS[index],bank_faces)
   col_mesh(bank_faces)
   b.flush(self).material_override=bund_shader
   # Paddy now owns the growing plants. Advance the original seeded
   # scenery sequence so old saves retain the same trees and props.
   for i in 15:
    for j in 19:
     for draw in (2 if z<10 and x<10 and j>=15 else 12):rng.randf()
 for x in [6.5,8.7,10.9]:
  for i in 24:
   var p=Vector3(rr(-.92,.92),0,rr(-.42,.42))
   for j in 4: b.face(p-R*.04,p+R*.04,p+Vector3(rr(-.15,.15),rr(.25,.45),rr(-.13,.13)),p,Color("b1db43"))
  var plant=b.flush(self,Vector3(x,.03,9.6))
  plant.visible=false
  plant.material_override=grass_shader
  sprout.append(plant)
 service_lines.network(self)

var service_lines=preload("res://local_power.gd").new()

func palm_model():
 preload("res://coconut_foliage.gd").build(b,rng,false)
 return b.flush(self)

func banyan():
 # Maintain the established sequence for placement of the river palms.
 for k in 296:rr()
 Woods.new().banyan(self)

func in_field(x,z):
 if x>4.7 and x<20.6 and z>1.5 and z<22.5:return true
 if absf(z)<49. or absf(z)>78.:return false
 return (x> -78.5 and x< -51.6 and z<0.) or (x> -50 and x< -24 and z>0.) or (x>9. and x<19.6 and z<64.)

func _reserved_ground(x,z,margin):
 # Keep the classrooms and maidan clear, plus the west market's approach,
 # customer apron and parking bay. Include the grass beyond each touchline.
 if x>=-51.-margin and x<=-7.+margin and z>=-80.-margin and z<=-30.+margin:return true
 if x>=-80.-margin and x<=-37.+margin and z>=4.8-margin and z<=11.5+margin:return true
 if x>=-40.-margin and x<=-38.+margin and z>=-7.-margin and z<=6.3+margin:return true
 return x>=-79.-margin and x<=-75.+margin and z>=-2.-margin and z<=6.+margin

func near_building(x,z,margin):
 return _reserved_ground(x,z,margin) or _near_house(x,z,margin)

func _near_house(x,z,margin):
 for i in house_sites.size():
  var at=house_sites[i]
  var half=house_radii[i]
  if absf(x-at.x)<half.x+margin and absf(z-at.z)<half.y+margin:return true
 return false

# Include space to mount either motorcycle, roll out of a recovery slot,
# and walk beside the bicycle. Allow for the full spread of the planting.
static func _parking_verge(p:Vector3,margin:float):
 var point=Vector2(p.x,p.z)
 return Rect2(-8.52,9.84,5.17,3.43).grow(margin).has_point(point) or Rect2(-5.17,5.9,1.96,9.68).grow(margin).has_point(point)

static func _garden_patch(patches:Dictionary,p:Vector3):
 var cell=Vector2i(floori(p.x/GARDEN_CELL),floori(p.z/GARDEN_CELL))
 if not patches.has(cell):patches[cell]=Craft.new()
 return patches[cell]

func _finish_garden(patches:Dictionary,shader):
 for patch in patches.values():
  if patch.vertices.is_empty():continue
  var plant=patch.flush(self)
  plant.material_override=shader
  plant.extra_cull_margin=.6
 patches.clear()

func trees():
 if not arbor_shader:arbor_shader=Woods.wind(gust_tile)
 var templates=[]
 for i in 5:
  var tree=palm_model()
  templates.append(tree.mesh)
  tree.queue_free()
 for i in 132:
  var x=rr(-53,71)
  var z=rr(-68,65)
  if absf(z)>42 and absf(x-28.75-reach_offset(z))<12:continue
  if abs(x-road(z))<5 or (x>20 and x<37) or abs(z+11)<4: continue
  if x>-18 and x<52 and abs(z)<44: continue
  if x>37 and abs(z+22)<10 and x<56: continue
  add_palm(templates,x,z)
 for q in [[-5,13],[-5,-2],[-16,11],[-13,17],[-6,31],[-17,-5],[-17,-24],[-6,-26],[5,25],[13,27],[18,24],[19.25,-1],[16.1,-6.4],[3.9,-29.],[17,-24],[11,-34],[42.4,7],[41.1,19],[42.9,-4],[41.5,-18],[50,-17],[52,-27],[46,28],[7,37],[17,33],[-22,22],[-22,4],[-6,42]]:
  add_palm(templates,q[0],q[1])
 # Small palm stands behind the tiled roofs, away from the field crossing.
 var before_palms=rng.state
 for spot in [[-18,30],[-16,33],[-19,36],[-18,39],[7,28],[10,30],[14,29],[16,26],[18,30],[18,-31],[14,-32],[15,-28],[10,-30],[-18,-30],[-19,-34],[57,7],[60,10],[58,15],[56,18]]:
  add_palm(templates,spot[0],spot[1])
 rng.state=before_palms
 var patches={}
 for i in 620:
  var p=Vector3(rr(-35,58),0,rr(-48,46))
  if abs(p.x)<4.85 or abs(p.z+11)<4 or (p.x>4 and p.x<37 and p.z<24 and p.z>-9) or (p.x>21 and p.x<36):continue
  if abs(p.x-road(p.z))<4.7:continue
  if p.x<0 and min(abs(p.z-5),abs(p.z-23),abs(p.z+36))<3:continue
  if p.x>39 and p.z<-10 and p.z>-30:continue
  if absf(p.x-28.75-reach_offset(p.z))<8.8 or _near_house(p.x,p.z,1.3):continue
  if in_field(p.x,p.z) or bank_clearance(p.x,p.z,.25,.25)<.2:
   for k in (54 if i%7==0 else 32):rr()
   continue
  if _reserved_ground(p.x,p.z,1.3) or preload("res://plots16.gd").on_lane(p.x,p.z,1.4) or _parking_verge(p,.65):
   # Consume the eight grass blades and optional seven flowers as before.
   for k in (53 if i%7==0 else 32):rr()
   continue
  p.y=height_at(p.x,p.z)
  var patch=_garden_patch(patches,p)
  for j in 8:
   var off=Vector3(rr(-.28,.28),rr(.17,.6),rr(-.28,.28))
   Woods.grass(patch,p-UP*.028,off,leaf*rr(.64,1.3))
  if i%7==0:
   ixora_sites.append(p)
   # Preserve the former seven 3D offsets in the seeded village sequence.
   for k in 21:rr()
 _finish_garden(patches,grass_shader)
 banyan()

func add_palm(templates,x,z):
 if road_distance(x,z)<4.45 or in_turnout(x,z) or _near_house(x,z,1.9):return
 var mesh=templates[rng.randi_range(0,templates.size()-1)]
 var turn=rr(-PI,PI)
 # Reject the newer sites after both draws so trees elsewhere keep their seed.
 if _reserved_ground(x,z,1.9) or preload("res://plots16.gd").on_lane(x,z,1.5):return
 if in_field(x,z) or bank_clearance(x,z,.3,.3)<.48:return
 for site in VILLAGE_PLAN:
  var local=(Vector2(x,z)-Vector2(site[0],site[1])).rotated(site[2]*PI*.5)
  if local.y>3. and local.y<10. and absf(local.x)<1.75:return
 var p=Vector3(x,height_at(x,z),z)
 var cell=Vector2i(roundi(x/PALM_CELL),roundi(z/PALM_CELL))
 if not palm_cells.has(cell):palm_cells[cell]={}
 if not palm_cells[cell].has(mesh):palm_cells[cell][mesh]=[]
 palm_cells[cell][mesh].append(Transform3D(Basis(UP,turn),p-Vector3(cell.x*PALM_CELL,0,cell.y*PALM_CELL)))
 var bounds=mesh.get_aabb()
 air_crowns.append(Vector4(p.x,p.y+bounds.end.y-1.35,p.z,maxf(2.5,bounds.size.x*.48)))
 solid(x,z,.56,.56,4,p.y)

func finish_palms():
 for cell in palm_cells:
  for mesh in palm_cells[cell]:
   var instances=palm_cells[cell][mesh]
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=mesh
   mm.instance_count=instances.size()
   for i in instances.size():mm.set_instance_transform(i,instances[i])
   var stand=MultiMeshInstance3D.new()
   stand.multimesh=mm
   stand.material_override=arbor_shader
   stand.extra_cull_margin=.7
   stand.position=Vector3(cell.x*PALM_CELL,0,cell.y*PALM_CELL)
   stand.visibility_range_end=112.
   stand.visibility_range_end_margin=6.
   add_child(stand)
 palm_cells.clear()

func house(x,z,ang,paint,kind=""):
 var center=Vector3(x,building_y(x,z),z)
 var turn=Basis(UP,ang)
 var sideways=abs(turn.z.x)>.5
 var home=kind=="HOME"
 var shell_start=b.vertices.size()
 house_sites.append(center)
 house_radii.append(plot_radius(sideways))
 collide_top(center,turn,8.92,6.8)
 if kind=="POST OFFICE":post_steps=center+turn.z*3.4
 # Closed sides stop a capsule from entering beneath the raised floor.
 solid(x,z,6.79 if sideways else 8.89,8.89 if sideways else 6.79,1.314,center.y-1.)
 if kind in ["SCHOOL","POST OFFICE","STORES","CHAYA"]:
  public_room(center,turn,Color("d6c797") if kind=="CHAYA" else paint,kind)
 elif home:
  home_windows.build(self,Transform3D(turn,center),paint)
  for dz in [-2.48,2.48]:
   solid(x+1.5,z-dz,.22,3.46,3.05)
  for dx in [-4.1,4.1]:
   solid(x-.8,z-dx,4.7,.21,3.05)
  solid(x-3.05,z,.23,8.3,3.05)
  Finish.wash(b,Vector3(0,2.67,1.5),Vector3(1.6,.71,.23),paint)
  solid(x+1.5,z,.23,1.54,.71,2.31)
  const Rooms=preload("res://house_rooms.gd")
  var sill=Vector3(0.,Rooms.SILL,1.51)
  Rooms.jamb(b,sill,0.)
  door_pivot=Node3D.new()
  add_child(door_pivot)
  door_pivot.position=center+turn*(sill-R*Rooms.WIDTH*.5)
  var plank=Craft.new()
  var shades=[]
  # Keep the six original timber shades in the village random sequence.
  for i in 6:shades.append(rr(.88,1.12))
  Rooms.carve_door(plank,true,shades)
  var panel=plank.flush(door_pivot)
  panel.material_override=architecture
  panel.basis=turn
  solid(x+sill.z,z,.12,Rooms.WIDTH,1.98,sill.y)
  door_block=walls.get_child(-1)
 else:
  preload("res://house_rooms.gd").shell(self,Transform3D(turn,center),paint)
 PorchShade.walls(b,shell_start,.34,2.89)
 var posts=[-4.15,-1.74,1.74,4.15]
 var bases=posts.duplicate()
 if kind in ["CHAYA","STORES"]:bases.erase(-1.74)
 var deck_start=b.vertices.size()
 PorchShade.slab(b,Vector3(0,-.26,0),Vector3(8.9,1.2,6.8),Color("803d2e") if kind=="CHAYA" else Color("984e35"),bases,3.,1.60)
 for i in 3:
  PorchShade.step_box(b,Vector3(0,.052*(3-i),3.53+verandas.RUN*i),Vector3(2.13,.106*(3-i),.38),Color("997259"))
 Finish.mark(b,deck_start,Finish.OXIDE)
 var frame_start=b.vertices.size()
 # timber rafters and detailed veranda
 for i in 17:b.box(Vector3(i*.55-4.4,2.897,2.8),Vector3(.105,.15,2.39),wood)
 for i in 11:b.box(Vector3(0,2.968,-3.55+i*.7),Vector3(9.48,.12,.12),wood)
 Finish.mark(b,frame_start,Finish.RAIL)
 for dx in posts:
  frame_start=b.vertices.size()
  var inset=dx not in bases
  b.rod(Vector3(dx,1.2 if inset else .3,3),Vector3(dx,3,3),.106,wood,.09)
  Finish.mark(b,frame_start,Finish.TEAK,0.,false)
  if not inset:
   var base_start=b.vertices.size()
   b.box(Vector3(dx,.51,3),Vector3(.33,.38,.33),ivory)
   Finish.mark(b,base_start,Finish.PLINTH,.34)
  b.box(Vector3(dx,2.73,3),Vector3(.36,.21,.32),wood)
  var foot=center+turn*Vector3(dx,0,3)
  solid(foot.x,foot.z,.33,.33,3,foot.y)
 preload("res://porch_trim.gd").local_house(b,kind,paint,wood)
 for dx in ([-2.85,2.85] if kind in ["SCHOOL","POST OFFICE"] else []):
  b.box(Vector3(dx,1.74,1.61),Vector3(1.5,1.27,.12),dark)
  for k in 7:b.box(Vector3(dx-.6+k*.2,1.74,1.7),Vector3(.09,1.2,.12),wood)
  b.box(Vector3(dx,1.06,1.74),Vector3(1.72,.09,.32),wood)
 for side in ([] if kind in ["","HOME"] else [-1,1]):
  if kind=="CHAYA" and side==-1:continue
  for zz in [-1.95,.21]:
   b.box(Vector3(4.22*side,1.78,zz),Vector3(.13,1.25,1.5),dark)
   for k in 6:b.box(Vector3(4.31*side,1.8,zz-.55+k*.22),Vector3(.1,1.2,.09),wood)
 # The eave sits above the timber soffit. Retain the old 4.93 m ridge.
 Finish.board(b,UP*3,Vector3(9.6,.22,7.8),wood)
 var fired=tile.lerp(Color("7a3826"),.5+.49*sin(x*.79+z*2.24))
 preload("res://tiled_roof.gd").hip(b,UP*3.145,5.,4.1,2.5,1.785,fired)
 # The former roof drew two tint samples for each of 49 ribs on both
 # slopes. Do not shift the game's seeded gardens or shop inventories.
 for i in 196:rr(0.,1.)

 if kind!="" and not home:
  if kind not in ["CHAYA","POST OFFICE"]:
   b.box(Vector3(0,2.61,3.18),Vector3(3.38,.61,.18),teal*.57)
   b.box(Vector3(0,2.91,3.29),Vector3(3.43,.043,.03),brass)
   if kind=="SCHOOL":
    text3(self,center+turn*Vector3(0,2.692,3.29),kind,.0066,ang)
    text3(self,center+turn*Vector3(0,2.435,3.29),"SCHOOL   OFFICE",.00296,ang,Color("e9bc6c"))
   else:text3(self,center+turn*Vector3(0,2.59,3.29),kind,.0078,ang)
  var lamp=OmniLight3D.new()
  lamp.light_color=Color("ffab4f")
  lamp.light_energy=.25
  lamp.omni_range=6
  add_child(lamp)
  lamp.position=center+turn*Vector3(0,2.23,2.92)
  bulbs.append(lamp)
  if kind in ["SCHOOL","POST OFFICE","CHAYA","STORES"]:rooms.back().porch_lamp=lamp
 if kind=="STORES":
  b.box(Vector3(-1.85,1.29,1.82),Vector3(3.53,1.96,.32),dark)
  for y in [.72,1.27,1.82]:
   b.box(Vector3(-1.9,y,2),Vector3(3.1,.085,.49),earth)
   for i in 9:
    b.rod(Vector3(-3+i*.32,y,2.04),Vector3(-3+i*.32,y+rr(.24,.44),2.04),.09,[brass,red,ivory,teal,leaf][i%5])
  b.box(Vector3(-1.57,.68,3.16),Vector3(4.47,1,.57),wood)
  b.box(Vector3(-1.57,1.15,3.16),Vector3(4.53,.1,.77),earth)
  var goods=Craft.new()
  for j in 6:
   var a=Vector3(-2.7+j*.41,1.2,3.11)
   goods.rod(a,a+UP*.49,.165,Color("cba45e"))
   goods.rod(a+UP*.49,a+UP*.54,.18,pale)
  var kettle_x=.34
  goods.rod(Vector3(kettle_x,1.19,3.3),Vector3(kettle_x,1.56,3.3),.21,pale,.185)
  goods.rod(Vector3(kettle_x,1.32,3.3),Vector3(kettle_x+.3,1.55,3.3),.07,pale,.046)
  rooms.back().produce=goods.flush(self,center,ang)
  rooms.back().produce.material_override=plaster
  rooms.back().produce.visibility_range_end=101.
  var fruit=preload("res://refreshments.gd").new().bunch(rooms.back().produce)
  fruit.position=Vector3(-3.42,2.56,3.14)
  b.rod(fruit.position,Vector3(-3.42,2.89,3.14),.009,earth)
  var cabinet=center+turn*Vector3(-1.85,0,1.92)
  solid(cabinet.x,cabinet.z,.68 if sideways else 3.53,3.53 if sideways else .68,2.34,center.y)
  var cp=center+turn*Vector3(-1.57,0,3.16)
  solid(cp.x,cp.z,.77 if sideways else 4.54,4.54 if sideways else .77,1.20,center.y)
 if kind=="CHAYA" or kind=="STORES":
  var steps=center+turn*Vector3(2.81,0,0)
  collide_top(steps,turn,1.86,6.8)
  for k in 3:PorchShade.step_box(b,Vector3(2.81,.052*(3-k),3.53+verandas.RUN*k),Vector3(1.86,.106*(3-k),.38),Color("ad8966"))
 for horizontal in [-4.57,4.57]:
  for k in 10:
   var dr=Vector3(horizontal,2.91,-3.56+.75*k)
   b.box(dr,Vector3(.34,.125,.075),wood)
 var building=b.flush(self,center,ang)
 building.material_override=architecture
 building.visibility_range_end=103.

func village():
 var finishes=[ivory,Color("bc8460"),teal,Color("db974d"),Color("d4ad6f"),Color("d09155")]
 for q in VILLAGE_PLAN:
  house(q[0],q[1],q[2]*PI/2,finishes[q[3]],q[4] if q.size()>4 else "")
 # Village stop posts. The service adds the matching painted boards on both kerbs.
 for id in Platforms.BENCHES.size():
  var near_stop=Platforms.pole(self,id)
  b.rod(near_stop,near_stop+UP*2.63,.055,wood)
  var seat=Platforms.bench(self,id)
  # Slatted timber on limewashed supports. Keep the back within the
  # original seat footprint and leave the road-facing edge clear to stand.
  for n in 3:
   b.box(seat+UP*.53+R*(n-1)*.152,Vector3(.144,.08,2.6),Color("905538")*(1.-n*.07))
  for h in [.77,.95]:
   b.box(seat+UP*h-R*.18,Vector3(.046,.135,2.6),wood)
  for off in [-1,1]:
   var foot=height_at(seat.x,seat.z+off)-seat.y-.06
   b.box(seat+Vector3(0,(.49+foot)*.5,off),Vector3(.41,.49-foot,.15),Color("cbb891"))
   b.box(seat+Vector3(0,.44,off),Vector3(.43,.10,.18),red)
   b.box(seat+Vector3(-.22,.74,off),Vector3(.04,.58,.07),dark)
  solid(seat.x,seat.z,.48,2.6,.55,seat.y)
 # Shared deck geometry and physics at each village landing.
 for port in PORTS:
  var side=port[1]
  var z=port[0]
  var x=bank_at(z,side)
  var s=1. if side else -1.
  solid(x+.12*s,z,2.88,2.55,.22,-.1)
  for i in 12:
   b.box(Vector3(x+(-1.20+i*.24)*s,.03,z),Vector3(.237,.18,2.55),wood*rr(.86,1.18))
  # Short overhang between the posts leaves a reachable gap to the gunwale.
  b.box(Vector3(x+1.795*s,.03,z),Vector3(.47,.18,2.25),wood*.89)
  var foot=Vector3(x-1.8*s,0,z)
  var ramp=Vector3(x-1.32*s,.12,z)
  slope_piece(foot-Z*1.275,ramp-Z*1.275,ramp+Z*1.275,foot+Z*1.275)
  b.face(foot-Z*1.275,ramp-Z*1.275,ramp+Z*1.275,foot+Z*1.275,wood)
  for dz in [-1.22,1.22]:
   solid(x+s*.69,z+dz,1.78,.12,.82,-.21)
   for dx in [-.87,1.43]:
    var at=Vector3(x+s*dx,0,z+dz)
    b.rod(at-UP,at+UP*.65,.094,wood)
    solid(at.x,at.z,.17,.17,.65)
   b.rod(Vector3(x-.03*s,.51,z+dz),Vector3(x+1.44*s,.51,z+dz),.028,earth)
  solid(x+s*1.58,z,.09,2.56,.76,-.14)
  if port[2]!="Kadavu":
   b.box(Vector3(x,.95,z+1.19),Vector3(1.52,.4,.09),teal)
   text3(self,Vector3(x,.96,z+1.14),port[2],.0043,PI)
   text3(self,Vector3(x,.96,z+1.24),port[2],.0043)
 b.rod(Vector3(20,0,10.7),Vector3(20.5,2.3,10.9),.04,earth,.013)
 b.box(Vector3(19.91,.76,10.68),Vector3(1.12,.41,.08),teal*.6)
 text3(self,Vector3(19.91,.76,10.74),"Kadavu",.0045)
 b.flush(self)

func build_world(progress=Callable()):
 arbor_shader=Woods.wind(gust_tile)
 rng.seed=19840614
 environment()
 grade()
 await terrain(progress)
 if progress.is_valid():await progress.call("Building the riverside",.23)
 village()
 trees()
 river_country()
 finish_palms()
 if progress.is_valid():await progress.call("Planting the groves",.32)
 preload("res://scenery.gd").new().build(self)
 Woods.new().orchard(self)


func _plant_ixora():
 # The former planting in the Chetak's bay belongs between the banana
 # stands, clear of the east-west footpath and the home compound.
 ixora_sites.append(Vector3(-8.95,height_at(-8.95,13.88),13.88))
 # Compound walls, gateposts and wells are placed after trees().
 for i in range(ixora_sites.size()-1,-1,-1):
  var p=ixora_sites[i]
  for obj in plot_blockers:
   var half=obj.shape.size*.5
   if absf(p.x-obj.position.x)<half.x+.68 and absf(p.z-obj.position.z)<half.z+.68:
    ixora_sites.remove_at(i)
    break
 Verge.ixora(self,ixora_sites)

func gardens():
 _plant_ixora()
 var patches={}
 # Banana leaves with folded midribs and natural splits.
 # Both front plants belong behind the two-wheeler bay. Clearing the tea
 # shop alone used to shift their trunks into the Chetak and its reset slot.
 # Leave walking room alongside the red lanes and the ferry path.
 for pt in [[-10.15,14.3],[-10.25,12.55],[-12,13],[-7.1,14.1],[-6.4,-1.2],[-8,-.2],[5.2,-1.1],[16.2,-6],[17.4,-5.3],[20.1,26.2],[11,26.1],[16,28.2],[41.55,4],[41.55,6.3],[51,-23],[6,-24],[4.8,-30.1],[-7,-30],[-7,29],[-8.6,29.4],[-18.3,-2],[-17,-4],[-19,12],[-17,20],[41,24],[41.35,25.6]]:
  # A 2.27 m frond can sweep another half metre with the midrib
  # offset, split tips and wind. Keep the full canopy out of every room.
  var base=Vector3(pt[0],0.,pt[1])
  for site in house_sites.size():
   var q=house_sites[site]
   var d=Vector2(base.x-q.x,base.z-q.z)
   var gap=d.abs()-house_radii[site]
   if gap.x<3.05 and gap.y<3.05:
    if gap.x>gap.y:base.x+=signf(d.x)*(3.05-gap.x)
    else:base.z+=signf(d.y)*(3.05-gap.y)
  base.y=height_at(base.x,base.z)
  var crown=base+Vector3(rr(-.2,.2),rr(1.68,2.81),rr(-.13,.13))
  preload("res://banana_foliage.gd").grow(_garden_patch(patches,base),base,crown,rng,false,_parking_verge(base,2.6))
  plantains.add(crown,rr()*TAU)
 plantains.setup(self)
 _finish_garden(patches,arbor_shader if arbor_shader else grass_shader)
 for i in 440:
  var x=rr(4.17,5.03)*(1 if rr()>.5 else -1)
  var z=rr(-40,39)
  if abs(z+11)<4.1 or abs(z-5)<3.8 or abs(z-23)<2.7 or abs(z+36)<2.5 or abs(z-12)<1.6 or abs(z-1)<1.3:continue
  var p=Vector3(x+road(z),height_at(x+road(z),z),z)
  # Keep the full reach of the swaying shrub off the seat and paper.
  # Still consume grass random draws to preserve the village seed.
  var seat_gap=(Vector2(p.x,p.z)-Vector2(-4.91,-.2)).abs()-Vector2(.26,1.355)
  var keep_clear=maxf(seat_gap.x,seat_gap.y)<.75 or _parking_verge(p,.65) or preload("res://plots16.gd").on_lane(p.x,p.z,1.4)
  var patch=_garden_patch(patches,p) if not keep_clear else null
  if not keep_clear and i%5==0 and not near_building(p.x,p.z,.65) and not in_field(p.x,p.z):
   Verge.patch(patch,p,i)
  for j in 8:
   var tip=p+Vector3(rr(-.2,.2),rr(.1,.51),rr(-.2,.2))
   var tint=leaf*rr(.56,1.28)
   if not keep_clear:Woods.grass(patch,p-UP*.018,tip-p,tint)
 _finish_garden(patches,grass_shader)
 for i in 64:
  var inset=rr(1.47,2.23)
  var z=rr(-40,40)
  var x=bank_at(z,i%2==1)+inset*(1. if i%2 else -1.)
  if abs(z-12)<4 or abs(z+11)<3:continue
  # One random draw per plant keeps the surrounding vegetation stable.
  var size=rr(.76,1.21)
  var center=Vector3(x,-.214,z)
  river_life.lily(b,center,.162*size,z)
  if i%3==0:
   river_life.lily(b,center+Z*.26+R*.12,.097*size,z+1.5)
  if i%6==0:
   Verge.flower(b,center+UP*.036,UP,.093,Color("ff99b0"))
 river_life.lilies.shader=preload("res://river_lilies.gdshader")
 bind_waves(river_life.lilies)
 var pads=b.flush(self)
 pads.name="WaterLilies"
 pads.material_override=river_life.lilies
 pads.extra_cull_margin=.07


var cafe_layout={}
var rooms=[]
var interiors={}
var postal_art=preload("res://postal_art.gd").new()
var office_slate=preload("res://chalk_board.gd").new()
func public_room(origin,turn,paint,kind):
 var shop=kind in ["STORES","CHAYA"]
 var door=2.81 if shop else 0.
 var side=absf(turn.z.x)>.5
 var loc=func(u,v):return origin+turn*Vector3(u,.37,v)
 var barrier=func(u,v,w,d,h):
  var at=origin+turn*Vector3(u,0,v)
  solid(at.x,at.z,d if side else w,w if side else d,h,origin.y)
 rooms.append({"center":origin,"rot":turn,"kind":kind,"entry":loc.call(door,1.5)})
 for s in [-1,1]:
  var start=door+s*.91
  var end=4.19*s
  if kind=="CHAYA" and s==-1:
   # A timber-framed serving window looks through to the front counter.
   Finish.wash(b,Vector3((start+end)*.5,.996,1.48),Vector3(absf(start-end),1.452,.18),paint)
   Finish.wash(b,Vector3((start+end)*.5,2.710,1.48),Vector3(absf(start-end),.60,.18),paint)
   for border in [[-4.19,-1.589],[1.235,start]]:
    Finish.wash(b,Vector3((border[0]+border[1])*.5,2.066,1.48),Vector3(border[1]-border[0],.688,.18),paint)
  else:
   Finish.wash(b,Vector3((start+end)*.5,1.64,1.48),Vector3(absf(start-end),2.74,.18),paint)
  barrier.call((start+end)*.5,1.48,absf(start-end),.18,3.1)
  if kind=="CHAYA" and s==-1:
   # An actual opening on the garden side. The bars keep this wall
   # impassable, while light and sight lines travel through the gaps.
   Finish.wash(b,Vector3(-4.12,.762,-.77),Vector3(.18,.984,4.68),paint)
   Finish.wash(b,Vector3(-4.12,2.71,-.77),Vector3(.18,.60,4.68),paint)
   for edge in [-1,1]:
    Finish.wash(b,Vector3(-4.12,1.832,-.77+edge*1.954),Vector3(.18,1.156,.772),paint)
  else:
   Finish.wash(b,Vector3(4.12*s,1.64,-.77),Vector3(.18,2.74,4.68),paint)
  barrier.call(4.12*s,-.77,.18,4.68,3.1)
  b.box(Vector3(door+s*.9,1.39,1.53),Vector3(.12,2.16,.28),wood)
  barrier.call(door+s*.9,1.53,.12,.28,2.47)
 Finish.wash(b,Vector3(door,2.64,1.48),Vector3(1.83,.71,.21),paint)
 b.box(Vector3(door,2.30,1.51),Vector3(1.94,.14,.31),wood)
 Finish.wash(b,Vector3(0,1.64,-3.01),Vector3(8.31,2.74,.22),paint)
 barrier.call(0,-3.01,8.31,.22,3.)
 var l=OmniLight3D.new()
 add_child(l)
 l.position=loc.call(0,-.86)+UP*1.98
 l.omni_range=6
 l.light_energy=1.6
 l.light_color=Color("ffdfa2")
 rooms.back().room_lamp=l
 for u in [-2.72,2.72]:
  b.rod(Vector3(u,2.97,-.81),Vector3(u,2.52,-.81),.018,dark)
  b.rod(Vector3(u,2.53,-.81),Vector3(u,2.36,-.81),.055,ivory,.17)
 if kind=="SCHOOL":
  _school_office(loc,barrier)
 elif kind=="POST OFFICE":
  postal_art.build(self,origin,turn,loc,barrier)
  # Preserve the village layout seed used after the original cubbies and letters.
  for i in 53:rr()
 elif kind=="CHAYA":
  cafe_layout=preload("res://shop_interior.gd").new().build(self,rooms.back())
  # Keep the garden and street seeds stable after replacing the old jars.
  for i in 27:rr()
 else:
  barrier.call(0,-2.61,7.56,.58,2.40)
  for i in 4:
   var y=.75+.43*i
   b.box(Vector3(0,y,-2.61),Vector3(7.56,.075,.58),wood)
   for j in 17:
    var p=Vector3(-3.48+.43*j,y,-2.58)
    b.rod(p,p+UP*.315,.144,[red,teal,ivory,brass][(j+i)%4],.118)
    b.rod(p+UP*.315,p+UP*.357,.126,dark)
  for i in [-2.7,.24]:
   b.box(Vector3(i,1.07,-.52),Vector3(1.66,.093,.98),earth)
   barrier.call(i,-.52,1.66,1.0,1.12)
   for s in [-.66,.66]:b.box(Vector3(i+s,.71,-.52),Vector3(.116,.72,.76),wood)
   for k in 19:
    var fruit=Vector3(i-.662+(k%7)*.221+rr(-.009,.009),1.214+rr(-.002,.001),-.809+floori(k/7.)*.286+rr(-.02,.02))
    b.egg(fruit,Vector3(.094,.1,.096),leaf if i<0 else Color("d67727"),9,6)
  interiors["Fruit"]=loc.call(.94,-.51)
  interiors["Groceries"]=loc.call(-2.12,-.51)


func river_country():
 var palms=[]
 for i in 4:
  var tree=palm_model()
  palms.append(tree.mesh)
  tree.queue_free()
 for sign_z in [-1.,1.]:
  for i in 74:
   var z=sign_z*rr(47,174)
   var side=i%2==0
   var near=false
   for port in PORTS:
    if absf(z-port[0])<4.:near=true
   if near:continue
   var x=bank_at(z,side)+(-1. if side else 1.)*rr(2.3,12.)
   if road_distance(x,z)<5.7 or in_turnout(x,z) or near_building(x,z,2.1):continue
   add_palm(palms,x,z)
   for j in 3:
    var root=Vector3(x+rr(-1.,1.),0,z+rr(-1.5,1.5))
    root.y=height_at(root.x,root.z)
    var size=Vector3(rr(.34,.98),rr(.35,1.05),.69)
    var shade=green*rr(.7,1.15)
    if not in_field(root.x,root.z):
     var first=b.vertices.size()
     Woods.lobe(b,root+UP*.19*size.y,size,shade,x+z,7,4)
     var dir=Woods.ray(x+z)
     Woods.spray(b,root+dir*size*.57+UP*size.y*.59,x+z,.34,shade)
     Woods.low_plant(b,first,root.y,maxf(.28,size.y))
  # Keep the distant channel markers and landings out of the local shrubs'
  # bounds so the camera can cull them independently in both directions.
  if not b.vertices.is_empty():
   var shrubs=b.flush(self)
   shrubs.name="RiverShrubs_%d"%int(sign_z)
   shrubs.material_override=arbor_shader
  var end=sign_z*(CHANNEL_LIMIT+1.)
  var l=bank_at(end,true)
  var r=bank_at(end,false)
  b.rod(Vector3(l,.06,end),Vector3(r,.06,end),.046,wood)
  for i in 19:
   var at=Vector3(lerpf(l,r,i/18.),-.09,end)
   b.egg(at,Vector3(.18,.24,.18),brass if i%2 else red,9,5)
   if i in [2,16]:
    b.rod(at-UP,at+UP*1.34,.079,wood)
    b.box(at+UP*1.34,Vector3(2.35,.49,.12),red)
    text3(self,at+UP*1.34-Z*sign_z*.07,"TURN BACK",.0054,PI if sign_z>0 else 0.)
  b.flush(self).name="RiverLimit_%d"%int(sign_z)
 for port in PORTS:
  if absf(port[0])<70:continue
  var x=bank_at(port[0],port[1])+(-4.9 if port[1] else 4.9)
  var z=port[0]
  for s in [-1,1]:
   for j in [-1,1]:
    b.rod(Vector3(x+s*1.8,-.28,z+j*1.6),Vector3(x+s*1.8,2.34,z+j*1.6),.088,wood)
    solid(x+s*1.8,z+j*1.6,.16,.16,2.4)
   b.face(Vector3(x+s*2.25,2.22,z-2),Vector3(x+s*2.25,2.22,z+2),Vector3(x,3.16,z+2),Vector3(x,3.16,z-2),tile)
  for k in 4:
   var p=Vector3(x+.44*k-.66,.03,z+.73)
   b.rod(p,p+UP*.41,.182,earth,.23,12)
   b.ring(p+UP*.4,R,Z,.23,.029,wood)
  b.flush(self).name="RiverShelter_%d"%int(z)


# The public counter serves parents, visitors and the postman. Its
# central aisle still leads to the chalk challenge on the back wall.
func _school_office(loc,barrier):
 var enamel=Color("25544e")
 var paper=Color("f8e9c0")
 var covers=[Color("9a4834"),enamel,Color("c79c5d"),Color("536678")]
 b.box(Vector3(0,1.794,-2.846),Vector3(2.845,1.258,.095),wood)
 b.box(Vector3(0,1.794,-2.783),Vector3(2.732,1.151,.049),office_slate.BLACK)
 b.box(Vector3(0,1.178,-2.71),Vector3(2.887,.055,.237),wood)
 b.box(Vector3(.891,1.227,-2.72),Vector3(.211,.043,.082),earth)
 office_slate.mount(self,loc.call(0,-2.743)+UP*1.424,PI/2,Vector2(2.71,1.13),"School office")
 office_slate.lesson("Problem of the day\n7 × 8 = ?")
 interiors["Blackboard"]=loc.call(0,-2.56)

 # Wooden desk with pedestal drawers, a ruled attendance ledger,
 # two tied files, an inkpot, a rubber stamp and the day's post.
 var p=Vector3(-2.424,1.074,-.522)
 b.box(p,Vector3(2.287,.094,1.01),wood)
 b.box(p-UP*.356,Vector3(2.15,.461,.068),wood*.82)
 for s in [-1.,1.]:
  var box=p+R*.82*s-UP*.393
  b.box(box,Vector3(.526,.686,.872),dark)
  for y in [-.2,0.,.2]:
   var panel=box+Z*.449+UP*y
   b.box(panel,Vector3(.45,.176,.032),wood)
   b.box(panel+Z*.033,Vector3(.146,.035,.043),brass)
 barrier.call(p.x,p.z,2.27,1.,1.116)
 interiors["Desk"]=loc.call(p.x,.373)
 var book=p+UP*.069
 b.box(book,Vector3(.59,.041,.416),covers[0])
 b.box(book+UP*.023,Vector3(.565,.017,.393),paper)
 b.box(book+UP*.033,Vector3(.011,.003,.393),earth)
 for j in range(-3,4):
  b.box(book+UP*.034+Z*.05*j,Vector3(.524,.003,.004),Color("8d9f90"))
 for k in 3:
  var file=p+Vector3(-.786,.084+k*.071,-.147)
  b.box(file,Vector3(.458,.063,.331),paper)
  b.box(file+UP*.032,Vector3(.475,.011,.344),covers[k])
  b.box(file+UP*.007,Vector3(.014,.08,.358),ivory*.84)
 b.box(p+Vector3(.43,.052,.284),Vector3(.287,.01,.147),paper,Basis(UP,.16))
 b.box(p+Vector3(.534,.059,.309),Vector3(.044,.005,.036),enamel)
 var stamp=p+Vector3(.754,.061,-.046)
 b.box(stamp,Vector3(.129,.027,.082),dark)
 b.rod(stamp,stamp+UP*.112,.024,wood,.036)
 b.rod(stamp+R*.207,stamp+R*.207+UP*.108,.06,Color("243044"),.05)
 b.rod(stamp+R*.207+UP*.07,stamp+R*.256+UP*.286,.008,brass)
 var chair=Vector3(p.x,.804,-1.467)
 b.box(chair,Vector3(.63,.091,.566),wood)
 b.box(chair+UP*.393-Z*.258,Vector3(.63,.763,.073),wood)
 for s in [-1.,1.]:
  for end in [-1.,1.]:b.box(chair+Vector3(.239*s,-.239,.218*end),Vector3(.066,.452,.061),dark)
 barrier.call(chair.x,chair.z,.623,.561,1.562)

 # Records stay on the shaded wall, away from the entrance. Visitors
 # sit across the aisle, leaving the light switch and doorway clear.
 for s in [-1.,1.]:
  var base=Vector3(s*2.752,.34,-2.585)
  b.box(base+UP*.817-Z*.257,Vector3(2.024,1.631,.075),dark)
  for end in [-1.,1.]:b.box(base+UP*.817+R*.985*end,Vector3(.065,1.631,.558),wood)
  for row in 5:
   var shelf=base+UP*(.051+row*.393)
   b.box(shelf,Vector3(2.05,.059,.577),wood)
   if row==4:continue
   for j in 10:
    var folder=shelf+Vector3(-.807+j*.177,.184,.069)
    b.box(folder,Vector3(.154,.301,.358),covers[(row*3+j)%4])
    b.box(folder+Z*.18,Vector3(.108,.057,.008),paper)
  barrier.call(base.x,base.z,2.048,.57,2.)
 for z in [.709,-1.443]:
  var bench=Vector3(2.64,.783,z)
  b.box(bench,Vector3(2.103,.096,.448),wood)
  for s in [-1.,1.]:
   b.box(bench+R*.886*s-UP*.226,Vector3(.118,.442,.391),dark)
  barrier.call(bench.x,z,2.1,.445,.831)
