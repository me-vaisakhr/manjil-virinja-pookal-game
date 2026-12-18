shader_type spatial;
render_mode cull_disabled;

uniform sampler2D newspaper : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float spread = 0.0;
uniform float seconds = 0.0;

// Progress reaches the lower corner first. Geometry curls back just ahead of
// the ember line, before the print chars and the material tears away.
void vertex() {
 float ahead=length(vec2(UV.x,(1.0-UV.y)*0.70))-spread;
 float lift=1.0-smoothstep(0.0,0.26,abs(ahead));
 VERTEX.z+=lift*(0.026+0.009*sin(UV.x*16.0+seconds*5.0));
 VERTEX.y+=lift*0.017;
}
void fragment() {
 float d=length(vec2(UV.x,(1.0-UV.y)*0.70));
 float fibre=sin(UV.x*97.0+sin(UV.y*117.0))*0.007+sin(UV.y*40.0-UV.x*22.0)*0.012;
 float edge=d-spread+fibre+0.023*sin(19.0*UV.x+13.0*UV.y);
 if (edge<0.0) { discard; }
 vec2 uv=FRONT_FACING ? UV : vec2(1.0-UV.x,UV.y);
 vec3 printed=texture(newspaper,uv).rgb;
 vec3 charred=mix(vec3(0.017,0.011,0.009),vec3(0.34,0.14,0.04),smoothstep(0.035,0.1,edge));
 ALBEDO=mix(charred,printed,smoothstep(0.065,0.16,edge));
 ROUGHNESS=0.98;
 float glow=(1.0-smoothstep(0.0,0.029,edge))*(1.0+0.36*sin(26.0*seconds+UV.y*59.0));
 EMISSION=vec3(2.65,0.38,0.016)*glow+printed*0.105;
}
