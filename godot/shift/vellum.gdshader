shader_type canvas_item;
render_mode unshaded;
uniform float shade = 1.0;
uniform bool rain = false;
uniform bool ending = false;
uniform float seconds = 0.0;
float grain(vec2 p) {
	vec3 q = fract(p.xyx*vec3(0.1031,0.103,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec4 pixel = texture(TEXTURE,UV);
	float fade = smoothstep(0.12,0.57,UV.x);
	if(ending) fade = smoothstep(0.18,0.38,UV.x);
	float edge = smoothstep(0.28,0.77,length(UV-vec2(0.55,0.45)));
	float base = 1.0 - 0.35*edge - 0.49*smoothstep(0.76,1.04,UV.y);
	vec3 tint = pixel.rgb*base;
	if(rain && UV.x>0.55){
		vec2 p = vec2((UV.x+0.055*UV.y)*194.0,UV.y*1.37);
		p.y -= seconds*(1.12+grain(vec2(floor(p.x))));
		float streak = smoothstep(0.29,0.49,fract(p.x))*(1.0-smoothstep(0.49,0.65,fract(p.x)));
		streak *= max(0.0,1.0-abs(fract(p.y)-0.5)*15.0);
		tint += vec3(0.12,0.16,0.19)*streak*step(0.71,grain(floor(p)))*smoothstep(0.64,0.95,UV.x);
	}
	vec3 ink = vec3(0.036,0.032,0.035);
	tint = mix(ink,tint,1.0-(1.0-fade)*shade*0.88);
	COLOR = vec4(tint + (grain(floor(FRAGCOORD.xy))-0.5)*0.011,pixel.a);
}
