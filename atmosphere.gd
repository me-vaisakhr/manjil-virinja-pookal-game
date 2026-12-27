extends RefCounted

# Angles and illumination all come from the village clock. East is +X,
# north is -Z. The summer arc is an artistic approximation for Kerala.
const RATES=[1.,6.,30.]
const LATITUDE=.18
const DECLINATION=.399
const NOON=744.
const STEP=.24
var rate=0
var sky_material:ShaderMaterial
var lamps=preload("res://running_lamps.gd").new()
var daylight=1.
var cloud=0.
var night=0.
var star_gain=0.
var wind_offset=0.
var sun_axis=Vector3.UP
var moon_axis=Vector3.DOWN
var compact=false
var air=preload("res://air_volume.gd").new()
var interior_gain=0.
var outdoor_exposure=.98

# Change the workload with a uniform. Switching the preset or entering
# a busy street never needs a new shader, texture or render target.
func set_compact(value:bool):
 if value==compact:return
 compact=value
 air.compact=value
 if air.panel and value:air.panel.hide()
 if sky_material:sky_material.set_shader_parameter("compact",value)

const SKY_SOURCE="""shader_type sky;
uniform vec3 sunlight;
uniform vec3 moonlight;
uniform float sidereal;
uniform float dusk;
uniform float daylight;
uniform float night;
uniform float cloud;
uniform float drift;
uniform float stars;
uniform bool compact=false;
uniform vec2 strike;
uniform float flash=0.;

uniform vec4 zenith:source_color;
uniform vec4 horizon:source_color;
uniform vec4 windward:source_color;
uniform vec4 leeward:source_color;
uniform vec4 aureole:source_color;
uniform vec4 lunar:source_color;
uniform sampler2D vapour:repeat_enable, filter_linear_mipmap;

float grain(vec2 v){
 vec3 p=fract(vec3(v.x,v.y,v.x)*vec3(.1031,.11369,.13787));
 p+=dot(p,p.yzx+19.19);
 return fract((p.x+p.y)*p.z);
}
float points(vec2 uv){
 vec2 field=uv*138.0;
 vec2 cell=floor(field);
 float r=grain(cell);
 vec2 delta=fract(field)-.19-.62*vec2(grain(cell+7.1),grain(cell+5.7));
 float bright=smoothstep(.961,1.0,r);
 float dot0=1.0-smoothstep(0.,.15+.061*bright,length(delta));
 return dot0*dot0*bright;
}
float fracture(float scale, float h){
 float t=h*scale;
 vec2 key=vec2(floor(t),strike.y*65.);
 return mix(grain(key),grain(key+vec2(1.,0.)),fract(t))-.5;
}
void sky(){
 vec3 d=EYEDIR;
 float h=max(d.y,0.);
 float mu=clamp(dot(sunlight,d),-1.,1.);
 float view_sun=max(mu,0.);
 float view_moon=max(dot(moonlight,d),0.);
 float dawnline=1.0-smoothstep(.0,.45,h);
 float towards=view_sun*view_sun;
 towards*=towards;
 // Analytic single-scattering approximation. Normalized Rayleigh phase
 // and forward Mie lobe (Henyey-Greenstein, g=.76). The sun angle drives
 // both the warm, humid horizon and the cooler sky away from the sun.
 float rayleigh=.75*(1.+mu*mu);
 float ratio=.0576/(1.5776-1.52*mu);
 float mie=ratio*sqrt(ratio);
 float clear_air=(1.-cloud*.91)*smoothstep(-.16,.04,sunlight.y);
 float slope=sqrt(h);
 vec3 base=mix(horizon.rgb,zenith.rgb,slope);
 base+=vec3(.025,.058,.114)*rayleigh*daylight*clear_air*slope;
 float warmth=dusk*(1.-cloud*.86);
 vec3 belt=mix(vec3(.69,.38,.44),aureole.rgb,.25+.75*towards);
 base=mix(base,belt,warmth*dawnline*(.23+.52*towards));
 base+=aureole.rgb*clear_air*(.46*mie+.18*towards*dawnline);
 // The skydome rotates about the north pole. A stereographic projection
 // avoids seams in the visible portion of the upper hemisphere.
 if(stars>.001 && h>.005){
  vec3 pole=vec3(.0,.17903,-.98384);
  vec3 r=d*cos(sidereal)+cross(pole,d)*sin(sidereal)+pole*dot(pole,d)*(1.-cos(sidereal));
  vec2 st=r.xy/(1.085-r.z);
  float faint=points(st);
  if(!compact){faint+=.48*points(st*1.333+4.8);}
  base+=lunar.rgb*faint*stars*smoothstep(.02,.34,h)*(1.-pow(view_moon,42.));
 }
 float sun_r=length(d-sunlight);
 float moon_r=length(d-moonlight);
 float moon_edge=1.-smoothstep(.021,.0235,moon_r);
 float sun_edge=1.-smoothstep(.0175,.0195,sun_r);
 float visible=smoothstep(-.019,.016,d.y);
 base+=visible*aureole.rgb*clear_air*.53*exp(-sun_r*38.);
 base=mix(base,aureole.rgb*2.25,visible*sun_edge*(1.-cloud*.98));
 if(night>.001){
  vec3 ortho=normalize(cross(moonlight,vec3(0.,1.,0.)));
  vec3 tangent=normalize(cross(ortho,moonlight));
  vec2 disk=vec2(dot(d,ortho),dot(d,tangent))/.022;
  float z=sqrt(max(0.,1.-dot(disk,disk)));
  vec3 normal=ortho*disk.x+tangent*disk.y-z*moonlight;
  float phase=smoothstep(-.13,.1,dot(sunlight,normal));
  float maria=texture(vapour,disk*.178+.02).r;
  float detail=clamp(.53+.21*z+.37*maria,.54,1.);
  base+=lunar.rgb*night*(.14*exp(-moon_r*13.)+.13*exp(-moon_r*37.));
  base=mix(base,lunar.rgb*detail*(.13+.94*phase),moon_edge*night*visible);
 }
 // Two wind speeds and a displaced sample into the cloud give a darker
 // underside and a narrow sunlit rim. The horizon haze closes the far edge.
 vec2 plane=d.xz/(.078+h);
 vec2 uv=plane*.154+vec2(-drift,-drift*.24);
 float tall=texture(vapour,uv*.41+vec2(.13,.8)+vec2(drift*.038,0.)).r;
 float body=texture(vapour,uv).r;
 float wisps=texture(vapour,uv*2.17+vec2(.08,.38+drift*.28)).r;
 float shape=.26*tall+.53*body;
 float edge_sample=body;
 if(compact){
  shape+=.21*wisps;
 }else{
  shape+=.155*wisps;
  shape+=.055*texture(vapour,uv*3.77+vec2(.42+drift*.54,.86)).r;
  edge_sample=texture(vapour,uv+sunlight.xz*.012).r;
 }
 float depth=shape+cloud*.34;
 float vapour_alpha=smoothstep(.52,.641,depth);
 float wrap=clamp(.42+(body-edge_sample)*1.9+(shape-.556)*1.85,.0,1.);
 float rim=1.-smoothstep(.55,.665,depth);
 vec3 puffs=mix(windward.rgb,leeward.rgb,wrap);
 puffs+=aureole.rgb*warmth*towards*(.16+.38*rim);
 puffs+=mix(aureole.rgb*daylight,lunar.rgb*.27,night)*rim*(.095+towards*.42+view_moon*.13)*(1.-cloud*.85);
 puffs*=1.+cloud*(.17-.34*tall);
 float upper=smoothstep(.59,.88,tall+.12*wisps)*.38;
 float cover=mix(upper,1.,vapour_alpha)*smoothstep(-.011,.089,d.y);
 cover=mix(cover,1.,.58*cloud*smoothstep(-.07,.068,d.y));
 base=mix(base,puffs,cover);
 base=mix(horizon.rgb,base,smoothstep(-.023,.033,d.y));
 if(flash>.001){
  float front=dot(d.xz,strike);
  float side=dot(d.xz,vec2(-strike.y,strike.x));
  float x=side+.089*fracture(17.,h)+.036*fracture(59.,h)+.012*fracture(153.,h);
  float line=min(abs(x),abs(x+.31*max(0.,.23-h)+.017*fracture(72.,h))+.001);
  float jag=(1.-smoothstep(.0005,.0037,line))*smoothstep(.94,.985,front)*(1.-smoothstep(.22,.34,h))*smoothstep(.012,.09,h);
  float glow=pow(max(.0,front+.13*h),8.)*(.23+.68*body);
  base+=vec3(.65,.78,1.)*flash*(.075+glow+2.7*jag);
 }
 COLOR=base;
}"""

