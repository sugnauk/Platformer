shader_type canvas_item;
// Posterize + cheap edge outline for the chunky pixel look.
uniform float levels = 7.0;
uniform float outline = 0.22;

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = lum(c.rgb);
	vec2 px = TEXTURE_PIXEL_SIZE;
	float e = abs(l - lum(texture(TEXTURE, UV + vec2(px.x, 0.0)).rgb))
			+ abs(l - lum(texture(TEXTURE, UV + vec2(0.0, px.y)).rgb));
	vec3 col = floor(c.rgb * levels + 0.5) / levels;
	if (e > outline) {
		col *= 0.55;
	}
	COLOR = vec4(col, 1.0);
}
