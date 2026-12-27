shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D scene_tex : hint_screen_texture,filter_linear,repeat_disable;
uniform float strength=.0018;
void fragment(){
 vec2 p=UV-.5;
 float mask=(1.-smoothstep(.10,.49,abs(p.x)))*smoothstep(.0,.23,UV.y)*(1.-smoothstep(.64,1.,UV.y));
 float rise=TIME*3.2;
 float bend=sin(UV.y*29.+rise+sin(UV.x*11.-rise*.7))*.65+sin(UV.y*53.+rise*1.47)*.35;
 vec2 offset=vec2(bend,sin(UV.x*18.+UV.y*7.+rise)*.24)*strength*mask;
 ALBEDO=texture(scene_tex,clamp(SCREEN_UV+offset,vec2(.001),vec2(.999))).rgb;
 ALPHA=mask*.77;
}
