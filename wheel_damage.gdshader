shader_type spatial;
render_mode cull_disabled;
uniform float radius;
uniform float drop;
varying float flex;

void vertex() {
 // The axle is mesh X. Project world down into its rolling plane so the
 // compressed patch stays on the road as the wheel steers and spins.
 vec3 down = normalize(vec3(0.0,-MODEL_MATRIX[1].y,-MODEL_MATRIX[2].y));
 float height = dot(down,VERTEX);
 float limit = radius-drop;
 float load = drop/max(radius,0.01);
 flex = smoothstep(limit-0.32*radius,limit+drop*0.4,height)*load;
 // The sidewalls fold outwards while the tread lies flat. Keep the
 // centre and bead attached to the rigid alloy wheel.
 VERTEX.x *= 1.0+flex*1.63;
 // Shorten the sidewall continuously between the rim and the shoulder.
 // A simple plane clip pushes the ivory stripe right into the asphalt.
 float bead = radius*0.61;
 float shoulder = radius-drop*0.32;
 float span = clamp((height-bead)/(shoulder-bead),0.0,1.0);
 float compressed = mix(bead,limit,span);
 VERTEX -= down*max(0.0,height-compressed);
 if (!OUTPUT_IS_SRGB) COLOR.rgb = mix(pow((COLOR.rgb+vec3(0.055))/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(0.04045)));
}
void fragment() {
 ALBEDO = COLOR.rgb*(1.0-flex*0.63);
 ROUGHNESS = 0.98;
 SPECULAR = 0.29;
}
