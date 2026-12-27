shader_type spatial;
render_mode unshaded;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler2D skyline : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 ray = normalize(world - CAMERA_POSITION_WORLD);
	vec2 pane = world.zy;
	float dusk = smoothstep(0.85, 4.99, pane.y);
	vec4 mist = texture(fields,pane * 0.26);
	vec2 streaks = pane * vec2(2.5,0.41);
	streaks.y += 0.09 * TIME;
	vec4 streams = texture(fields,streaks);
	float rivulet = smoothstep(0.65,0.76,streams.r);
	vec2 uv = vec2(0.5 + pane.x * 0.041 + ray.z * 0.085,
			0.52 - (pane.y-1.76) * 0.114 - ray.y * 0.05);
	uv += (mist.ba - 0.5) * 0.023 + (streams.ba - 0.5) * rivulet * 0.028;
	vec3 view = texture(skyline,uv).rgb;
	vec3 colour = mix(view,vec3(dot(view,vec3(0.3,0.6,0.1))),0.45);
	vec3 veil = mix(vec3(0.095,0.154,0.19),vec3(0.34,0.61,0.82),dusk);
	// The setting sun is on the west bank, over the far end of the hall.
	float west = step(world.x,0.0);
	float glow = exp(-0.035*pow(abs(pane.x+2.3),2.0)-0.33*pow(abs(pane.y-2.75),2.0));
	vec3 horizon = mix(veil*0.68,vec3(0.95,0.49,0.22)*(0.32+glow),west);
	vec3 tint = mix(vec3(0.61,0.76,0.88),vec3(0.98,0.71,0.55),west);
	ALBEDO = colour*tint + horizon*(0.37+mist.r*0.55)+0.14*rivulet*streams.b;
}
