extends RefCounted
const U=Vector3.UP
const C=preload("res://craft.gd")
const BARK=Color("664832")
var r=RandomNumberGenerator.new()

# World axes matter here: two trees planted at different rotations should both
# lean downwind. Longer gust under the crown, shorter flutter at leaf tips.
static func wind():
 var m=ShaderMaterial.new()
 m.shader=Shader.new()
 m.shader.code="""shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
uniform vec2 breeze = vec2(0.35,0.1);
uniform float clock_s = 0.;
varying float tint;
varying float green;
void vertex(){
 float h=VERTEX.y-MODEL_MATRIX[3].y;
 vec2 xy=VERTEX.xz;
 float phase=clock_s*1.4-dot(xy,vec2(.22,.08));
 float ripple=sin(dot(VERTEX,vec3(4.8,.74,2.5))-clock_s*5.4);
 float gust=.63+.44*sin(phase)+.13*sin(phase*2.6);
 green=step(COLOR.r*.99,COLOR.g)*step(COLOR.b*1.3,COLOR.g);
 float trunk=smoothstep(1.,13.,h);
 float blade=green*smoothstep(.01,.6,h);
 VERTEX.xz += breeze*(trunk*.32*gust+blade*(.086*gust+.046*ripple));
 VERTEX.y += blade*length(breeze)*(.027*ripple-.04*gust);
 tint=.88+.075*sin(dot(xy,vec2(1.4,1.76)))+.083*ripple;
 tint+=green*(smoothstep(2.8,8.,h)*.32-.13);
}
void fragment(){
 ALBEDO=COLOR.rgb*tint;
 ROUGHNESS=.82;
 BACKLIGHT=COLOR.rgb*.29*green;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
}"""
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

static func spray(b,p,a,s,col):
 var forward=ray(a)
 for i in 7:
  var d=ray(a+i*2.4)
  blade(b,p+forward*s*.06*i,(d*.56+forward*.48-U*(.18+.42*sin(i*1.24)))*s,s*.17,col*(.83+i*.045))

func crown(b,p,f,s,color):
 # Thin sprays along the uneven skirt break the silhouette. Darker undersides
 # reveal an open scaffold of limbs instead of one opaque canopy sphere.
 var q=p+U*.69*s
 b.egg(q,Vector3(1.44,.94,1.38)*s,color,8,4)
 for i in 6:
  var d=ray(i*2.4+f)
  var tip=q+(d*rr(.82,1.25)+U*rr(-.23,.53))*s
  var c=color*rr(.77,1.28)
  b.egg(tip,Vector3(.92,rr(.49,.79),.83)*s,c,7,5)
  spray(b,tip+(d*.66-U*.29)*s,i*2.4+f,.67*s,c*1.04)
  spray(b,tip+(d*.51+U*.1)*s,i*2.4+f,.69*s,c*1.18)
  spray(b,tip+(d*.74-U*.04)*s,i*2.4+f+.42,.58*s,c*.91)
  spray(b,tip+d*.28*s-U*.52*s,i*2.4+f-.55,.45*s,c*.91)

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
  var col=BARK*rr(.69,1.33)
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
   b.rod(h,h-U*rr(.46,h.y-2.83)+ray(a+.5)*.09,rr(.008,.028),col,.006,4)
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
 for pair in [[17.25,-1.37],[-10,-3.95],[-19.,7.4],[13.6,-29.],[40.8,10.],[17.,29.6]]:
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

# Feathered ferns mixed with red ixora heads. One reusable, low-cost clump.
static func understory(b):
 for i in 11:
  var d=ray(i*2.4)
  var h=.54+.17*sin(i*1.85)
  var base=d*.08-U*.064
  var c=Color("619238")*(.82+.22*sin(i*1.68))
  for j in 5:
   var s=float(j)*.2
   var start=base+d*.62*s+U*h*sin(s*1.99)
   var tip=base+d*.62*(s+.2)+U*h*sin((s+.2)*1.99)
   var side=d.cross(U)*.011
   b.face(start-side,tip-side,tip+side,start+side,c)
   for k in [-1,1]:
    var delta=(tip-start)*1.17+d.cross(U)*(.19-.104*s)*k-U*.043
    blade(b,start,delta,.048,c*(.81+.54*s))
 for i in 3:
  var top=U*(.71-.11*i)+ray(i*2.4)*.22
  b.rod(-U*.05,top,.014,Color("436633"),.01,4)
  for j in 8:
   var d=ray(j*2.4)
   var p=top+d*.078-U*.007*j
   b.face(p,top,top+d.cross(U)*.041,top+d.cross(U)*.041,Color("f76236"))
   b.face(p-U*.031,p-d*.037,p+U*.027,p+d*.036,Color("ff8450"))
