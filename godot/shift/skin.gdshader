shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Red carries baked cavity. Green is the distal phalanx mask.
// BA packs the undeformed palm coordinates so the scars move with the skin.
uniform bool hand = false;
varying vec3 pos;
void vertex() {
	pos = VERTEX;
}

float spot(vec2 d, vec2 spread) {
	vec2 v = d / spread;
	return exp(-dot(v, v));
}

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 p = hand ? COLOR.ba - vec2(0.5) : pos.xy;
	float pore = grain(floor(p * (hand ? 720.0 : 1400.0)));
	vec3 skin = vec3(0.54,0.371,0.292);
	float polish = 0.0;
	if (hand) {
		// Broken leaf catches light on the pads, fading at the first crease.
		polish = smoothstep(0.14, 0.86, COLOR.g + 0.18 * (pore - 0.5));
		skin = vec3(0.522,0.378,0.325);
		// Creases and small folds stay in the undeformed palm coordinate frame.
		float t = p.y - 0.168 + 0.22*p.x + 1.9*p.x*p.x + 0.0011*sin(p.x*217.0);
		float life = p.x + 0.021 + 3.1*(p.y-0.132)*(p.y-0.132) - 0.40*(p.y-0.132);
		float lines = spot(vec2(p.x,t),vec2(0.061,0.0016)) + spot(vec2(life,p.y-0.117),vec2(0.0014,0.055));
		lines += spot(vec2(p.x,t-0.022-0.58*p.x),vec2(0.053,0.001));
		float ridges = sin(402.0*p.y+sin(91.0*p.x))*sin(184.0*p.x+sin(313.0*p.y));
		skin *= 1.0-0.28*lines+0.047*ridges;
		float crease = p.y - 0.13 - p.x * 0.36 - p.x * p.x * 3.0;
		float scar = spot(vec2(p.x - 0.005, crease), vec2(0.059,0.0022))
			+ spot(vec2(p.x + 0.014, crease + 0.022), vec2(0.032,0.0018));
		skin += scar * vec3(0.14,0.13,0.115);
		skin *= 0.96 + 0.06 * sin(p.y * 42.0 + p.x * 21.0);
		skin = mix(skin,vec3(0.96,0.59,0.19),polish);
		EMISSION = vec3(0.13,0.062,0.014) * polish * (0.63 + 0.24 * pore);
	} else {
		p.x = abs(p.x);
		float front = smoothstep(0.015,0.061,-pos.z);
		vec2 eye = p - vec2(0.0345,0.0);
		float socket = spot(eye,vec2(0.026,0.016));
		float brow = eye.y - 0.012 + 10.0 * pow(abs(eye.x - 0.003),2.0);
		float hair = spot(vec2(eye.x,brow),vec2(0.026,0.0042));
		float cheeks = spot(p - vec2(0.038,-0.023),vec2(0.024,0.019));
		float lips = spot(p - vec2(0.0,-0.07),vec2(0.027,0.009));
		float beard = smoothstep(0.04,0.077,-p.y + p.x * 0.43) * smoothstep(0.01,0.07,-pos.z);
		skin *= 1.0 - front * (0.32 * socket + hair * (0.85 + 0.18 * pore));
		skin += front * vec3(0.036,-0.029,-0.012) * cheeks;
		skin = mix(skin,vec3(0.14,0.11,0.09),beard * (0.29 + 0.30 * pore));
		skin = mix(skin,vec3(0.44,0.21,0.16),front * lips);
	}
	ALBEDO = skin * COLOR.r * (0.957 + 0.086 * pore);
	METALLIC = polish * 0.68;
	ROUGHNESS = mix(0.67, 0.32, polish) + (pore - 0.5) * 0.11;
	SPECULAR = hand ? 0.15 : 0.28;
}
