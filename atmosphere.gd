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
 float view_sun=max(dot(sunlight,d),0.);
 float view_moon=max(dot(moonlight,d),0.);
 float dawnline=1.0-smoothstep(.0,.45,h);
 float towards=pow(view_sun,4.);
 vec3 base=mix(horizon.rgb,zenith.rgb,pow(h,.49));
 base+=aureole.rgb*dusk*towards*dawnline*.185;
 // The skydome rotates about the north pole. A stereographic projection
 // avoids seams in the visible portion of the upper hemisphere.
 if(stars>.001 && h>.005){
  vec3 pole=vec3(.0,.17903,-.98384);
  vec3 r=d*cos(sidereal)+cross(pole,d)*sin(sidereal)+pole*dot(pole,d)*(1.-cos(sidereal));
  vec2 st=r.xy/(1.085-r.z);
  float faint=points(st)+.48*points(st*1.333+4.8);
  base+=lunar.rgb*faint*stars*smoothstep(.02,.34,h)*(1.-pow(view_moon,42.));
 }
 float sun_r=length(d-sunlight);
 float moon_r=length(d-moonlight);
 float moon_edge=1.-smoothstep(.021,.0235,moon_r);
 float sun_edge=1.-smoothstep(.0175,.0195,sun_r);
 float visible=smoothstep(-.019,.016,d.y);
 vec3 solar=aureole.rgb*(.19*pow(view_sun,18.)+.34*exp(-sun_r*13.)+.44*exp(-sun_r*42.));
 base+=visible*solar*(1.-.68*cloud)*(1.-dusk*.44);
 base=mix(base,aureole.rgb*2.25,visible*sun_edge);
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
 float billow=texture(vapour,uv*2.17+vec2(.08,.38+drift*.28)).r;
 float wisps=texture(vapour,uv*3.77+vec2(.42+drift*.54,.86)).r;
 float shape=.26*tall+.53*body+.155*billow+.055*wisps;
 float depth=shape+cloud*.34;
 float vapour_alpha=smoothstep(.52,.641,depth);
 float edge_sample=texture(vapour,uv+sunlight.xz*.012).r;
 float wrap=clamp(.42+(body-edge_sample)*1.9+(shape-.556)*1.85,.0,1.);
 float rim=1.-smoothstep(.55,.665,depth);
 vec3 puffs=mix(windward.rgb,leeward.rgb,wrap);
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
 var noise=FastNoiseLite.new()
 noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 noise.seed=1984
 noise.frequency=.0103
 noise.fractal_octaves=5
 noise.fractal_gain=.52
 var tile=noise.get_seamless_image(512,512,false,false,.275)
 tile.generate_mipmaps()
 sky_material=ShaderMaterial.new()
 sky_material.shader=Shader.new()
 sky_material.shader.code=SKY_SOURCE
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
 var change=dt*STEP*RATES[rate]
 wind_offset=fposmod(wind_offset+dt*(.0027+.0022*cloud),100000.)
 g.mins+=change
 if g.mins>=1440.:
  g.day+=floori(g.mins/1440.)
  g.mins=fposmod(g.mins,1440.)
  g.message("Kadavu    ·    Day %d     ·     Midnight"%g.day,3.)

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
 # Let the shower close smoothly across midnight, while preserving the
 # afternoon timings used by the tea errands and farm simulation.
 var t=fposmod((g.mins-947.)*(1420./1440.),71.)
 cloud=smoothstep(0.,8.,t)*(1.-smoothstep(18.,28.,t))
 g.weather_amount=smoothstep(5.,9.,t)*(1.-smoothstep(16.,21.,t))
 var wet=g.weather_amount>.1
 if wet!=g.raining:
  g.raining=wet
  if wet and not g.rain.emitting:g.rain.emitting=true
  if g.ready_to_play and g.dialogue=="":g.message("The first drops are falling." if wet else "The shower is easing off.")
 g.rain.amount_ratio=g.weather_amount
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
 var blue=Color("132956").lerp(Color("387fbc"),daylight).lerp(Color("080f24"),night)
 var mist=Color("cc8c7e").lerp(Color("d5e5e9"),daylight).lerp(Color("253455"),night)
 var pale=Color("ecb7a5").lerp(Color("fff8e8"),daylight).lerp(Color("435276"),night)
 var shade=Color("766880").lerp(Color("9aaec2"),daylight).lerp(Color("151f39"),night)
 var lens=Color("fff4ca").lerp(Color("ff9e53"),sunset)
 blue=blue.lerp(Color("626e86").lerp(Color("121e36"),night),.81*cloud)
 mist=mist.lerp(Color("ffba84"),sunset*.82).lerp(Color("adbcc3").lerp(Color("273354"),night),cloud)
 pale=pale.lerp(Color("ffbd8b"),sunset*.81).lerp(Color("7c8a9b").lerp(Color("33405e"),night),cloud)
 shade=shade.lerp(Color("916374"),sunset*.74).lerp(Color("57657c").lerp(Color("18243c"),night),cloud)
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
 # Cross the horizon only when direct sunlight reaches zero. A single
 # shadow map is shared with the moon to limit the cost on mobile GPUs.
 var solar=smoothstep(-.026,.235,altitude)
 var moon_active=altitude<-.026
 var key=moon_axis if moon_active else sun_axis
 g.sun.basis=Basis.looking_at(-Vector3(key.x,maxf(.071,key.y),key.z).normalized(),Vector3.UP)
 g.sun.light_energy=(.236*night*moon_strength if moon_active else 1.58*solar)*(1.-cloud*.71)
 g.sun.light_color=Color("9fbfff") if moon_active else Color("ffe7c9").lerp(Color("ff9a56"),sunset).lerp(Color("c7d3db"),cloud*.78)
 g.env.ambient_light_color=Color("b0c6ff").lerp(Color("d7e7ff"),daylight).lerp(Color("8aa2d6"),night)
 ambient=(.352+.221*daylight-.103*night+.028*moon_strength*night)*(1.-cloud*.12)
 g.env.ambient_light_energy=ambient+.71*flash
 g.env.fog_density=.0043+.0058*cloud+.0025*rising
 g.env.fog_light_color=mist.lerp(Color("dedcbf"),.41*daylight*(1.-cloud))
 g.env.fog_sky_affect=.073+.19*cloud
 g.env.fog_sun_scatter=.19*daylight
 update_fill(g)
 for l in g.bulbs:l.light_energy=.1+2.53*g.darkening+.42*cloud
 lamps.update(g,g.darkening>.16 or g.raining)

func update_fill(g):
 g.lantern.light_energy=g.darkening*.86*g.switches.homes.night_fill(g) if g.darkening>0. else 0.
