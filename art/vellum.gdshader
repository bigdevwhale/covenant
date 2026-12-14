shader_type canvas_item;
render_mode unshaded;

uniform vec2 extent;
uniform vec4 tint : source_color;
uniform float ember = 1.0;

vec2 cloud_uv(vec2 p) {
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return (floor(p)+f+0.5)/256.0;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = (uv-0.5)*extent/min(extent.x,extent.y);
	float grain = texture(TEXTURE,uv*extent/256.0).r;
	vec2 q = p*vec2(4.,6.);
	float fog = texture(TEXTURE,cloud_uv(q)).r*0.55+texture(TEXTURE,cloud_uv(q*2.7)).r*0.3+texture(TEXTURE,cloud_uv(q*6.6)).r*0.15;
	float mist = smoothstep(0.69,0.96,fog);
	vec3 dye = mix(vec3(0.052,0.035,0.055),tint.rgb*vec3(0.208,0.176,0.154),mist);
	float fire = exp(-length(vec2(p.x,p.y+0.34))*2.35);
	dye += tint.rgb*vec3(0.28,0.154,0.106)*fire*ember;
	float ridge = uv.y + 0.39*abs(uv.x-0.5)+0.4*(fog-0.82);
	dye *= 1.0-0.22*smoothstep(0.72,0.73,ridge)-0.25*smoothstep(0.87,0.88,ridge);
	vec2 edge = min(uv,1.0-uv);
	float v = smoothstep(0.,0.21,min(edge.x,edge.y));
	dye *= (0.50+0.50*v);
	dye += (grain-0.82)*0.17;
	COLOR = vec4(dye,1.0);
}
