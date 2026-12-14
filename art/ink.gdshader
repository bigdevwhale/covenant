shader_type canvas_item;
render_mode unshaded;

// Soften saturated pigments in the painted atlases while keeping ink and type crisp.
void fragment() {
	vec3 rgb = COLOR.rgb;
	float chroma = max(max(rgb.r,rgb.g),rgb.b) - min(min(rgb.r,rgb.g),rgb.b);
	float green = smoothstep(0.018,0.18,rgb.g - rgb.r) * smoothstep(0.03,0.29,rgb.g - rgb.b);
	float cyan = smoothstep(0.08,0.45,min(rgb.g,rgb.b) - rgb.r);
	float violet = smoothstep(0.08,0.36,min(rgb.r,rgb.b)-rgb.g);
	float luma = dot(rgb,vec3(0.299,0.587,0.114));
	float amount = smoothstep(0.14,0.69,chroma) * (0.32 + violet*0.36);
	amount = max(amount, max(0.89*green,0.68*cyan));
	vec3 paper = mix(vec3(1.02,0.98,0.90),vec3(0.86,0.85,0.73),green);
	COLOR.rgb = mix(rgb, paper*luma, amount);
}
