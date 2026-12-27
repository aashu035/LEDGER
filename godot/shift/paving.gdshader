shader_type spatial;
// Wet slate. Floor geometry is stationary, so the water film spans the tile joints.
uniform sampler2D fields : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 base : source_color;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

// Analytical reflection of the window bays on the two long walls.
// Broaden the mullions with distance. Omit moving objects from the approximation.
vec3 gallery(vec3 ray) {
	float t = (5.3-sign(ray.x)*pos.x)/max(abs(ray.x),0.001);
	vec2 p = pos.zy + ray.zy*t;
	float z = abs(mod(p.x+1.5,3.0)-1.5);
	float width = clamp(0.015*t,0.025,0.24);
	float edge = min(1.16-z,2.03-abs(p.y-3.0));
	float mask = smoothstep(-width,width,edge)*(1.0-smoothstep(6.9,7.4,abs(p.x)));
	float frame = abs(mod(z+0.275,0.55)-0.275);
	float pane = mix(0.4,1.0,smoothstep(0.0,0.05+width,frame));
	return mask*pane*mix(vec3(1.0,0.56,0.26),vec3(0.41,0.71,0.92),step(0.0,ray.x));
}

void fragment() {
	vec2 p = pos.xz;
	vec4 film = texture(fields,p*0.135+vec2(0.11,0.03));
	vec4 grain = texture(fields,p*0.81+0.07*film.ba);
	vec4 veins = texture(fields,p*vec2(0.32,1.9)+0.09*film.ba);
	float pool = smoothstep(0.46,0.65,film.r+0.12*(grain.r-0.5)+0.08*(veins.r-0.5));
	float wear = 1.0-smoothstep(0.2,1.2,abs(p.x)+0.35*(film.r-0.5));
	float sheen = clamp(0.13+0.65*pool+0.2*wear,0.0,1.0);
	float chalk = 1.0-smoothstep(0.0,0.03+fwidth(veins.r),abs(veins.r-0.62));
	float col = length(abs(p)-vec2(1.72,1.87))-0.6;
	float ao = smoothstep(0.0,0.44,min(col,min(length(p)-0.58,5.06-abs(p.x))));
	ao *= smoothstep(0.0,0.25,abs(length(p-vec2(1.65,-6.35))-0.34));
	vec2 bump = (grain.ba-0.5)*mix(0.29,0.075,sheen)+(veins.ba-0.5)*0.052;
	vec3 n = normalize(NORMAL + (VIEW_MATRIX*vec4(bump.x,0.0,bump.y,0.0)).xyz);
	NORMAL = n;
	vec3 ray = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.0)).xyz;
	float grazing = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
	float contact = mix(0.34,1.0,ao);
	ALBEDO = base*(0.57+0.56*grain.r+0.32*veins.r+0.10*chalk)*(1.0-0.27*sheen)*contact;
	METALLIC = 0.025;
	ROUGHNESS = clamp(0.58-0.39*sheen+0.22*(grain.g-0.5),0.14,0.72);
	EMISSION = gallery(ray)*(0.07+0.7*grazing)*(0.16+0.92*sheen)*contact;
}
