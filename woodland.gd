extends RefCounted
const U=Vector3.UP
const C=preload("res://craft.gd")
const BARK=Color("72563f7d")
var r=RandomNumberGenerator.new()

# The same wind field acts on the low plants and the canopy. Sample branch
# movement at rest coordinates, so leaf patterns travel with their twigs.
const CANOPY=preload("res://art/canopy.res")
const Wind=preload("res://plant_wind.gd")
static func wind(tile):
 var m=ShaderMaterial.new()
 m.shader=Shader.new()
 m.shader.code="""shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
""" + Wind.FIELD + Wind.TREES + """
uniform float clock_s = 0.;
uniform sampler2D leaves : repeat_enable, filter_linear_mipmap;
varying float tint;
varying float green;
varying vec2 leaf_uv;
varying flat float cluster;
varying float rib;
varying vec3 rest;
void vertex(){
 rest=VERTEX;
 vec2 xy=VERTEX.xz;
 float ripple=sin(dot(VERTEX,vec3(4.8,.74,2.5))-clock_s*5.4);
 // Only lobes use the compact UV/brightness format. All the other
 // geometry in the same draw retains its original vertex colours.
 // Vertex alpha is data only. 2..8 indicate a canopy tile count,
 // 36..96 mark leaf veins, 115 palm bark, 125 broadleaf bark.
 cluster=1.-step(.1,COLOR.a);
 rib=COLOR.a*255.;
 float tiles=round(COLOR.a*255.);
 leaf_uv=COLOR.rg*vec2(tiles,max(1.,floor(tiles*.5)));
 float sun=smoothstep(-.78,.95,NORMAL.y);
 float patina=COLOR.b*mix(.81,1.23,sun);
 green=max(cluster,step(COLOR.r*.99,COLOR.g)*step(COLOR.b*1.24,COLOR.g));
 bend_plant(VERTEX,NORMAL,UV,UV2,mat3(MODEL_MATRIX),MODEL_MATRIX[3].xz,clock_s);
 ripple*=min(1.,length(breeze)*1.3);
 float variation=sin(dot(xy,vec2(1.4,1.76)));
 tint=mix(.93+.063*variation+green*(.032*ripple+.17*sun-.12),patina*(1.+.095*variation),cluster);
}
void fragment(){
 vec3 pigment=COLOR.rgb;
 float detail=1.-smoothstep(4.,14.,length(VERTEX));
 float resolve=1.-smoothstep(1.,3.,fwidth(rib)*3.14159);
 if(cluster>.5){
  vec4 leaf=texture(leaves,leaf_uv);
  if(leaf.a<.46){discard;}
  pigment=leaf.rgb*vec3(.92,1.04,.95);
 }else if(rib>35. && rib<97.){
  // Fade the fine ribs before they become sub-pixel stripes.
  float vein=rib*3.14159;
  pigment*=1.+detail*(.047*sin(vein*.33)+resolve*(.076*sin(vein)+.042*cos(vein*2.)));
 }else if(rib>114.5 && rib<115.5){
  float band=rest.y*51.+2.2*sin(dot(rest.xz,vec2(11.,7.)));
  float fibre=sin(dot(rest.xz,vec2(157.,-83.))+sin(rest.y*2.));
  pigment*=1.+detail*(.06*sin(band)+.057*fibre);
 }else if(rib>124.5 && rib<125.5){
  // Streaks of pale lichen and finer vertical grooves. Reuse the
  // mipmapped tonal variation in the tile, stretching it up the trunk.
  vec2 grain=vec2(rest.x+rest.z*.72,rest.y*.19-rest.z*.08);
  grain.x+=.029*sin(rest.y*3.+rest.x*7.);
  float furrow=texture(leaves,grain*1.73).g;
  float patch=texture(leaves,grain*.39+rest.zy*.27).g;
  pigment*=1.+detail*(.82*(furrow-.41)+.24*(patch-.41));
  pigment=mix(pigment,vec3(.51,.55,.38),detail*smoothstep(.52,.76,patch)*.32);
 }
 ALBEDO=pigment*tint;
 ROUGHNESS=.88-.19*green;
 BACKLIGHT=ALBEDO*vec3(.36,.41,.19)*green;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
}"""
 m.set_shader_parameter("gust_tile",tile)
 m.set_shader_parameter("leaves",ImageTexture.create_from_image(CANOPY))
 return m

static func ray(a):return Vector3(cos(a),0,sin(a))
func rr(lo,hi):return r.randf_range(lo,hi)

