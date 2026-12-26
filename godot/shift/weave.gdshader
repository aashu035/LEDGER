shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform vec3 dye : source_color;
varying vec3 p;
void vertex(){
	p=VERTEX;
}
void fragment(){
	vec2 uv=vec2(p.x+p.z*0.43,p.y);
	vec4 fabric=texture(fields,uv*2.6);
	float weave = 0.5 + 0.5 * sin(uv.y*880.0 + sin(uv.x*220.0)*2.4);
	weave=mix(weave,0.5,smoothstep(0.001,0.005,fwidth(uv.y)));
	float t = uv.y + 0.11 * sin(uv.x*13.0);
	float creases = sin(t*46.0 + fabric.r*0.68) * sin(t*21.0 + uv.x*18.0);
	float strain = 0.12 + 0.67 * exp(-abs(uv.y-1.06)*7.5);
	ALBEDO = dye * (0.81 + fabric.g*0.27 + weave*0.085 + strain*creases*0.19);
	ROUGHNESS=0.92;
	SPECULAR=0.19;
	RIM=0.15;
	RIM_TINT=0.8;
	NORMAL = normalize(NORMAL + vec3(fabric.b-0.5, fabric.a-0.5,0.0)*0.21 + vec3(0.0,strain*creases*0.12,0.0));
}
