extends RefCounted

# Rain is an overlay on the original panes, not a camera mask. Coordinates
# are in metres in each pane's own rest frame. The moving doors have their
# own origin. No particles, new viewports or copies of the screen are needed.
# Front half width, lower/upper edge, minimum forward Z of the windscreen.
const Wipers=preload("res://windscreen.gd")
const SCREENS=Wipers.SCREENS
const WATER="""shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 pane=vec4(.61,.705,1.149,.46);
uniform bool side_pane=false;
uniform vec4 mount;
uniform float saturation=0.;
uniform float rain_rate=0.;
uniform float sec=0.;
uniform float sweep=0.;
uniform float daylight=1.;
uniform float airflow=0.;
varying vec3 pane_p;

void vertex(){
 pane_p=VERTEX;
}

// Three repeatable independent random samples per patch of glass.
vec3 droplet_noise(vec2 key) {
 vec3 p=fract(vec3(key.xyx)*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yxz+33.33);
 return fract((p.xxy+p.yzz)*p.zyx);
}

// A pale rim, a shaded centre and a sharp glint give depth without requiring
// a full-screen colour copy in every camera or reflection.
vec2 lens(vec2 q,float aa) {
 float d=length(q);
 float area=1.-smoothstep(.86-aa,1.+aa,d);
 float rim=smoothstep(.42,.94,d);
 vec2 h=q+vec2(.28,-.34);
 float glint=1.-smoothstep(.10,.34+aa,dot(h,h)*4.);
 float light=clamp(.065+.16*q.x-.29*q.y+rim*.52+glint,.016,1.);
 return vec2(light,area*(.33+.34*rim+.45*glint));
}
void fragment(){
 vec3 p=pane_p;
 bool front=!side_pane && p.z>pane.w && abs(p.x)<pane.x+.008;
 bool on_side=side_pane || (!front && abs(p.x)>pane.x+.06);
 vec2 uv=vec2(on_side ? p.z : p.x,p.y);
 float px=max(.00018,length(fwidth(uv))*.64);
 float film=saturation;
 if(front){
  float mid=mount.x*sign(p.x);
  vec2 spoke=vec2(p.x-mid,(p.y-mount.y)*mount.w);
  float span=mount.z;
  float rad=length(spoke);
  float theta=atan(spoke.x,spoke.y);
  // The rounded stroke runs out, returns and parks. At each point on
  // the windscreen use the most recent pass to let water build up again.
  float f=clamp((theta+1.415)/2.68,0.,1.);
  float touch=acos(1.-2.*f)*.15915494*.85;
  float since=min(fract(sweep-touch),fract(sweep-(.85-touch)));
  float sector=smoothstep(.15*span,.17*span,rad)*(1.-smoothstep(.97*span,span,rad))*
    smoothstep(-1.415,-1.385,theta)*(1.-smoothstep(1.235,1.265,theta));
  film*=1.-sector*(1.-smoothstep(.055,1.2,since)*.70);
 }
 // Dew drops nucleate and shed at different times, even at a standstill.
 vec2 cell=uv*vec2(36.,40.);
 vec3 r=droplet_noise(floor(cell));
 float life=fract(sec*(.25+r.x*.28)+r.z);
 float a=smoothstep(.0,.14,life)*(1.-smoothstep(.72,1.,life));
 float radius=.0013+.0031*r.z;
 vec2 d=(fract(cell)-.5-(r.xy-.5)*.58)/vec2(36.,40.);
 vec2 beads=lens(d/radius,min(.89,px/radius));
 beads.y*=a*smoothstep(.0,.36,film-r.x*.77)*.87;
 // Larger drops slide in winding tracks. Their tails break into small
 // satellite beads. Airflow trails side-window water towards the rear.
 vec2 q=uv;
 if(on_side)q.x-=q.y*.55*airflow;
 vec3 lane=droplet_noise(vec2(floor(q.x*14.),91.));
 float flow=sec*(.34+.38*lane.x+.15*rain_rate)+lane.y*9.;
 q.y+=flow+.055*sin(flow*5.);
 vec2 grid=q*vec2(14.,2.55);
 vec3 z=droplet_noise(floor(grid));
 float bend=(z.x-.5)*.58+.054*sin(uv.y*67.+lane.x*48.);
 vec2 path=(fract(grid)-vec2(.5+bend,.137))/vec2(14.,2.55);
 float size=.0031+z.z*.0038;
 vec2 film_drop=lens(path*vec2(1.,.73)/size,min(.79,px/size));
 float tail=1.-smoothstep(.0007,.0024+px,abs(path.x));
 tail*=smoothstep(.001,.009,path.y)*(1.-smoothstep(.013,.128,path.y));
 tail*=.21+.23*sin(path.y*269.+z.y)+.27;
 film_drop.y=max(film_drop.y,tail*.54)*smoothstep(.0,.42,film-z.y*.83);
 float shine=mix(beads.x,film_drop.x,smoothstep(.005,.15,film_drop.y));
 vec3 wet=mix(vec3(.016,.025,.039),vec3(.90,.98,1.)*(.37+.63*daylight),shine);
 float opacity=max(beads.y,film_drop.y);
 ALBEDO=wet;
 ALPHA=clamp(opacity*smoothstep(.0,.14,saturation),0.,1.);
}
"""
var material=ShaderMaterial.new()
var side:ShaderMaterial
var attached=[]
var current
var water=0.
var travel=0.
var sec=0.

