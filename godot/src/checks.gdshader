shader_type spatial;
uniform vec4 a : source_color = vec4(1.0);
uniform vec4 b : source_color = vec4(0.5);
uniform float size = 3.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(w.xz / size);
	ALBEDO = mix(a.rgb, b.rgb, mod(q.x + q.y, 2.0));
	ROUGHNESS = 0.8;
}
