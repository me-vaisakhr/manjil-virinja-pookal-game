shader_type spatial;
render_mode cull_disabled;
#include "res://patina.gdshaderinc"

uniform sampler2D clay : filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable;
uniform float storm = 0.;
uniform float roof_flow=0.;
uniform float rain_time=0.;
uniform int relief_mode = 2;
#ifdef KADAVU_FIXED_DETAIL
#define SURFACE_QUALITY 0
#else
#define SURFACE_QUALITY relief_mode
#endif
varying vec2 plane;
varying float height;
varying vec3 uphill;

void vertex() {
 vec3 n=abs(NORMAL);
 plane=n.y>.7 ? VERTEX.xz : (n.x>n.z ? VERTEX.zy : VERTEX.xy);
 height=VERTEX.y-UV2.y;
 uphill=VIEW_MATRIX[1].xyz;
 half_span=abs(UV);
 variation=fract(float(INSTANCE_ID)*vec2(.3782,.731));
 // Stable differences between properties, including instanced houses.
 // Moving leaves use their own coordinates, even while folding back.
 vec2 lot=mod(MODEL_MATRIX[3].xz*.741,13.);
 exposure=.76+.44*fract(dot(lot,vec2(.53,.69)));
 if (UV2.x>.5 && UV2.x<2.5) { plane+=lot; }
 if (UV2.x==9.) { plane=VERTEX.xz; }
 if (UV2.x==11.) { plane=VERTEX.xz+lot; }
}