# Midrib and two angled faces instead of flat billboards.
static func blade(b,p,d,w,col):
 var side=d.cross(U).normalized()*w
 var foot=p+d*.48-U*w*.25
 var mid=foot+U*w*.56
 b.face(p,foot-side,p+d,mid,col*.84)
 b.face(p,mid,p+d,foot+side,col)

static func spray(b,p,a,s,col,flex=0.):
 var start=b.vertices.size()
 var forward=ray(a)
 for i in 7:
  var d=ray(a+i*2.4)
  blade(b,p+forward*s*.06*i,(d*.56+forward*.48-U*(.18+.42*sin(i*1.24)))*s,s*.17,col*(.83+i*.045))

 # Keep each folded blade attached to its twig, including the
 # sprays growing directly beside fixed mango stems.
 b.bend.resize(b.vertices.size())
 for v in range(start,b.vertices.size()):
  var corner=(v-start)%4
  var weight=0. if corner==0 else (1. if corner==2 else .48)
  b.bend[v]=Vector2(4.+.5*minf(1.,flex+.31*weight),weight)

# Uneven rings of leaves sit on a rounded scaffold. Use separate longitude
# endpoints for the UV seam, sharing the vertices between adjacent rows.
# No draws from the village seed here, including on lower detail meshes.
static func lobe(b,p:Vector3,size:Vector3,color:Color,angle:float,count=8,steps=5):
 var tiles=clampi(roundi(PI*maxf(size.x,size.z)),2,8)
 var base=b.vertices.size()
 var stride=count+1
 for j in range(steps+1):
  var v=float(j)/steps
  var latitude=(v-.5)*PI
  var radius=cos(latitude)
  var height=sin(latitude)
  for i in stride:
   var u=float(i)/count
   var a=TAU*u+angle
   var drape=sin(a*3.+angle+latitude*1.4)
   var radial=ray(a+.11*sin(latitude*3.+angle))
   var limb=radial*radius*(.94+.145*drape+.084*cos(a*5.+j*1.7))
   var n=(radial*radius+U*height)
   var lift=height+.13*radius*sin(a*4.+j*2.4)
   b.vertices.append(p+size*(limb+U*lift))
   b.normals.append((n/size).normalized())
   b.colors.append(Color(u,1.-v,color.g*(1.12+.2*radius*drape),tiles/255.))
   if i==0 or j==0:continue
   var k=base+stride*(j-1)+i-1
   if j<steps:b.indices.append_array(PackedInt32Array([k,k+stride+1,k+stride]))
   if j>1:b.indices.append_array(PackedInt32Array([k,k+1,k+stride+1]))

 b.bend.resize(b.vertices.size())
 for v in range(base,b.vertices.size()):
  var radial=(b.vertices[v]-p)/size
  var h=clampf(.48+.32*radial.y+.18*radial.x,0.,1.)
  b.bend[v]=Vector2(4.+.5*h,.34)

# Both ends sit inside the branch or its leaves. Avoid drawing end caps
# on hundreds of tiny twigs, and taper towards the last leaf.
static func twig(b,p:Vector3,q:Vector3,r0:float,r1:float,begin:float,end:float):
 var start=b.vertices.size()
 var axis=(q-p).normalized()
 var u=axis.cross(U if absf(axis.y)<.9 else Vector3.RIGHT).normalized()
 var v=axis.cross(u)
 var first=u
 for j in range(1,4):
  var next=u*cos(j*TAU/3.)+v*sin(j*TAU/3.)
  b.face(p+first*r0,p+next*r0,q+next*r1,q+first*r1,BARK)
  first=next
 b.bend.resize(b.vertices.size())
 for index in range(start,b.vertices.size()):
  b.bend[index]=Vector2(4.+.5*(begin if (index-start)%4<2 else end),0.)

func crown(b,p,f,s,color):
 var q=p+U*.69*s
 lobe(b,q,Vector3(1.42,.92,1.34)*s,color,f,10,6)
 for i in 6:
  var a=i*2.4+f
  var d=ray(a)
  var tip=q+(d*rr(.82,1.25)+U*rr(-.23,.53))*s
  var c=color*rr(.77,1.28)
  lobe(b,tip,Vector3(.94,rr(.49,.79),.85)*s,c,a)
  # Visible forks below the canopy connect the sprays to their limbs.
  var fork=p.lerp(tip,.64)-U*.11*s
  var end=tip+(d*.57-U*.32)*s
  twig(b,p,fork,.047*s,.022*s,0.,.28)
  twig(b,fork,end,.022*s,.008*s,.28,.62)
  spray(b,end,a,.47*s,c*1.04,.62)
  spray(b,tip+(d*.63+U*.17)*s,a+.73,.52*s,c*1.18,.65)
  spray(b,tip+(d*.69-U*.08)*s,a-.64,.48*s,c*.91,.61)

