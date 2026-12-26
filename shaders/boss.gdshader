shader_type canvas_item;
// Draws a glowing one-pixel outline around a dark boss sprite, and turns it white when it is hit.

uniform vec4 outline : source_color = vec4(0.6, 0.3, 1.0, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float lift : hint_range(0.0, 0.5) = 0.1; // brightens the black robe so its shape can be read

varying vec4 tint; // the node colour (modulate), so the sprite can still fade out

void vertex() {
	tint = COLOR;
}

uniform float shade : hint_range(0.0, 1.0) = 1.0; // darkens the body but not the outline

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float near = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	if (c.a < 0.5) {
		c = vec4(outline.rgb, near * outline.a);
	} else {
		c.rgb *= shade;
		c.rgb += outline.rgb * lift;
		c.rgb = mix(c.rgb, vec3(1.0), flash);
	}
	COLOR = c * tint;
}
