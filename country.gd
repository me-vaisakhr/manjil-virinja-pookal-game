extends Node3D
const VECUP=Vector3.UP
var grass_shader:ShaderMaterial
var ground_shader:ShaderMaterial
var plaster:ShaderMaterial
var floor_forms:StaticBody3D
var floodbeds=[]
var door_pivot:Node3D
var door_block:CollisionShape3D
var lit_lamp:OmniLight3D
var hearth:OmniLight3D
var stream_time=0.0
var house_sites=[]
var house_radii=[]
var fields_wet=.04

# The map, traffic paths, road paint and tyre grip sample these same roads.
const REGION_X=900.
const REGION_Z=960.
const CHANNEL_LIMIT=950.
const DECK=2.55
const SPANS=[-765.,-365.,-11.,364.,748.]
const SPINES=[-720.,-355.,0.,340.,706.]
const PORTS=[[12.,true,"Kadavu"],[12.,false,"East bank"],[-31.,false,"Post road"],[35.,true,"Paddy bend"],[-101.,true,"North grove"],[112.,false,"Ferry camp"],[-344.,false,"North crossing"],[-742.,true,"Hill ferry"],[344.,true,"Paddy ferry"],[729.,false,"South crossing"]]
var districts=[]
var survey
func in_region(x,z,margin=0.):
 return absf(x)<=REGION_X-margin and absf(z)<=REGION_Z-margin

func road(z:float)->float:
 var d=absf(z)
 var village=.54*sin((z-3.)*.142)+.18*sin(z*.226)+smoothstep(20.,32.,d)*1.45*sin(.09*z)
 return village*(1.-smoothstep(30.,48.,d))+smoothstep(78.,313.,d)*(-43.+27.*sin(z*.0082)+13.*cos(z*.017))
func path_z(x:float)->float:
 var d=absf(x)
 var village=sin((x-3.)*.25)*.27*(1.-smoothstep(10.,19.,x))*(1.-smoothstep(24.,44.,-x))
 return -11.+village+smoothstep(99.,250.,d)*(29.*sin(x*.0127)+10.*cos(.024*x))
func road_x(i:int,z:float)->float:
 if i==2:return road(z)
 return SPINES[i]+39.*sin(z*.0092+2.46*i)+12.*sin(z*.0205+i*3.3)+6.*sin(z*.031+1.21*i)
func road_z(i:int,x:float)->float:
 if i==2:return path_z(x)
 var bends=41.*sin(x*.0097+1.52*i)+16.*cos(x*.017+4.9*i)+5.*sin(.032*x+i)
 return SPANS[i]+smoothstep(58.,214.,absf(x-28.75))*bends

func junction(i:int,j:int)->Vector2:
 var at=Vector2(SPINES[i],SPANS[j])
 for k in 24:at=Vector2(road_x(i,at.y),road_z(j,at.x))
 return at

func road_distance(x:float,z:float)->float:
 var d=minf(absf(x-road(z)),absf(z-path_z(x)))
 for i in [0,1,3,4]:
  if absf(x-SPINES[i])<d+60.:d=minf(d,absf(x-road_x(i,z)))
  if absf(z-SPANS[i])<d+64.:d=minf(d,absf(z-road_z(i,x)))
 return d

func closest_span(z:float)->float:
 return SPANS[clampi(roundi(z/378.)+2,0,4)]
func crossing_at(x:float,z:float)->bool:
 return x>=20.925 and x<=36.575 and absf(z-closest_span(z))<3.85
func deck_at(x:float,z:float):
 return DECK if crossing_at(x,z) else null
func tyre_height(x:float,z:float)->float:
 if crossing_at(x,z):return DECK
 return survey.at(x,z) if survey else height_at(x,z)

# Depth below a bridge is deliberately independent of the deck surface.
# Use tyre_height for a vehicle travelling over the bridge.
func river_bed(x:float,z:float)->float:
 if survey:return survey.at(x,z)
 return height_at(x,z)

func river_depth(x:float,z:float)->float:
 if x< -7. or x>65. or absf(z)>REGION_Z+4. or not survey:return 0.
 return maxf(0.,survey.SEA-survey.at(x,z,true))

func reach_offset(z:float)->float:
 for port in PORTS:
  if absf(z-port[0])<9.:
   return lerpf(_bend(port[0]),_bend(z),smoothstep(3.5,9.,absf(z-port[0])))
 return _bend(z)