func banyan(g):
 var b=C.new()
 r.seed=4215
 var at=Vector3(8,0,-5)
 b.rod(Vector3.ZERO,U*.51,2.25,Color("85523a"),2.3,36)
 b.rod(U*.51,U*.58,2.35,Color("c9ab81"),-1,36)
 for j in 4:
  for k in 36:
   var a=TAU*(k+j*.5)/36
   b.box(ray(a)*(2.25+j*.014)+U*(.063+j*.126),Vector3(.052,.117,.39),Color("9c6244")*rr(.78,1.17),Basis(U,-a))
 b.flush(g,at).material_override=g.plaster
 b.rod(U*.53,U*4,.86,BARK,.48,10)
 for j in 11:
  var a=TAU*j/11.
  var d=ray(a)
  var knee=d*rr(.58,.89)+U*rr(1.15,1.72)
  var col=Color(BARK*rr(.77,1.25),BARK.a)
  b.rod(d*1.18+U*.57,knee,.195,col,.215,7)
  b.rod(knee,U*3.4+d*.29,.218,col,.131,7)
  var elbow=d*rr(1.11,1.88)+U*rr(3.28,4.28)
  var q=ray(a+.24)*rr(2.85,4.4)+U*rr(4.1,5.23)
  b.rod(U*2.31+d*.24,elbow,.363,col,.21)
  b.rod(elbow,q,.226,col,.10,7)
  b.rod(elbow,q+ray(a-.8)*1.09-U*.17,.122,col,.054,6)
  # Prop roots stay within the dais. Fine aerial roots end above heads.
  if j%2==0:b.rod(d*1.31+U*.57,elbow,.094,col,.071,6)
  for k in 5:
   var h=elbow.lerp(q,rr(.17,1.))
   var end=h-U*rr(.46,h.y-2.83)+ray(a+.5)*.09
   b.rod(h,end,rr(.008,.028),col,.006,4)
   if k%2==0:
    var twin=ray(a+1.6)*.056
    b.rod(h+twin,h.lerp(end,.75+.13*sin(a+k))+twin*.78,.01,col.darkened(.14),.003,3)
  crown(b,q,a,rr(1.,1.39),Color("547539")*rr(.78,1.21))
  if j%3==0:crown(b,elbow+U*2.,a,1.45,Color("729436"))
 var obj=b.flush(g,at)
 obj.material_override=g.arbor_shader
 obj.visibility_range_end=147.
 g.solid(8,-5,4,4,3)
 g.wind_trees.append(at+U*4.48)

func mango(g,at):
 var b=C.new()
 var sites=[]
 var fork=U*1.93+Vector3(.16,0,.04)
 b.rod(-U*.32,fork,.334,BARK,.209,9)
 b.rod(fork,U*4.6,.225,BARK,.094,7)
 for i in 6:
  var a=i*TAU/6.+rr(-.16,.16)
  var d=ray(a)
  b.rod(d*.7-U*.079,U*.54,.084,BARK,.18,5)
  var j=d*.87+U*rr(2.39,2.9)
  var tip=d*rr(1.56,2.01)+U*rr(3.39,4.19)
  b.rod(fork,j,.118,BARK,.096,7)
  b.rod(j,tip,.103,BARK,.045,6)
  var stem=tip+d*.45-U*.33
  b.rod(tip,stem,.038,BARK,.015,5)
  spray(b,stem,a,.44,Color("528335"))
  var fruit=stem-U*rr(.43,.79)
  b.rod(stem,fruit+U*.08,.012,Color("7a7525"),.007,4)
  sites.append(fruit+at)
  crown(b,tip,a,rr(.72,.98),Color("3f7039")*rr(.87,1.25))
 crown(b,U*4.53,1.,1.18,Color("6e9035"))
 var obj=b.flush(g,at)
 obj.material_override=g.arbor_shader
 obj.visibility_range_end=126.
 g.solid(at.x,at.z,.62,.62,3.4,at.y-.12)
 g.wind_trees.append(at+U*3.79)
 g.mango_sites.append({"center":at,"sites":sites})