func install(g):
 var args=OS.get_cmdline_user_args()
 var small=OS.has_feature("mobile") or args.has("--phone") or args.has("--safe-gpu")
 var side=256 if small else 512
 var noise=FastNoiseLite.new()
 noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 noise.seed=1984
 noise.frequency=.0103*512./side
 noise.fractal_octaves=4 if small else 5
 noise.fractal_gain=.52
 var tile=noise.get_seamless_image(side,side,false,false,.275)
 tile.generate_mipmaps()
 sky_material=ShaderMaterial.new()
 sky_material.shader=Shader.new()
 sky_material.shader.code=SKY_SOURCE
 if not OS.has_feature("web") and small:compact=true
 sky_material.set_shader_parameter("compact",compact)
 sky_material.set_shader_parameter("vapour",ImageTexture.create_from_image(tile))
 sky_material.set_shader_parameter("lunar",Color("c6defc"))
 g.env.sky.radiance_size=Sky.RADIANCE_SIZE_64
 g.env.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
 g.env.sky.sky_material=sky_material

# The storm runs in real seconds. Accelerating the village clock must never
# accelerate flashes or change the interval between a bolt and its sound.
var storm_rng=RandomNumberGenerator.new()
var until_strike=1.1
var until_thunder=-1.
var flash_age=1.
var flash=0.
var ambient=.5
var distance_km=0.

