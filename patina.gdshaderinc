// Linear, tileable data. R flaking, G rain tracks, B hairline fissures,
// A pitted relief. No screen-space sampling or per-building textures.
uniform sampler2D patina_map : filter_linear_mipmap, repeat_enable;
uniform float damp = 0.0;
varying vec2 half_span;
varying vec2 variation;
varying float exposure;

// Positive distance from the nearest quad edge, in metres. Curvature
// and cavity are approximated from the actual profile of the joinery.
// Projected ends and corners wear first. Recessed shoulders trap dirt.
float rim(vec2 uv, vec2 half_size, float radius) {
 vec2 d = max(half_size - abs(uv),vec2(0.));
 float valid = step(.001,min(half_size.x,half_size.y));
 return valid * (1. - smoothstep(.0,radius,min(d.x,d.y)));
}

vec3 oxidation(vec3 paint, float amount, float pit, float flakes, float runoff) {
 // Red oxide over older brown scale, with a thin dark undercut.
 vec3 scale = mix(vec3(.216,.103,.065),vec3(.58,.252,.136),
                  clamp(1.04*flakes-.59*pit-.66*runoff,0.,1.));
 float border = smoothstep(.45,.62,amount);
 float through = smoothstep(.57,.70,amount);
 return mix(paint*(1.-.37*border),scale*(.70+.29*flakes-.4*pit),through);
}