func _bend(z:float)->float:
 var d=absf(z)
 var bend=smoothstep(41.,70.,d)*(8.*sin(z*.052)+3.*cos(z*.119))
 var sweep=17.*sin(z*.018)+7.*cos(z*.034)
 return lerpf(bend,sweep,smoothstep(145.,230.,d))*smoothstep(12.,94.,absf(z-closest_span(z)))
func bank_at(z:float,left:bool)->float:
 var taper=smoothstep(5.,11.,absf(z-closest_span(z)))*smoothstep(3.,9.,absf(z-12.))
 for port in PORTS:
  if port[1]==left:taper*=smoothstep(2.,5.,absf(port[0]-z))
 var u=taper*(.74*sin(z*.34)+.38*sin(z*.88)+sin(z*.146)*1.25)
 if left:return 21.5+reach_offset(z)+u*smoothstep(0.,9.,absf(z-11.))*.63
 return 36.+reach_offset(z)+u*.92
# Shared by grading, scenery and traversal. Columns are X, Z, facing in
# quarter turns, wall finish and (optionally) the public room at that site.
const VILLAGE_PLAN=[
 [-9,5,1,2,"CHAYA"],[-11,23,1,3,"HOME"],[-11,-36,1,0,"SCHOOL"],
 [8,-18,0,4,"STORES"],[50,1,-1,2],[-11,-21.6,0,0],[-21,-20.9,0,5],
 [46,-27,0,0,"POST OFFICE"],[49,14,-1,2],
 [-26,32,1,1],[-23,16,1,1],[-28,1,1,1],[-25,-33,1,1],
 [13,39,2,2],[43,33,2,2],[12,-42,0,0],[44,-43,0,0],[59,-39,0,0]]
const MOVED_HOUSES=[Vector2(50,1),Vector2(44,-43),Vector2(59,-39),Vector2(-11,-21.6),Vector2(-21,-20.9)]
# Only a legacy position under one of the new footprints needs to move.
# Each landing is centred outside the front steps on the graded plot.
func relocate_legacy(p:Vector3)->Vector3:
 for i in house_sites.size():
  var q=house_sites[i]
  if Vector2(q.x,q.z) not in MOVED_HOUSES:continue
  if absf(p.x-q.x)>house_radii[i].x+.35 or absf(p.z-q.z)>house_radii[i].y+.35:continue
  var landing=q+Basis(VECUP,VILLAGE_PLAN[i][2]*PI*.5).z*5.25
  landing.y=surface_height(landing.x,landing.z)+.07
  return landing
 return p

# A bend can cut a corner even when the centreline of the lot looks dry.
# Survey the complete width at the resolution of the village terrain.
func bank_clearance(x:float,z:float,rx:float,rz:float)->float:
 var steps=maxi(1,ceili(rz*4.))
 var low=INF
 for i in steps+1:
  var row=z+lerpf(-rz,rz,float(i)/steps)
  low=minf(low,maxf(bank_at(row,true)-x-rx,x-rx-bank_at(row,false)))
 return low

var plots={}
var foundations={}
func grade():
 for rec in [["Kadavu",2,2],["Kallumala",0,0],["Puthenchantha",1,2],["Kayalpuram",0,3],["Elamkulam",1,4],["Vettukad",3,3],["Kurisumukku",4,2],["Mukkavala",3,0]]:
  districts.append([rec[0],junction(rec[1],rec[2])])
 for site in VILLAGE_PLAN:
  var x=site[0]
  var z=site[1]
  var h=natural(x,z)
  if x>=-11 and x<=18 and z>=-18:h=0.
  if x==-11 and z==-36:h=.44
  if x==46:h=1.22
  for i in range(floori(x/8.)-2,floori(x/8.)+3):
   for j in range(floori(z/8.)-2,floori(z/8.)+3):
    var k=Vector2i(i,j)
    if not plots.has(k):plots[k]=[]
    plots[k].append(Vector3(x,h,z))
 # Take the surveyed level after hills, landing ramps and bank falloff.
 # Reapply it only across the building pad. A quarter-turn swaps its axes.
 var pads={}
 for site in VILLAGE_PLAN:
  var at=Vector2(site[0],site[1])
  var half=plot_radius(site[2]%2!=0)
  pads[at]=Vector3(half.x,height_at(at.x,at.y),half.y)
 foundations=pads
