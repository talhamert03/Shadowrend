// BOYALI ZEMİN: iki elle boyanmış döşeme (taban + taş yol) + tek maske.
// mask: R yol/meydan · G geniş halka (yol omzu, gölge) · B renk lekesi · A 1-gölet
// Yol taşları yüksekliğe göre tabanın içinden çıkar, altına sol-üst ışıktan ince gölge düşer.
// Işıksız; dört-altı doku okuması — düşük kademede de aynı görünüm (yalnız gölge örneği kapanır).
shader_type spatial;
render_mode unshaded, cull_back, specular_disabled;
#include "res://shaders/three_lit.gdshaderinc"
uniform vec4 arena = vec4(-2140.0, -2140.0, 4280.0, 4280.0);   // x0, y0, w, h
uniform sampler2D g_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D p_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform float g_size = 620.0;       // döşeme boyu (dünya birimi)
uniform float p_size = 330.0;
uniform bool organic = true;        // taban düzensiz (çim/toprak): iki dönüşle karışır, tekrar görünmez
uniform bool shade = true;          // yol kenarı gölgesi
uniform vec3 g_tone = vec3(0.72);   // sRGB çarpanlar
uniform vec3 p_tone = vec3(0.78);
uniform vec3 patch_tone = vec3(0.80, 0.84, 0.92);
uniform vec3 warm = vec3(1.06, 1.03, 0.97);   // geniş ışık havuzu / gölge havuzu
uniform vec3 cool = vec3(0.88, 0.92, 1.02);
uniform vec3 water = vec3(0.10, 0.22, 0.27);
varying vec2 v_uv;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = (wp.xz - arena.xy) / arena.zw;
}
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float stone(float m, float h) { return smoothstep(0.40, 0.60, m * 1.7 - 0.36 + (h - 0.5) * 0.85); }
void fragment() {
	vec2 w = v_uv * arena.zw;
	vec4 m = texture(mask, v_uv);
	float n = vnoise(w / 430.0 + 7.3) * 0.65 + vnoise(w / 170.0 + 2.1) * 0.35;
	// taban
	vec2 ug = w / g_size;
	vec3 c = texture(g_tex, ug, -0.6).rgb;
	if (organic) {
		vec2 u1 = mat2(vec2(0.799, 0.602), vec2(-0.602, 0.799)) * (w / (g_size * 1.23)) + vec2(0.31, 0.71);
		c = mix(c, texture(g_tex, u1, -0.6).rgb, smoothstep(0.40, 0.60, vnoise(w / 310.0)));
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c *= g_tone;
	c *= mix(vec3(1.0), patch_tone, smoothstep(0.35, 0.65, m.b + (l - 0.5) * 0.5));
	// yol omzu: taşa yaklaştıkça toprak koyulaşır
	vec4 p = texture(p_tex, w / p_size, -0.4);
	float k = stone(m.r, p.a);
	c *= 1.0 - 0.34 * smoothstep(0.06, 0.62, m.g);
	if (shade) {
		vec2 o = vec2(-7.0, -11.0);
		float k2 = stone(texture(mask, v_uv + o / arena.zw).r, texture(p_tex, (w + o) / p_size).a);
		c *= 1.0 - 0.5 * k2 * (1.0 - k);
	}
	// taş: kenar sırasında hafif aydınlık bordür
	vec3 pc = p.rgb * p_tone;
	pc *= 1.0 + 0.10 * smoothstep(0.40, 0.55, m.g) * (1.0 - smoothstep(0.62, 0.80, m.g));
	c = mix(c, pc, k);
	// gölet
	float pond = 1.0 - m.a;
	if (pond > 0.01) {
		float wv = vnoise(w / 46.0 + vec2(TIME * 0.35, -TIME * 0.22));
		vec3 wc = water * (0.85 + 0.5 * wv) + vec3(0.16, 0.22, 0.24) * smoothstep(0.80, 0.86, wv);
		c *= 1.0 - 0.45 * smoothstep(0.05, 0.4, pond);
		c = mix(c, wc, smoothstep(0.42, 0.52, pond));
	}
	c *= mix(cool, warm, smoothstep(0.25, 0.75, n));
	// ada kenarı (uçuruma bakan): içe doğru hafif gölge · ışıklı dudak · mürekkep çizgi
	vec2 eu = min(v_uv, 1.0 - v_uv) * arena.zw;
	float e = min(eu.x, eu.y);
	float aa = max(fwidth(e), 0.5);
	c *= mix(0.78, 1.0, smoothstep(10.0, 90.0, e));
	c = mix(c, c * 1.35 + vec3(0.06), smoothstep(5.0 - aa, 5.0 + aa, e) * (1.0 - smoothstep(11.0 - aa, 11.0 + aa, e)));
	c = mix(vec3(0.03, 0.025, 0.04), c, smoothstep(4.0 - aa, 4.0 + aa, e));
	ALBEDO = clamp(c, 0.0, 1.0);
}
