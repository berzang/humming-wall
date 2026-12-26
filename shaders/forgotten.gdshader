shader_type canvas_item;
// People who have forgotten who they are lose their colour. grey: 1 = forgotten, 0 = remembers again.

uniform float grey : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float light = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(COLOR.rgb, vec3(light) * vec3(0.8, 0.9, 1.15), grey * 0.85);
}