func plot_radius(sideways:bool)->Vector2:
 return Vector2(3.4,4.45) if sideways else Vector2(4.45,3.4)

# Long, low grades let a loaded bus climb out of the valley. A narrow high
# resolution strip preserves the original footpaths and floors in Kadavu.
func regional_level(x:float,z:float,gap:float)->float:
 var land=3.3+1.18*sin(x*.021+z*.011)+1.16*sin(z*.017)*cos(x*.019)
 var ridge=smoothstep(185.,865.,absf(x))*(.4+.6*smoothstep(230.,670.,-z)+.4*smoothstep(50.,560.,x))
 land+=ridge*(10.+4.5*cos(z*.018+x*.008)+4.7*cos(x*.014)+1.06*sin(z*.037+x*.013))
 var slope=land*smoothstep(0.,55.,gap-5.)
 var span=absf(z-closest_span(z))
 if span<15. and gap<54.:
  var ramp=DECK*(1.-smoothstep(.82,31.,gap)) + land*smoothstep(8.,60.,gap)
  slope=lerpf(slope,ramp,1.-smoothstep(6.,15.,span))
 return slope

func height_at(x:float,z:float)->float:
 var left=x<28.75+reach_offset(z)
 return land_sample(x,z,absf(bank_at(z,left)-x),left)

func land_sample(x:float,z:float,gap:float,left:bool)->float:
 var outside=regional_level(x,z,gap)
 if x< -140. or x>152. or absf(z)>124.:return outside
 var mix_x=smoothstep(82.,137.,-x)+smoothstep(103.,149.,x)
 var mix_z=smoothstep(78.,122.,absf(z))
 var bay=0. if x<21.5 else 1.64
 bay*=smoothstep(0.,23.,gap)
 var core=bay
 if absf(z)<54. and x>=-51. and x<=73.:
  core=field_height(x,z)
  core*=smoothstep(.8,4.6,gap)
  for port in PORTS:
   if left==port[1]:core*=smoothstep(2.1,5.,maxf(absf(port[0]-z),gap))
  var d=absf(z+11.)
  if d<7.8 and x>8.8 and x<49.:
   var grade0=smoothstep(8.8,20.7,x)*(1.-smoothstep(36.65,49.,x))
   core=lerpf(core,DECK,grade0*(1.-smoothstep(3.94,7.8,d)))
  var approach=maxf(smoothstep(33.,49.,absf(z)),maxf(smoothstep(27.,44.,-x),smoothstep(50.,65.,x)))
  # Fade hills earlier at the bus turning circle, away from house foundations.
  if absf(x)<5.:approach=maxf(approach,smoothstep(29.,45.,absf(z)))
  core=lerpf(core,bay,approach)
  if not foundations.is_empty() and gap>1.:
   # Keep the shoulder of the bridge ramp clear of the shop veranda.
   var edge=smoothstep(1.,3.,gap)*smoothstep(1.72,3.87,d)
   var strongest=0.
   var weight=0.
   var level=0.
   for q in plots.get(Vector2i(floori(x/8.),floori(z/8.)),[]):
    var pad=foundations[Vector2(q.x,q.z)]
    var dist=maxf(absf(x-q.x)-pad.x,absf(z-q.z)-pad.z)
    var hillside=q.x>35. and q.z< -34.
    var radius=6.5 if hillside else 3.65
    if dist>=radius:continue
    var blend=1.-smoothstep(.75,radius,dist)
    var w=blend*blend if hillside else blend*exp(-5.*maxf(0.,dist))
    strongest=maxf(strongest,blend)
    weight+=w
    level+=pad.y*w
   if weight>0.:core=lerpf(core,level/weight,edge*strongest)
 return lerpf(core,outside,maxf(mix_x,mix_z))
func field_height(x,z):
 var h=natural(x,z)
 if x>=4.5 and x<=21.5 and z>=-13.7 and z<=24.:return 0.
 var weight=0.
 var level=0.
 var strongest=0.
 for q in plots.get(Vector2i(floori(x/8.),floori(z/8.)),[]):
  var d=maxf(absf(x-q.x),absf(z-q.z))
  var blend=1.-smoothstep(5.3,9.,d)
  strongest=maxf(strongest,blend)
  var w=blend if q.x>35. and q.z< -34. else pow(blend,4.)
  level+=w*q.y
  weight+=w
 return lerpf(h,level/weight,strongest) if weight>0. else h
