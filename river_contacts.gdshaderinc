// Return the horizontal components of an upward surface normal before
// normalization. delta is XZ relative to the disturbance (cell XY for rain).
// A positive strength tilts outwards, a negative one back towards the centre.
vec2 ring_tilt(vec2 delta, float strength) {
 return delta * (.115 * strength * inversesqrt(max(dot(delta,delta),.0004)));
}

// The near side of the keel can obscure its own screen-space reflection.
// Hold a soft contact shade against the tapered hull, even when moored.
uniform vec4 hull_a=vec4(0.,0.,0.,0.);
uniform vec4 hull_b=vec4(0.,0.,0.,0.);
float keel(vec2 p,vec4 hull){
 vec2 d=p-hull.xy;
 float axial=dot(d,hull.zw);
 float lateral=abs(dot(d,vec2(-hull.w,hull.z)));
 float width=.51*(1.-axial*axial*.112);
 return dot(hull.zw,hull.zw)*(1.-smoothstep(-.08,.28,lateral-width));
}