func storm_tick(g,dt):
 if not sky_material:return
 if until_thunder>=0.:
  until_thunder-=dt
  if until_thunder<=0.:
   until_thunder=-1.
   var voice=g.loan.voice
   if voice.online and not voice.silenced(g):
    var inside=g.in_house or (g.travel_view and g.mode in ["drive","ride","bus","jeep"])
    voice.one("thunder",(.36 if inside else .69)/(1.+distance_km*.32),storm_rng.randf_range(.79,1.04))
 flash_age+=dt
 if g.weather_amount>.82:
  until_strike-=dt
  if until_strike<=0. and until_thunder<0.:
   distance_km=storm_rng.randf_range(.44,1.76)
   until_thunder=distance_km/.343
   until_strike=storm_rng.randf_range(10.,19.)
   var dir=-g.cam.global_basis.z
   var angle=atan2(dir.z,dir.x)+storm_rng.randf_range(-.46,.46)
   sky_material.set_shader_parameter("strike",Vector2(cos(angle),sin(angle)))
   flash_age=0.
 elif g.weather_amount<.11:until_strike=1.1
 if flash_age<.56 or flash>0.:
  flash=(1.-smoothstep(.045,.56,flash_age))*exp(-flash_age*5.)/(1.+.38*distance_km)
  sky_material.set_shader_parameter("flash",flash)
  g.env.ambient_light_energy=ambient+.71*flash

func advance(g,dt):
 # Exposure is inferred from the room and the illuminant. No readback of
 # the framebuffer. Eyes adjust more slowly entering a dim home than leaving.
 var target=1. if g.in_house else 0.
 if interior_gain!=target:
  var response=1.3 if g.in_house else 3.6
  interior_gain=lerpf(interior_gain,target,1.-exp(-dt*response))
  if absf(interior_gain-target)<.002:interior_gain=target
  apply_exposure(g)
 var change=dt*STEP*RATES[rate]
 wind_offset=fposmod(wind_offset+dt*(.0027+.0022*cloud),100000.)
 g.mins+=change
 if g.mins>=1440.:
  g.day+=floori(g.mins/1440.)
  g.mins=fposmod(g.mins,1440.)
  g.message("Kadavu    ·    Day %d     ·     Midnight"%g.day,3.)