func natural(x,z):
 # Leveled areas at houses, rice plots and the bridge meet graded paths.
 var d=abs(x-road(z))
 var h=(1.32*sin(z*.126+.23)+.59*sin(z*.23))*smoothstep(12.,29.,abs(z))*(1.-smoothstep(2.8,7.,d))
 var slope=smoothstep(14.,26.,-x)*smoothstep(3.,13.,abs(z+11))
 h+=slope*(1.24+.63*cos(z*.29)+.7*sin(x*.38))
 h+=smoothstep(37.,48.,x)*(1.74+.45*sin(x*.13)+.67*sin(z*.18))
 h+=smoothstep(24.,35.,abs(z))*smoothstep(4.,12.,d)*(1.38+.9*sin(x*.21+z*.09)+.47*sin(z*.58))
 h+=smoothstep(45.,67.,abs(z))*6.4+smoothstep(54.,71.,abs(x))*4.5
 if absf(z+11)<4. and x>18 and x<37:return 0.
 return h*(smoothstep(0.,4.,x-37.) if x>37 else (1.-smoothstep(16.,21.,x)))
 
func surface_height(x,z):
 var a=tyre_height(x,z)
 if absf(z)>50. and absf(z)<77. and (x< -24. or x>9.) and x> -51. and x<20.:
  a=maxf(a,preload("res://paddy_beds.gd").bund(x,z))
 for port in PORTS:
  if absf(z-port[0])>1.27:continue
  var depth=(x-bank_at(port[0],port[1]))*(1. if port[1] else -1.)
  if depth>=-1.8 and depth<=1.56:return .12*clampf((depth+1.8)/.48,0.,1.)
 for bed in [6.45,17.55]:
  for mid in [8.8,16.5]:
   var u=absf(x-mid)
   var v=absf(z-bed)
   if u<3.78 and v<4.53 and (u>3.4 or v>4.19):return .088
 for i in house_sites.size():
  var q=house_sites[i]
  var half=house_radii[i]
  if absf(x-q.x)<half.x and absf(z-q.z)<half.y:return q.y+.34
 # Match the collision ramp on the tea shop's side entrance. Foot IK
 # samples either side of each ankle, so include the landing itself.
 if absf(z-2.19)<1.03 and x>=-5.6 and x< -4.65:return .34*(-4.65-x)/.95
 if abs(z-23)<1.1 and x> -7.6 and x< -6.65:return .34*(-6.65-x)/.95
 return a

func col_mesh(verts:PackedVector3Array):
 var collider=CollisionShape3D.new()
 var shape=ConcavePolygonShape3D.new()
 shape.backface_collision=true
 shape.set_faces(verts)
 collider.shape=shape
 floor_forms.add_child(collider)
func slope_piece(a,b,c,d):
 col_mesh(PackedVector3Array([a,c,b,a,d,c]))
func collide_top(origin,turn,width,depth):
 var f=turn.z*depth*.5
 var right=turn.x*width*.5
 var p=origin+VECUP*.34
 slope_piece(p-right+f,p+right+f,p+right-f,p-right-f)
 var edge=origin+f
 var lip=turn.x*1.03
 var foot=edge+turn.z*.95
 slope_piece(foot-lip,foot+lip,edge+lip+VECUP*.34,edge-lip+VECUP*.34)

func building_y(x,z):
 return height_at(x,z)

