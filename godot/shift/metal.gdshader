shader_type spatial;
uniform sampler2D fields : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 base : source_color;
uniform float gloss;
uniform float metal;
uniform bool table;
uniform bool rigid_wear;
varying vec3 surface_axis;
varying vec3 surface_point;
varying vec3 world;
varying vec3 local;
varying vec3 axis;

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	local = VERTEX;
	axis = abs((MODEL_NORMAL_MATRIX * NORMAL));
	// Pin wear to each animated casting in metres, including scaled primitives.
	vec3 span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	surface_point = rigid_wear ? VERTEX*span : world;
	surface_axis = rigid_wear ? abs(NORMAL) : axis;
}
void fragment(){
	vec3 w = pow(surface_axis,vec3(6.0));
	w /= max(0.001, w.x + w.y + w.z);
	vec4 patch = texture(fields, surface_point.zy * 0.73) * w.x
		+ texture(fields,surface_point.xz * 0.73) * w.y + texture(fields,surface_point.xy * 0.73) * w.z;
	float patina = smoothstep(0.39,0.84,patch.r + 0.18 * (patch.g - 0.5));
	float oxide = metal * patina;
	vec3 tone = mix(base,base * vec3(0.38,0.58,0.65),oxide);
	float burnish = 0.0;
	if(table && w.y > 0.5) {
		float r = length(local.xz);
		float a = atan(local.z,local.x);
		float track = abs(fract(a * 15.27887) - 0.5);
		float engraved = (1.0-smoothstep(0.02,0.07+min(0.09,fwidth(track)),track)) * step(0.677,r) * step(r,0.735);
		engraved += 1.0 - smoothstep(0.001,0.004,min(abs(r-0.742),abs(r-0.668)));
		burnish = smoothstep(0.66,0.73,r);
		tone *= 1.0 - 0.75 * engraved;
		// Soft contact under the ledgers, seal, inset mechanism and raised rim.
		vec2 q=abs(local.xz-vec2(-0.55,0.01))-vec2(0.12,0.165);
		float dist=min(length(max(q,vec2(0.0))),length(local.xz-vec2(0.47,0.19))-0.055);
		dist=min(dist, min(0.80-r, r-0.37));
		tone *= 0.4+0.6*smoothstep(0.0,0.065,dist);
	}
	ALBEDO = tone * (0.90 + patch.g * 0.2);
	METALLIC = clamp(metal - oxide * 0.73 + burnish * 0.16,0.0,1.0);
	ROUGHNESS = clamp(1.0-gloss + oxide * 0.28 + (patch.g-0.5) * 0.32 - burnish * 0.12,0.22,0.96);
	vec3 bump = vec3((patch.ba - 0.5) * 0.24, (patch.g - 0.5) * 0.07);
	if (rigid_wear) {
		bump = (bump.zyx*w.x + bump.xzy*w.y + bump*w.z);
		bump = mat3(normalize(MODEL_MATRIX[0].xyz),normalize(MODEL_MATRIX[1].xyz),normalize(MODEL_MATRIX[2].xyz))*bump;
	}
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump,0.0)).xyz);
	// Approximate the tall window, mullions and warm strip reflected in brass.
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
	float sky = smoothstep(0.27,0.97,r.y);
	float window = smoothstep(0.82,0.98,dot(r,normalize(vec3(0.81,0.29,0.42))));
	window *= 0.37+0.63*smoothstep(0.17,0.5,abs(sin(r.z*21.0)));
	float lamp = exp(-abs(r.x+0.76)*14.0)*smoothstep(-0.3,0.18,r.y);
	EMISSION = (vec3(0.1,0.17,0.19)*sky+vec3(0.7,0.83,0.92)*window+
		vec3(1.0,0.72,0.42)*lamp)*METALLIC*(1.0-ROUGHNESS);
}