func orchard(g):
 r.seed=198455
 for pair in [[14.42,-1.37],[-10,-3.95],[-19.,7.4],[11.,-29.],[47.,7.5],[16.,29.6]]:
  var x=pair[0]
  var z=pair[1]
  if g.near_building(x,z,2.5) or g.in_turnout(x,z) or g.road_distance(x,z)<5.7 or g.bank_clearance(x,z,2.6,2.6)<.25:continue
  var at=Vector3(x,g.surface_height(x,z),z)
  # Keep the trunk and the fruit sockets clear of huts as well as houses.
  var free=true
  for hut in g.hut_sites:
   if absf(x-hut.center.x)<hut.half.x+3. and absf(z-hut.center.z)<hut.half.z+3.:
    free=false
    break
  if free:mango(g,at)

# Woodland ferns have a bowed rachis with paired, tapering pinnae. Each
# rosette shares the same mesh in all districts, including the flowers.
static func understory(b):
 var first=b.vertices.size()
 for i in 10:
  var d=ray(i*2.4)
  var age=i/9.
  var reach=.25+.46*age
  var h=.76-.28*age+.063*sin(i*3.7)
  var base=d*.042-U*.067
  var c=Color("9eb844").lerp(Color("397338"),age)
  var side=d.cross(U)
  var start=base
  for j in 6:
   var t=(j+1.)/6.
   var tip=base+d*reach*pow(t,1.4)+U*h*sin(t*(1.78+1.01*age))
   var edge=side*(.01-.007*t)
   b.face(start-edge,tip-edge,tip+edge,start+edge,c.darkened(.2))
   if j>0:
    for k in [-1,1]:
     var width=.135*sin(PI*(t-.12))
     var delta=(tip-start)*.95+side*width*k-U*.028
     var foot=start.lerp(tip,.12*k+.16)
     var rim=foot+delta*.43+U*.014
     var span=d*(.018+.083*width)
     b.face(foot,rim+span,foot+delta,rim-span,c*(.74+.36*t))
     b.colors[-2]=c.lightened(.1)
   start=tip
  blade(b,start,(d-U*age)*.083,.021,c)
 for i in 3:
  var top=U*(.64-.06*i)+ray(i*2.4)*.24
  b.rod(-U*.05,top,.012,Color("436633"),.006,4)
  for k in [-1,1]:
   blade(b,top-U*.15,ray(i*2.4+k)*.19+U*.06,.067,Color("367031"))
  for j in 7:
   var d=ray(j*2.4)
   var p=top+d*.027*sqrt(j)+U*(.078-.008*j)
   var edge=d.cross(U)*.008
   b.face(top-edge,top+edge,p+edge,p-edge,Color("cf4523"))
   for k in 4:
    var petal=ray(k*PI*.5+j*.63)
    var side=petal.cross(U)*.012
    var mid=p+petal*.015+U*.012
    b.face(p,mid-side,p+petal*.026+U*.008,mid+side,Color("ef4825") if k%2 else Color("ff762e"))

 low_plant(b,first,0.,.77)

static func low_plant(b,first,ground,height):
 b.bend.resize(b.vertices.size())
 for v in range(first,b.vertices.size()):
  var t=clampf((b.vertices[v].y-ground)/height,0.,1.)
  b.bend[v]=Vector2(5.+.5*t*t,t)

# Three triangles per blade with a real tip. Bend across the clump and
# graduate from damp, shaded basal leaves to the sun-bleached tips.
static func grass(b,p:Vector3,off:Vector3,col:Color):
 var facing=Vector3(off.x,0,off.z).normalized()
 if facing.is_zero_approx():facing=Vector3.RIGHT
 var half_width=clampf(off.y*.049,.012,.029)
 var edge=facing.cross(U)*half_width
 var bend=p+off*Vector3(.34,.74,.34)+U*.021
 var tip=p+off
 var shade=col.lerp(Color("3e682c"),.45)
 var k=b.vertices.size()
 b.face(p-edge,p+edge,bend+edge*.62,bend-edge*.62,shade.darkened(.4))
 b.colors[k].a=0.
 b.colors[k+1].a=0.
 b.colors[k+2]=Color(shade,(bend.y-p.y)*.4)
 b.colors[k+3]=b.colors[k+2]
 b.vertices.append(tip)
 b.colors.append(Color(col.lerp(Color("cfc365"),.22),off.y*.4))
 b.normals.append((edge.cross(tip-bend)).normalized())
 b.indices.append_array(PackedInt32Array([k+3,k+4,k+2]))
