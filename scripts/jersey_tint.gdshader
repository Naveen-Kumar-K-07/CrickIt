shader_type canvas_item;
uniform vec4 team_color : source_color = vec4(1.0);
void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float hi = max(src.r,max(src.g,src.b));
	float lo = min(src.r,min(src.g,src.b));
	float neutral = (1.0-smoothstep(0.06,0.19,hi-lo))*smoothstep(0.22,0.55,hi);
	vec3 tint = src.rgb * mix(vec3(1.0),team_color.rgb,0.8);
	COLOR = vec4(mix(src.rgb,tint,neutral),src.a);
}