func install_textures():
 # World-space detail remains at the same scale whatever the size of a wall.
 var common="""float hash21(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
 }
 float grain(vec2 p){
 vec2 f=fract(p);f=f*f*(3.0-2.0*f);
 vec2 i=floor(p);
 return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.,1.)),f.x),f.y);
 }
 """
 var prefix="""shader_type spatial;
 render_mode cull_disabled;
 varying vec3 world;
 varying vec3 base_n;
 uniform float storm = 0.;
 uniform float clock_s = 0.;
 """
 var static_vertex="""void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 base_n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 }"""
 var surface="""void fragment(){
 vec3 n=abs(base_n);
 vec2 a= n.y>.6?world.xz:(n.x>n.z?world.zy:world.xy);
 float dirt=grain(a*.82)*.39+grain(a*6.4)*.33+grain(a*39.)*.18+hash21(floor(a*154.))*.1;
 vec3 pigment=COLOR.rgb;
 float woodmask=step(pigment.b*1.55,pigment.r)*step(pigment.g*1.16,pigment.r);
 float fibre=grain(a*vec2(3.,92.)+grain(a*7.)*2.);
 float low=1.-smoothstep(.18,.97,world.y+.32*grain(a*2.5));
 vec3 coat=pigment*(.61+dirt*.64)*mix(1.,.73+.39*fibre,woodmask);
 ALBEDO=coat*mix(vec3(1.),vec3(.55,.62,.43),low*.74);
 ROUGHNESS=.84-storm*.28;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 }"""
 plaster=ShaderMaterial.new()
 plaster.shader=Shader.new()
 plaster.shader.code=prefix+common+static_vertex+surface
 grass_shader=ShaderMaterial.new()
 grass_shader.shader=Shader.new()
 grass_shader.shader.code=prefix+common+"""uniform vec2 breeze;
 void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 base_n=normalize(mat3(MODEL_MATRIX)*NORMAL);
 float amount=COLOR.g>COLOR.r*.92 && COLOR.g>COLOR.b*1.17 ? 1.0:0.;
 float sway=sin(clock_s*1.75+world.x*.46+world.z*.27)+.3*sin(clock_s*3.4+world.z*1.44);
 float strength=(smoothstep(.0,.5,VERTEX.y)*.036+smoothstep(3.,10.,VERTEX.y)*.24);
 VERTEX.xz+=breeze*amount*(.76+.53*sway)*strength;
 }void fragment(){
 float tint=grain(world.xz*.69);
 ALBEDO=COLOR.rgb*(.58+.49*tint);
 BACKLIGHT=COLOR.rgb*.28;
 ROUGHNESS=.75;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 }"""
 ground_shader=ShaderMaterial.new()
 ground_shader.shader=Shader.new()
 ground_shader.shader.code=prefix+common+static_vertex+"""
 uniform sampler2D routes : filter_linear,repeat_disable;
 float distance_to_roads(float p, float s, float band){
  float u=(s+1024.25)/2048.;
  vec4 d=abs(vec4(p)-texture(routes,vec2(u,band)));
  return min(min(d.x,d.y),min(d.z,d.w));
 }
 void fragment(){
 vec2 uv=world.xz;
 float x=uv.x;float z=uv.y;
 vec2 spine=vec2(texture(routes,vec2((z+1024.25)/2048.,.5)).r,texture(routes,vec2((x+1024.25)/2048.,.5)).g);
 vec2 village=abs(uv-spine);
 float ns=min(village.x,distance_to_roads(x,z,1./6.));
 float ew=min(village.y,distance_to_roads(z,x,5./6.));
 float d=min(ns,ew)-1.7*(1.-smoothstep(5.5,11.,max(ns,ew)))*smoothstep(58.,97.,length(uv));
 // Swept areas for coaches and goods lorries turning off the highway.
 vec2 bay=abs(vec2(x+6.,abs(z)-60.5))-vec2(8.1,11.1);
 vec2 bayEW=abs(vec2(abs(x-10.5)-66.2,z+5.))-vec2(11.7,8.1);
 float turning=min(length(max(bay,vec2(0.))),length(max(bayEW,vec2(0.))));
 float center=d;
 d=min(d,turning);
 float cloud=grain(uv*.5);
 float dirt=grain(uv*4.4);
 float detail=grain(uv*32.);
 float grainy=hash21(floor(uv*131.));
 float grit=dirt*.39+detail*.35+grainy*.26;
 float verge=d+.43*(dirt-.5)+.57*(cloud-.5)+.12*grainy;
 float path=abs(z-(12.+.58*sin(x*.62)))+max(0.,max(3.-x,x-21.));
 path=min(path,abs(z-(23.+.48*sin(x*.45)))+max(0.,max(-8.-x,x-20.)));
 path=min(path,abs(z-(5.+.33*sin(x)))+max(0.,max(-7.-x,x)));
 path=min(path,abs(z-1.)+max(0.,max(2.-x,x-20.)));
 path=min(path,abs(x-(43.+.72*sin(z*.5)))+max(0.,max(-23.-z,z+11.)));
 path=min(path,abs(z+36.)+max(0.,max(-8.-x,x)));
 path=min(path,abs(z+4.)+max(0.,max(2.-x,x-11.)));
 float grass=smoothstep(4.04,5.34,verge)*smoothstep(.48,1.66,path+.6*(dirt-.5)+.38*detail);
 verge=min(verge,min(length(vec2(max(0.,888.-abs(x)),max(0.,ew-8.))),length(vec2(max(0.,948.-abs(z)),max(0.,ns-8.)))));
 float asphalt=1.-smoothstep(3.30,3.64,verge);
 float patchwork=grain(uv*.086+cloud*.52);
 float moisture=smoothstep(.27,.76,patchwork*.74+cloud*.26);
 vec3 meadow=mix(vec3(.205,.265,.054),vec3(.036,.143,.046),moisture);
 meadow*=.76+.38*cloud+.18*dirt;
 float speck=smoothstep(.72,.9,detail)*smoothstep(.48,.78,dirt);
 meadow=mix(meadow,vec3(.52,.36,.085),speck*.38);
 vec3 soil=mix(vec3(.20,.060,.024),vec3(.54,.255,.106),dirt);
 soil=mix(soil,vec3(.39,.16,.067),.32+.28*patchwork);
 float fringe=(cloud-.5)*.22+(detail-.5)*.24;
 grass=smoothstep(.04,.96,grass+fringe);
 vec3 ground=mix(soil,meadow,grass);
 ground=mix(ground,vec3(.32,.29,.087),grass*(1.-grass)*1.38);
 vec3 road=mix(vec3(.058,.052,.041),vec3(.168,.155,.137),cloud);
 // Faded roadside aggregate, tyre tracks and a broken centre line outside Kadavu.
 float tracks=1.-smoothstep(.12,.43,abs(abs(center-1.63)-.78));
 road*=1.-tracks*.17;
 float side=ns;
 float way=side<.1?z:x;
 float stripe=(1.-smoothstep(.045,.09,center))*step(.6,fract(way/7.3))*smoothstep(115.,148.,length(uv));
 road=mix(road,vec3(.72,.62,.43),stripe*(.32+.38*grit));
 vec3 base=mix(ground,road,asphalt)*(.76+.43*grit);
 float puddle=smoothstep(.63-.13*storm,.73-.12*storm,grain(uv*vec2(.77,.41))*.67+dirt*.26+detail*.07)*(1.-grass);
 float fres=pow(1.-max(0.,dot(NORMAL,VIEW)),2.);
 float wet=clamp(puddle+.15+storm*.43,0.,1.);
 ALBEDO=mix(base*(1.-.28*wet),vec3(.38,.44,.43),puddle*(.22+.57*fres));
 ROUGHNESS=mix(.94,.11,wet);
 SPECULAR=.48;
 }"""

 # Sample the same five longitudinal and transverse splines as NPCs at
 # 50 cm spacing. The texture stores world coordinates, not paint colours.
 var lookup=Image.create(4096,3,false,Image.FORMAT_RGBAF)
 for i in 4096:
  var a=i*.5-1024.
  lookup.set_pixel(i,0,Color(road_x(0,a),road_x(1,a),road_x(3,a),road_x(4,a)))
  lookup.set_pixel(i,1,Color(road(a),path_z(a),0.,1.))
  lookup.set_pixel(i,2,Color(road_z(0,a),road_z(1,a),road_z(3,a),road_z(4,a)))
 ground_shader.set_shader_parameter("routes",ImageTexture.create_from_image(lookup))

