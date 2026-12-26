shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform sampler2D skyline : source_color, repeat_disable, filter_linear_mipmap;
varying vec3 sphere;

void vertex(){
	sphere = NORMAL;
}
void fragment(){
	// Trace through both interfaces of a unit glass bead. Preserve the
	// vertical of the captured scene even as the wrist pronates.
	vec3 n=normalize(NORMAL);
	vec3 eye=normalize(VIEW);
	float cosine=clamp(dot(n,eye),0.0,1.0);
	vec3 inside=refract(-eye,n,1.0/1.51);
	vec3 exit_point=normalize(n-2.0*dot(inside,n)*inside);
	vec3 beyond=refract(inside,-exit_point,1.51);
	vec2 film=vec2(0.45,0.56)+beyond.xy*vec2(-0.46,0.55);
	film.x+=0.047*sin(TIME*0.49);
	vec2 uv=sphere.xy*0.37+sphere.z*vec2(0.23,-0.15);
	vec4 layer=texture(fields,uv+vec2(0.031,-0.046)*TIME);
	vec4 inner=texture(fields,uv.yx*0.89+vec2(0.05,0.023)*TIME+layer.ba*0.06);
	float strand=pow(max(0.0,1.0-abs(layer.r+inner.r-1.0)),24.0);
	vec3 city=texture(skyline,film+0.017*layer.ba).rgb;
	float fresnel=0.04+0.96*pow(1.0-cosine,3.0);
	vec3 reflection=reflect(-eye,n);
	vec2 windows=reflection.xy;
	float glint=exp(-pow(length((windows-vec2(-0.4,0.52))*vec2(3.5,6.8)),2.0));
	float light=pow(max(0.0,dot(n,normalize(vec3(0.29,-0.67,0.69)))),16.0);
	float rings=exp(-abs(cosine-0.32)*27.0);
	vec3 amber=pow(max(city,vec3(0.0)),vec3(2.12))*vec3(0.95,0.71,0.46);
	amber+=vec3(0.11,0.041,0.006)*strand+vec3(0.036,0.017,0.012);
	vec3 spec=mix(vec3(0.13,0.066,0.038),vec3(0.55,0.69,0.77),smoothstep(-0.9,0.72,n.y));
	ALBEDO=mix(amber,spec,fresnel)+vec3(1.0,0.57,0.14)*(0.83*light+0.2*rings)+vec3(glint)*1.08;
}
