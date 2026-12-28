shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// A projected clock face and an open cylinder share the same radius.
// Drive every animation from combat time so pause freezes the warning.
uniform float charge = 0.0;
uniform bool band = false;
uniform bool curtain = false;
const vec3 flame = vec3(1.0, 0.28, 0.075);
const vec3 gilt = vec3(1.0, 0.79, 0.4);

float line(float d, float w) {
	return 1.0-smoothstep(w, w+max(0.001, fwidth(d)),abs(d));
}

void fragment() {
	vec3 light;
	if (band) {
		// Counter-rotating graduations converge as the strike approaches.
		float v = (UV.y-0.5)*2.0;
		float u = UV.x*10.0;
		float a = abs(v);
		float sweep = fract(u*6.0+sign(v)*charge*8.0);
		float diamond = abs(fract(u)-0.5)*2.0+a*1.9;
		float hollow = line(diamond-0.77,0.027)+line(diamond-0.50,0.014);
		float scale = line(sweep-0.5,0.05)*smoothstep(0.44,0.56,a)*step(a,0.68);
		float rule = line(a-0.72,0.02)+line(a-0.79,0.01);
		float glow = exp(-9.0*abs(a-0.72))+exp(-6.0*abs(diamond-0.77));
		light = flame*(0.54*glow+rule)+gilt*(hollow+scale+line(diamond,0.13));
	} else if (curtain) {
		float h = 1.0-UV.y;
		float row = floor(UV.x*117.0);
		float seed = fract(sin(row*13.17)*4987.2);
		float t = fract(charge*(1.4+seed)+seed*7.0);
		float grain = abs(fract(UV.x*117.0)-0.5);
		float spark = (1.0-smoothstep(0.01,0.11,grain))*exp(-abs(t-h)*52.0);
		float strands = exp(-grain*19.0)*seed*seed;
		float veil = (0.11+strands*0.50)*exp(-h*3.7);
		float rim = line(h-0.04,0.003)+line(h-0.065,0.001);
		light = flame*(veil+rim*0.7)+gilt*(spark+strands*0.34);
		light *= 1.0-smoothstep(0.58,1.0,h);
	} else {
		vec2 p = UV*2.0-1.0;
		float r = length(p);
		float sector = atan(p.y,p.x)/TAU;
		float ticks = abs(fract(sector*60.0+0.5)-0.5);
		float marks = abs(fract(sector*12.0+0.5)-0.5);
		float minute = line(ticks,0.024)*step(0.88,r);
		float hour = line(marks,0.013)*step(0.78,r);
		float hand = line(r-mix(0.96,0.04,charge),0.012);
		light = flame*(line(r-0.97,0.019)+line(r-0.77,0.005)+0.16*r);
		light += gilt*(hand+0.8*hour+0.5*minute+line(r-0.73,0.002));
		light *= 1.0-smoothstep(0.99,1.0,r);
	}
	ALBEDO = light*(0.65+0.65*charge);
	ALPHA = 1.0;
}