func apply_exposure(g):
 g.env.tonemap_exposure=outdoor_exposure*(1.+interior_gain*(.16+.07*daylight))

func cycle_rate(g):
 rate=(rate+1)%RATES.size()
 g.message("Village clock   ×%d     ]   Change pace"%int(RATES[rate]),3.)

func label(g):
 var weather=("Rain" if rate else "Monsoon rain") if g.raining else ("Overcast" if cloud>.53 else "Fair")
 if g.weather_amount>.82:weather="Thunderstorm"
 var period="Dawn" if g.mins<NOON else "Dusk"
 if night>.58:period="Night"
 elif daylight>.92:period="Day"
 return weather+"  ·  "+period+("  ×%d"%int(RATES[rate]) if rate else "")

static func bearing(angle:float,declination:float):
 var pole=Vector3(0.,sin(LATITUDE),-cos(LATITUDE))
 var high=Vector3(0.,cos(LATITUDE),sin(LATITUDE))
 return (high*cos(angle)-Vector3.RIGHT*sin(angle))*cos(declination)+pole*sin(declination)

func update(g):
 if not sky_material:install(g)
 # Three passing weather fronts per game day. Use continuous time across
 # midnight. Milder fronts bring drizzle without lightning or a pitch closure.
 var hours=(g.day-1)*1440.+g.mins-947.
 var t=fposmod(hours,480.)*(71./480.)
 var strength=[.64,.89,.43,.77,.56,1.,.58,.48,.96][posmod(floori(hours/480.),9)]
 cloud=smoothstep(0.,8.,t)*(1.-smoothstep(18.,28.,t))*(.48+.52*strength)
 g.weather_amount=smoothstep(5.,9.,t)*(1.-smoothstep(16.,21.,t))*strength
 var wet=g.weather_amount>.1
 if wet!=g.raining:
  g.raining=wet
  if wet and not g.rain.emitting:g.rain.emitting=true
  if g.ready_to_play and g.dialogue=="":g.message("The first drops are falling." if wet else "The shower is easing off.")
 g.rain.amount_ratio=g.weather_amount*.68
 var hour=TAU*(g.mins-NOON)/1440.
 var date=g.day-1+g.mins/1440.
 var orbit=TAU*fposmod(date,29.53)/29.53
 sun_axis=bearing(hour,DECLINATION)
 moon_axis=bearing(hour+PI-orbit,-.33*cos(orbit))
 var altitude=sun_axis.y
 daylight=smoothstep(-.095,.198,altitude)
 night=1.-smoothstep(-.222,.019,altitude)
 star_gain=(1.-.93*cloud)*smoothstep(.34,.99,night)
 g.darkening=1.-smoothstep(-.128,.15,altitude)
 var sunset=smoothstep(-.146,-.008,altitude)*(1.-smoothstep(.028,.335,altitude))
 var rising=sunset if g.mins<NOON else 0.
 var moon_strength=smoothstep(.0,.42,moon_axis.y)*(.51+.49*cos(orbit))
 var blue=Color("172e64").lerp(Color("155493"),daylight).lerp(Color("050b1d"),night)
 var mist=Color("a77388").lerp(Color("c5dfec"),daylight).lerp(Color("233657"),night)
 var pale=Color("ecb7a5").lerp(Color("fff8e8"),daylight).lerp(Color("435276"),night)
 var shade=Color("766880").lerp(Color("9aaec2"),daylight).lerp(Color("151f39"),night)
 var lens=Color("fff5db").lerp(Color("ff9948"),sunset)
 var gold=sunset*(1.-cloud)
 var warm=Color("ff8644").lerp(Color("ffa35d"),rising)
 blue=blue.lerp(Color("626e86").lerp(Color("121e36"),night),.81*cloud)
 mist=mist.lerp(warm,sunset*.87).lerp(Color("99afc1").lerp(Color("273354"),night),cloud)
 pale=pale.lerp(Color("ffab65"),sunset*.94).lerp(Color("7c8a9b").lerp(Color("33405e"),night),cloud)
 shade=shade.lerp(Color("744866"),sunset*.81).lerp(Color("465669").lerp(Color("18243c"),night),cloud)
 sky_material.set_shader_parameter("sunlight",sun_axis)
 sky_material.set_shader_parameter("moonlight",moon_axis)
 sky_material.set_shader_parameter("sidereal",hour+TAU*date/365.25)
 sky_material.set_shader_parameter("daylight",daylight)
 sky_material.set_shader_parameter("stars",star_gain)
 sky_material.set_shader_parameter("night",night)
 sky_material.set_shader_parameter("dusk",sunset)
 sky_material.set_shader_parameter("cloud",cloud)
 sky_material.set_shader_parameter("drift",wind_offset)
 sky_material.set_shader_parameter("zenith",blue)
 sky_material.set_shader_parameter("horizon",mist)
 sky_material.set_shader_parameter("windward",pale)
 sky_material.set_shader_parameter("leeward",shade)
 sky_material.set_shader_parameter("aureole",lens)
 # Share the horizon and sun colour with the river and flooded paddies.
 # The alpha component carries the strength of warm reflections at dusk.
 var tint=Color(mist,gold)
 # Use the sky's own cloud texture and colours for reflections that leave
 # the viewport. The paddy ponds share one material.
 for surface in [g.water_mat,g.floodbeds[0].material_override if not g.floodbeds.is_empty() else null]:
  if not surface:continue
  surface.set_shader_parameter("sky_tint",tint)
  surface.set_shader_parameter("zenith",blue)
  surface.set_shader_parameter("cloud_light",pale)
  surface.set_shader_parameter("cloud_shade",shade)
  surface.set_shader_parameter("mist_cover",cloud)
  surface.set_shader_parameter("drift",wind_offset)
  surface.set_shader_parameter("moon_dir",moon_axis)
  if not surface.get_shader_parameter("vapour"):
   surface.set_shader_parameter("vapour",sky_material.get_shader_parameter("vapour"))
 # Cross the horizon only when direct sunlight reaches zero. A single
 # shadow map is shared with the moon to limit the cost on mobile GPUs.
 var solar=smoothstep(-.026,.225,altitude)
 var moon_active=altitude<-.026
 var key=moon_axis if moon_active else sun_axis
 g.sun.basis=Basis.looking_at(-Vector3(key.x,maxf(.071,key.y),key.z).normalized(),Vector3.UP)
 var lunar=.25*night*moon_strength*(1.-smoothstep(-.12,-.026,altitude))
 g.sun.light_energy=(lunar if moon_active else 1.48*solar)*(1.-cloud*.83)
 # Longer paths through the atmosphere remove the blue wavelengths first.
 var air_mass=1./maxf(.055,altitude+.055)-1.
 var beam=Color(1.,.975*exp(-.046*air_mass),.936*exp(-.115*air_mass))
 g.sun.light_color=Color("a5cbff") if moon_active else beam.lerp(Color("c1d0e1"),cloud*.84)
 g.env.ambient_light_color=Color("b2c7ff").lerp(Color("d6e9ff"),daylight).lerp(Color("92aee5"),night)
 ambient=(.34+.182*daylight-.09*night+.029*moon_strength*night)*(1.-cloud*.07)
 g.env.ambient_light_energy=ambient+.71*flash
 outdoor_exposure=.925+.115*(1.-daylight)+.05*night+.055*cloud
 apply_exposure(g)
 g.env.fog_density=.0025+.0068*cloud+.0021*rising+.0008*night
 g.env.fog_light_color=mist.lerp(Color("edc9aa"),.21*daylight*(1.-cloud))
 g.env.fog_sky_affect=.073+.19*cloud
 g.env.fog_sun_scatter=(.1*daylight+.26*gold)*(1.-cloud*.75)
 air.update(g,sun_axis,cloud,night,g.env.fog_light_color,lens,compact)
 update_fill(g)
 for l in g.bulbs:l.light_energy=.1+2.53*g.darkening+.42*cloud
 lamps.update(g,g.darkening>.16 or g.raining)

func update_fill(g):
 g.lantern.light_energy=g.darkening*.86*g.switches.homes.night_fill(g) if g.darkening>0. else 0.