void fragment() {
 vec3 pigment=COLOR.rgb;
 vec3 albedo=pigment;
 float wet=clamp(storm,0.,1.);
 // The road's water reservoir outlasts a shower. Porous surfaces at
 // the soil line dry later than raised timber, eaves and steel.
 float moisture=max(wet,damp);
 float rough=.86;
 float shine=.19;
 vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
 float near_detail=1.-smoothstep(11.,38.,-VERTEX.z);
 int kind=int(UV2.x+.5);
 float detail=SURFACE_QUALITY==2 ? near_detail : 0.;
 float close=SURFACE_QUALITY>0 ? near_detail : 0.;

 if (kind==1) {
  vec4 pan=texture(clay,UV,SURFACE_QUALITY==2 ? -.68 : 0.);
  vec4 patina=vec4(.5);
  if (SURFACE_QUALITY>0) { patina=texture(finish,plane*vec2(.176,.237)); }
  if (SURFACE_QUALITY==2) {
   vec4 alternate=texture(clay,UV+vec2(.375,.5),-.68);
   pan=mix(pan,alternate,smoothstep(.24,.78,patina.a));
  }
  float soot=pan.a;
  float colony=0.;
  float channel=0.;
  if (SURFACE_QUALITY>0) {
   vec2 xy=(pan.gb*2.-1.)*near_detail;
   vec3 along=normalize(cross(uphill,n));
   vec3 rise=cross(n,along);
   n=normalize(n*sqrt(max(.02,1.-dot(xy,xy)))+along*xy.x+rise*xy.y);
   vec4 flake=texture(patina_map,plane*.684);
   // Deeper laps and grooves stay humid. Rain concentrates at the
   // downslope edge. The low-frequency field crosses whole courses.
   float lap=1.-smoothstep(.22,.63,pan.r);
   float eave=1.-smoothstep(.0,.51,UV.y);
   channel=clamp(lap*.58+soot*.7+flake.g*.24,0.,1.);
   float bed=.51*patina.a+.45*flake.r+.28*channel+.12*eave;
   colony=close*smoothstep(.69,.81,bed+.14*(exposure-1.));
   soot*=.39+patina.a;
   albedo*=.75+.40*patina.a+.19*(flake.a-.5)*close;
  }
  float kiln=clamp((pan.r-.68)*1.73+1.,.24,1.38);
  albedo*=kiln*vec3(.86,.80,.81)*mix(vec3(1.),vec3(.44,.59,.53),soot);
  albedo*=1.-.29*channel;
  vec3 moss=mix(vec3(.091,.11,.062),vec3(.30,.313,.151),clamp(1.25*patina.a-.47*channel,0.,1.));
  albedo=mix(albedo,moss*kiln,colony*.88);
  albedo*=1.-.23*wet-.16*moisture*channel;
  rough=.83-.39*wet+.08*colony;
  shine=.18+.13*wet;
  // Curved channels drain down the tile UVs, even after the rain ends.
  if(roof_flow>.01 && close>0.){
   float pan_flow=fract(UV.y*4.+rain_time*.95+patina.r*.34);
   float glint=smoothstep(.65,.96,pan_flow)*(1.-smoothstep(.96,1.,pan_flow));
   float flow=roof_flow*close*channel;
   rough=mix(rough,.21,flow);
   shine+=flow*.22;
   albedo+=vec3(.073,.091,.105)*glint*flow;
  }
 } else if (kind==2 || kind==10) {
  vec4 age=texture(finish,plane*vec2(.256,.274));
  vec4 scar=vec4(.5,0.,0.,.5);
  if (SURFACE_QUALITY>0) { scar=texture(patina_map,plane*vec2(.48,.53)+.029*age.ar); }
  float track=smoothstep(.5,.86,age.g);
  float pit=1.-smoothstep(.14,.39,scar.a);
  float toe=height+.34*(age.a-.5)+.19*(scar.r-.5);
  float base=1.-smoothstep(-.05,.56,toe);
  float cornice=smoothstep(1.68,2.64,height+.35*track);
  float wear=age.a;
  float edge=0.;
  float sill=0.;
  float recess=0.;
  if (kind==10) {
   edge=rim(UV,half_span,.046);
   cornice=smoothstep(.73,1.26,height);
  } else {
   // UV is zero for plain walls and interior faces. Below a window,
   // dirt runs down from both ends of the projecting sill.
   float side=abs(UV.x);
   float corner=1.-smoothstep(.015,.17,abs(side-1.08+.043*(scar.r-.5)));
   float below=step(UV.y,-.001)*(1.-smoothstep(.08,.72,-UV.y));
   sill=below*(.46*(1.-smoothstep(1.,1.24,side))+.67*corner);
   recess=corner*(1.-smoothstep(.57,.81,abs(UV.y-.68)))*step(.001,side);
  }
  if (SURFACE_QUALITY==2) {
   vec4 fleck=texture(finish,plane*1.34);
   wear+=.48*(fleck.a-.5);
   albedo*=1.+(fleck.r-.52)*.49*near_detail;
  }
  float splash=1.-smoothstep(.09,.53,toe-.19*scar.g+.089*(.5-age.g));
  float drain=scar.g*(.18+.61*cornice+.62*sill+.3*splash)+.15*track;
  float damage=.39*wear+.54*scar.r+.09*pit+.23*base+.18*edge+.126*sill+.09*drain;
  float flake=smoothstep(.749,.815,damage+.093*(exposure-.93))*close;
  float crack=scar.b*detail*smoothstep(.25,.55,age.a+.15*base);
  float loss=max(flake,smoothstep(.84,.9,wear+.17*base+.065*track)*.77);
  albedo*=.89+.21*age.r+.22*(scar.r-.5)*close;
  albedo+=vec3(.105,.092,.069)*close*smoothstep(.71,.775,damage);
  vec3 render=mix(vec3(.321,.244,.18),vec3(.67,.575,.43),scar.a+.23*age.r);
  albedo=mix(albedo,render*(1.-.3*pit),loss);
  albedo*=1.-.59*crack-.095*pit;
  albedo*=1.-.16*recess-.16*sill-.13*cornice-.41*drain;
  float bloom=smoothstep(.41,.83,.43*splash+.38*scar.r+.24*drain+.12*age.a);
  albedo*=mix(vec3(1.),vec3(.51,.569,.402),bloom*close);
  albedo*=1.-.205*base-.16*wet*(drain+.32)-.21*moisture*splash;
  rough=.91-.18*wet-.10*moisture*splash;
  // Water running down the plaster darkens the tracks below a sill.
  if(roof_flow>.01 && sill>0. && close>0.){
   float trickle=smoothstep(.32,.67,scar.g)*sill*roof_flow*close;
   float thread=fract(plane.y*.87+rain_time*.74+scar.r*.25);
   rough-=.31*trickle;
   albedo*=1.-.32*trickle;
   albedo+=vec3(.098,.12,.137)*trickle*smoothstep(.79,.96,thread);
  }
 } else if (kind==3 || kind==4) {
  vec2 board=kind==3 ? plane : plane.yx;
  vec4 grain=texture(finish,board*vec2(1.69,.47));
  albedo*=.74+.58*grain.b;
  if (SURFACE_QUALITY==2) {
   float pores=texture(finish,board*vec2(4.1,1.38)).b;
   albedo*=1.+(pores-.49)*.36*near_detail;
  }
  float peeled=0.;
  if (SURFACE_QUALITY>0) {
   vec4 chip=texture(patina_map,board*vec2(2.28,1.29)+variation);
   float edge=rim(UV,half_span,.022);
   float lip=max(UV2.y,0.);
   float hollow=max(-UV2.y,0.);
   float checks=1.-smoothstep(.11,.41,grain.b);
   // Worn paint exposes honey-coloured teak. Splits in the length
   // of the grain retain a dark line of dirt on either side.
   float wear=.71*chip.r+.22*grain.a+.27*edge+.21*lip-.26*hollow+.12*checks+.16*(.5-chip.a);
   peeled=smoothstep(.736,.84,wear)*close;
   albedo*=1.-close*(.2*checks+.17*chip.g+.14*(.5-chip.r)+.42*hollow);
   albedo+=close*(.041*edge+.08*lip);
   albedo=mix(albedo,vec3(.66,.45,.276)*(.55+.8*grain.b),peeled*.79);
  }
  rough=.68-.18*grain.b+.23*peeled;
  shine=.27-.11*peeled;
 } else if (kind==5) {
  vec4 oxide=texture(finish,plane*.53);
  albedo*=.76+.27*oxide.a+.17*oxide.r;
  if (SURFACE_QUALITY>0) {
   vec4 chip=texture(patina_map,plane*.45);
   float scrub=smoothstep(.68,.84,.44*oxide.a+.56*chip.r);
   albedo=mix(albedo,vec3(.66,.51,.372)*(.81+.3*chip.a),scrub*.57*close);
   albedo*=1.-detail*(.35*chip.b+.16*(.5-chip.r));
  }
  rough=.76-.19*oxide.a-.12*wet;
 } else if (kind==6) {
  vec4 rock=texture(finish,plane*1.87);
  float pit=1.-smoothstep(.08,.29,rock.r+.18*(rock.a-.5));
  albedo*=.65+.34*rock.a+.23*rock.r-.26*pit;
  albedo*=vec3(.98,1.04,1.08);
  vec2 brick=vec2(UV.x,(height-.17)/.245);
  vec2 width=max(fwidth(brick),vec2(.006));
  vec4 erosion=vec4(.5,0.,0.,.5);
  if (SURFACE_QUALITY>0) {
   erosion=texture(patina_map,plane*.72);
   brick+=(rock.ar-.5)*vec2(.035,.092)+(erosion.ar-.5)*vec2(.04,.063);
  }
  brick.x+=.5*mod(floor(brick.y),2.)-.19;
  vec2 cell=floor(brick);
  float dye=fract(dot(fract(cell*vec2(.139,.367)),cell.yx+vec2(.77,2.31)));
  vec2 span=fract(brick);
  vec2 seam=min(span,1.-span);
  vec2 edge=1.-smoothstep(vec2(.0),width+vec2(.021,.045),seam);
  float joint=max(edge.x,edge.y);
  float relief=1.-smoothstep(.04,.45,max(width.x,width.y));
  float cavity=clamp(joint*relief+.53*pit+.33*erosion.g,0.,1.);
  albedo*=1.+relief*((dye-.5)*.31-.51*joint+.17*edge.y*step(.5,span.y));
  float moss=1.-smoothstep(.06,.53,height+.29*(erosion.r-.5)-.23*cavity);
  float growth=smoothstep(.48,.76,moss*.56+.51*erosion.r+.34*cavity);
  albedo=mix(albedo,vec3(.23,.258,.115)*(.39+.93*rock.a),growth*.83*close);
  albedo*=1.-.14*wet-.25*moisture*moss-.21*erosion.g-.18*pit;
  rough=.95-.22*wet-.14*moss*moisture;
 } else if (kind==7) {
  // Solid brass takes a dull green-brown tarnish, never orange iron rust.
  float tarnish=0.;
  if (SURFACE_QUALITY==2) { tarnish=smoothstep(.5,.85,texture(patina_map,plane*2.49).r)*detail; }
  albedo*=mix(vec3(1.),vec3(.41,.54,.47),tarnish);
  rough=.34+.38*tarnish;
  shine=.67-.34*tarnish;
 } else if (kind==8 || kind==9) {
  bool roof=kind==9;
  vec4 scars=vec4(.5,0.,0.,.5);
  // Independent corrosion on each slope, continuous across the cap.
  vec2 sheet=vec2(plane.x,-abs(plane.y));
  vec2 offset=vec2(.419,.27)*smoothstep(-.08,.08,plane.y);
  if (SURFACE_QUALITY>0) {
   // Stagger the scars along the rails. A row of thin pickets otherwise
   // samples nearly the same point in each repeat at the weld.
   vec2 steel=plane*vec2(1.68,1.36)+vec2(.18*plane.y,.32*plane.x)+variation;
   scars=texture(patina_map,roof ? sheet*vec2(.82,.46)+offset : steel);
  }
  float pit=1.-smoothstep(.18,.43,scars.a);
  float amount=.63*scars.r+.16*scars.g+.14*pit;
  if (roof) {
   float rib=abs(fract(sheet.x/.189+.5)-.5);
   float lap=1.-smoothstep(.013,.065,abs(fract(sheet.x/.945+.5)-.5));
   float eave=smoothstep(1.85,2.13,-sheet.y);
   float valley=1.-smoothstep(.03,.17,abs(rib-.16));
   amount+=.108*valley+.192*lap+.124*eave;
   albedo*=.86+.23*scars.a-.17*valley-.24*lap;
   if (SURFACE_QUALITY==2) {
    // Weathered fasteners on every second rib and their runoff tails.
    vec2 bolt=vec2(fract(sheet.x/.378+.5)-.5,fract((-sheet.y-.19)/.86+.5)-.5)*vec2(.378,.86);
    float dist=length(bolt);
    float ring=1.-smoothstep(.012,.044,dist);
    float trail=(1.-smoothstep(.0,.014,abs(bolt.x)))*step(.0,bolt.y)*(1.-smoothstep(.0,.37,bolt.y));
    amount+=detail*(.25*ring+.33*trail);
    albedo*=1.-detail*.65*ring;
    float scale=texture(finish,sheet*vec2(2.33,.4)+offset).a;
    amount+=.37*(scale-.47);
    albedo*=.8+.39*scale;
   }
  } else {
   float corner=rim(UV,half_span,.009);
   float splash=1.-smoothstep(.01,.34,height+.15*(scars.r-.5));
   amount+=.185*corner+.16*splash;
   albedo*=.8+.41*scars.a-.23*scars.g;
  }
  amount*=close;
  float rust=smoothstep(.48,.7,amount);
  albedo=oxidation(albedo,amount,pit,scars.a,scars.g);
  albedo*=1.-.22*wet-.14*moisture*rust;
  rough=mix(.48-.24*wet,.93-.14*wet,rust);
  shine=mix(.52,.13,rust);
 } else if (kind==11) {
  // Hand-formed ridge caps have no flat pan profile. Keep their curved
  // normals and let the same lichen creep across the overlaps.
  albedo*=.86;
  if (SURFACE_QUALITY>0) {
   vec4 cap=texture(patina_map,plane*.684);
   float lichen=smoothstep(.66,.87,cap.r+.13*cap.g);
   albedo*=.77+.35*cap.a-.21*cap.g;
   albedo=mix(albedo,vec3(.191,.208,.098),lichen*close*.79);
  }
  albedo*=1.-.23*wet;
  rough=.83-.39*wet;
 } else {
  albedo*=.85+.23*texture(finish,plane*.88).r;
 }
 ALBEDO=albedo;
 NORMAL=n;
 ROUGHNESS=clamp(rough,.15,1.);
 SPECULAR=shine;
}