func _init():
 material.shader=Shader.new()
 material.shader.code=WATER
 material.render_priority=2
 side=ShaderMaterial.new()
 side.shader=material.shader
 side.render_priority=2
 side.set_shader_parameter("side_pane",true)

func release():
 for part in attached:
  if is_instance_valid(part) and (part.material_overlay==material or part.material_overlay==side):
   part.material_overlay=null
 attached.clear()
 current=null

func mount(art):
 release()
 if not is_instance_valid(art):return
 var model=art.get_meta(&"fleet_key","")
 if not SCREENS.has(model):return
 current=art
 var area=SCREENS[model]
 # Autos have a lower body mounting than the other models.
 var offset=art.get_node("Body").position
 area.y-=offset.y
 area.z-=offset.y
 area.w-=offset.z
 material.set_shader_parameter("pane",area)
 var pivot=Wipers.pivot(model)
 pivot.y-=offset.y
 material.set_shader_parameter("mount",pivot)
 var parts=art.get_meta(&"paint_parts")
 # Owner overrides only. Never write to the shared, cached dry glass.
 for path in parts:
  if not path.ends_with("/glass"):continue
  var part=parts[path]
  if is_instance_valid(part) and part.material_overlay==null:
   part.material_overlay=material if path=="Body/glass" else side
   attached.append(part)

func tick(g,dt:float):
 var rate=clampf(g.weather_amount,0.,1.)
 water=move_toward(water,rate,dt*(1.75 if rate>water else .23))
 if rate>.09:
  travel=fposmod(travel+dt*lerpf(.32,1.06,rate),1.)
 elif travel>0.:
  travel+=dt
  if travel>=1.:travel=0.
 Wipers.drive(travel)
 var art=null
 if g.mode=="jeep":art=g.jeep_art
 elif g.mode=="drive":art=g.loan.art
 elif g.mode=="bus":art=g.bus_art
 elif g.mode=="ride" and g.ride:art=g.ride.art
 if not is_instance_valid(art) or water<=0.:
  if not attached.is_empty():release()
  if water<=0.:
   sec=0.
  return
 if current!=art:mount(art)
 if current==null:return
 sec+=dt
 var wind=clampf(absf(g.speed)/19.,0.,1.)
 for mat in [material,side]:
  mat.set_shader_parameter("saturation",water)
  mat.set_shader_parameter("rain_rate",rate)
  mat.set_shader_parameter("sec",sec)
  mat.set_shader_parameter("daylight",g.atmosphere.daylight)
  mat.set_shader_parameter("airflow",wind)
 material.set_shader_parameter("sweep",travel)