func add_rolling_ground():
 floor_forms=StaticBody3D.new()
 add_child(floor_forms)
 survey=preload("res://survey.gd").new()
 survey.build(self)

func make_water():
 var sh=Shader.new()
 sh.code="""shader_type spatial;
 render_mode cull_disabled;
 uniform float clock_s=0.;
 uniform float rain=0.;
 uniform vec2 skiff=vec2(23.55,12.);
 uniform vec2 direction=vec2(0.,-1.);
 uniform vec2 foot=vec2(0.);
 uniform float wake=0.;
 uniform float steps=0.;
 uniform float impact=10.;
 uniform vec2 hook_at=vec2(25.,10.3);
 uniform vec3 blade_in=vec3(0.,0.,-4.);
 uniform vec3 blade_out=vec3(0.,0.,-4.);
 float oar_ring(vec2 uv0,vec3 event0,float t){
  float age=t-event0.z;
  float arc=length(uv0-event0.xy);
  float d=arc-age*.78;
  float fade=(1.-smoothstep(.06,1.62,age))*smoothstep(0.,.08,age);
  return fade*(1.-smoothstep(.0,.062,abs(d))+.38*(1.-smoothstep(.0,.048,abs(d+.143))));
 }
 uniform float pond=0.;
 varying vec3 w;
 varying float foam;
 float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
 void vertex(){
  w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  float t=clock_s;
  vec2 a=w.xz-skiff;
  float along=-dot(a,direction);
  float side=abs(dot(a,vec2(-direction.y,direction.x)));
  float wave=sin(w.x*2.+w.z*.88-t*2.)*.034+sin(w.z*3.1-w.x*1.24-t*2.8)*.021;
  float v=side-.28*along-.26;
  foam=(1.-smoothstep(.06,.54,abs(v)))*smoothstep(-1.,2.,along)*(1.-smoothstep(3.,10.,along))*wake;
  float ring=length(w.xz-foot);
  float ripple=.025*sin(11.*ring-8.*t)*exp(-ring)*steps;
  VERTEX.y+=wave*mix(1.,.12,pond)+foam*.092+ripple;
 }
 void fragment(){
  float t=clock_s;
  vec2 uv=w.xz;
  float ripple=sin(uv.y*12.-t*4.+sin(uv.x*3.+t*2.))+.6*sin(dot(uv,vec2(6.8,16.))-t*3.8);
  float r=length(uv-foot);
  float splash=steps*exp(-r*.96)*smoothstep(.52,.96,sin(r*14.-t*11.));
  float eddy=oar_ring(uv,blade_in,t)+.68*oar_ring(uv,blade_out,t);
  splash+=eddy*.69;
  ripple+=eddy*.98;
  float cast=length(uv-hook_at);
  splash+=smoothstep(.0,.42,impact)*(1.-smoothstep(1.,2.7,impact))*(1.-smoothstep(.01,.12,abs(cast-impact*1.18)));
  vec2 grid=uv*2.3;
  float k=fract(t*1.94+hash(floor(grid)));
  float ring=length(fract(grid)-vec2(.5))-.45*k;
  float drops=(1.-smoothstep(.0,.042,abs(ring)))*(1.-k)*rain;
  vec3 n=normalize(NORMAL+vec3(.066*ripple+.18*drops,.085*sin(uv.x*4.+ripple+t),0.));
  NORMAL=n;
  float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
  float reed=sin(uv.x*.64+sin(uv.y*.32)+.17*ripple+sin(uv.x*3.47)*.66);
  vec3 c=mix(vec3(.025,.101,.073),vec3(.082,.217,.172),.5+.5*reed);
  c=mix(c,vec3(.45,.52,.48),.12+rim*.72);
  c+=vec3(.74,.58,.29)*smoothstep(1.25,1.59,ripple)*smoothstep(.12,.98,sin(uv.x*1.09+uv.y*.55+t*.43));
  ALBEDO=c+vec3(.54,.59,.5)*(foam*.8+drops*.75+splash);
  ROUGHNESS=.19;
  SPECULAR=.82;
 }"""
 var mat=ShaderMaterial.new()
 mat.shader=sh
 return mat


# Stored separately from the original quest-house array, whose indices
# select individual interiors and the atlas.
var frontages=[]
var hut_sites=[]
var courts=[]
var plot_blockers=[]
func clear_new_plot(p:Vector3)->Vector3:
 for obj in plot_blockers:
  var half=obj.shape.size*.5
  if absf(p.x-obj.position.x)>half.x+.34 or absf(p.z-obj.position.z)>half.z+.34:continue
  var best=INF
  var next=p
  for court in frontages:
   var distance=Vector2(court.center.x-p.x,court.center.z-p.z).length_squared()
   if distance>=best:continue
   next=court.entry
   best=distance
  next.y=surface_height(next.x,next.z)+.07
  return next
 return p
