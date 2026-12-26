shader_type canvas_item;
render_mode unshaded;
uniform float pulse = 0.0;
uniform float injury = 0.0;
float hash(vec2 q) { return fract(sin(dot(q,vec2(13.21,72.44)))*4322.71); }
float droplets(vec2 p) {
	vec2 i = floor(p);
	vec2 v = fract(p)-0.5;
	v += (vec2(hash(i),hash(i+8.0))-0.5)*0.45;
	v.y *= 0.65;
	float r = pow(hash(i+17.0),3.0)*0.19;
	return (1.0-smoothstep(r,r+0.009,length(v)))*step(0.01,r);
}
void fragment() {
	float dist = length((UV-vec2(0.53,0.47))*vec2(1.1,1.0));
	float splatter = max(droplets(UV*vec2(15.0,9.0)), droplets(UV*vec2(43.0,23.0)));
	float stain = smoothstep(0.41,0.69,dist);
	COLOR = vec4(mix(vec3(0.22,0.013,0.01),vec3(0.56,0.041,0.027),pulse),
		clamp(0.21*pulse+stain*(pulse+injury*(0.12+1.4*splatter)),0.0,0.91));
}
