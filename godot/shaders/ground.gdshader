// render3d._buildGround — ÇİFT DOKULU ZEMİN (ışıksız MeshBasicMaterial + onBeforeCompile).
// macro × ((1-k) + k·detail/mid) · tekrar maskesi (0,383 ölçek) · makro değer gürültüsü.
shader_type spatial;
render_mode unshaded, cull_back, specular_disabled;
#include "res://shaders/three_lit.gdshaderinc"
uniform sampler2D macro : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 arena = vec4(-2140.0, -2140.0, 4280.0, 4280.0); // x0, y0, w, h
uniform float detail_rep = 1.0;
uniform float detail_k = 0.9;
uniform float detail_mid = 0.216;
uniform float detail_break = 0.0;
uniform float macro_k = 1.0;
// görünüm cilası (haritalar "çamur" durmasın): netlik · kabartma ışığı · renk tonlaması
uniform float sharp_bias = -0.45;   // doku örneklemede mip payı (eksi = daha net)
uniform float clarity = 0.32;       // mikro-kontrast (keskin − bulanık)
uniform float relief = 0.55;        // detay dokusundan kabartma ışığı (0 = kapalı, düşük kademe)
uniform float grade_sat = 1.14;
uniform float grade_con = 1.10;
uniform float grade_lift = 0.012;
uniform float grade_exp = 1.12;
// ── KATMANLI PBR ZEMİN (Poly Haven, CC0): splat maskesi R=yol G=meydan B=çamur A=1-gölet ──
// Her katman: renk + normal(GL) + yükseklik; geçişler yüksekliğe göre keskinleşir, taban katman
// iki ölçek/dönüşle karıştırılıp tekrar kırılır, normal haritası ay ışığıyla aydınlatılır.
uniform bool pbr = false;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2D g_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D g_nor : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D p_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D p_nor : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D q_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D q_nor : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D m_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D m_nor : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tiles = vec4(420.0, 300.0, 260.0, 520.0);   // dünya birimi: taban, yol, meydan, çamur
uniform float mood = 0.6;          // makro haritanın renk havası (0 = saf doku rengi)
uniform float pbr_light = 0.8;      // normal haritası ışığı
uniform float pbr_expo = 1.25;
uniform float paint_bias = 0.35;    // çim/çamur mip payı (artı = daha yumuşak, boyalı)
uniform float hue_keep = 0.22;      // palet eşlemesinde doku renginin korunan payı
uniform int pbr_dbg = 0;
// katman paletleri (sRGB, gölge · orta · ışık) — dünya başına pbr.json'dan
uniform vec3 p_pal0 = vec3(0.04, 0.045, 0.05); uniform vec3 p_pal1 = vec3(0.13, 0.145, 0.155); uniform vec3 p_pal2 = vec3(0.30, 0.33, 0.34);
uniform vec3 q_pal0 = vec3(0.04, 0.045, 0.05); uniform vec3 q_pal1 = vec3(0.125, 0.14, 0.15); uniform vec3 q_pal2 = vec3(0.28, 0.31, 0.32);
uniform vec3 m_pal0 = vec3(0.07, 0.055, 0.055); uniform vec3 m_pal1 = vec3(0.17, 0.13, 0.12); uniform vec3 m_pal2 = vec3(0.32, 0.25, 0.20);
uniform float ink = 0.12;
uniform vec3 rim_glow = vec3(0.0);  // yol/meydan kenarı kor ışıltısı (doğrusal, eklenir) — kül dünyası           // taş derzi mürekkep koyuluğu (0 = siyah)
uniform bool old_base = true;      // taban çim: eski çizgi roman detayı (true) / Poly Haven çimi (false)      // doku pozlaması (Poly Haven gün ışığı → gece mezarlığı)
varying vec2 v_uv;
// three UV'si (v yukarı) → Godot doku koordinatı (v aşağı)
vec2 tc(vec2 u) { return vec2(u.x, 1.0 - u.y); }
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_uv = vec2((wp.x - arena.x) / arena.z, 1.0 - (wp.z - arena.y) / arena.w);
}
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
// 3 duraklı palet rampası (sRGB): açıklık → gölge · orta · ışık
vec3 pal(float l, vec3 c0, vec3 c1, vec3 c2) {
	l = clamp((l - 0.12) / 0.6, 0.0, 1.0);
	return l < 0.5 ? mix(c0, c1, smoothstep(0.0, 0.5, l)) : mix(c1, c2, smoothstep(0.5, 1.0, l));
}
void fragment() {
	vec3 ms = texture(macro, tc(v_uv), sharp_bias).rgb;
	vec3 mb = texture(macro, tc(v_uv), 2.2).rgb;
	vec3 d = r3_lin(clamp(ms + (ms - mb) * clarity, 0.0, 1.0));
	vec2 du = tc(v_uv * detail_rep);
	vec3 dt = texture(detail, du, sharp_bias).rgb;
	vec3 khDetail = r3_lin(dt) / detail_mid;
	float khBreak = r3_lin(texture(detail, tc(v_uv * (detail_rep * 0.383) + vec2(0.37, 0.19))).rgb).g / detail_mid;
	khDetail *= mix(1.0, khBreak, detail_break);
	d *= (1.0 - detail_k) + detail_k * khDetail;
	vec2 khP = v_uv * (detail_rep * 0.73);
	vec2 khI = floor(khP), khF = fract(khP); khF = khF * khF * (3.0 - 2.0 * khF);
	float kh00 = fract(sin(dot(khI, vec2(127.1, 311.7))) * 43758.5);
	float kh10 = fract(sin(dot(khI + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5);
	float kh01 = fract(sin(dot(khI + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5);
	float kh11 = fract(sin(dot(khI + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5);
	float khM = mix(mix(kh00, kh10, khF.x), mix(kh01, kh11, khF.x), khF.y);
	d *= mix(vec3(0.91, 0.92, 0.96), vec3(1.08, 1.05, 1.0), khM * macro_k + (1.0 - macro_k) * 0.5);
	// kabartma: detay parlaklığının eğimi → yüzey normali; ay yönünden (sol üst) yumuşak ışık.
	// Taş/çatlak kenarları parlar, çukurlar gölgelenir — düz boyalı zemin derinlik kazanır
	if (relief > 0.001) {
		vec2 px = vec2(1.6) / vec2(textureSize(detail, 0));
		float hx = lum(texture(detail, du + vec2(px.x, 0.0)).rgb) - lum(texture(detail, du - vec2(px.x, 0.0)).rgb);
		float hy = lum(texture(detail, du + vec2(0.0, px.y)).rgb) - lum(texture(detail, du - vec2(0.0, px.y)).rgb);
		vec3 nn = normalize(vec3(-hx * 6.0, -hy * 6.0, 1.0));
		vec3 L = normalize(vec3(-0.55, -0.62, 0.56));
		float sh = clamp(dot(nn, L) / L.z, 0.55, 1.45);
		d *= mix(1.0, sh, relief);
	}
	vec3 dbgc = vec3(-1.0);
	if (pbr) {
		vec2 wpos = v_uv * arena.zw;
		vec4 sp = texture(splat, tc(v_uv));
		// taban: iki örnek (ölçek + 37° dönüş) düşük frekanslı gürültüyle karışır → tekrar görünmez
		vec2 u0 = wpos / tiles.x;
		mat2 rot = mat2(vec2(0.799, 0.602), vec2(-0.602, 0.799));
		vec2 u1 = rot * (wpos / (tiles.x * 1.31)) + vec2(0.31, 0.71);
		float bn = smoothstep(0.25, 0.75, khM);
		// oyun görünümü: çim/çamur yumuşak örneklenir (fotoğraf gürültüsü → boyalı yüzey)
		// taban çim: old_base ise eski çizgi roman detayı (aşağıda d) — Poly Haven çimi yalnız istenirse örneklenir
		vec3 gc = vec3(0.1); vec3 gn = vec3(0.5, 0.5, 1.0);
		if (!old_base) {
			vec4 g0 = texture(g_col, u0, paint_bias); vec4 g1 = texture(g_col, u1, paint_bias);
			gc = mix(g0.rgb, g1.rgb, bn);
			gn = mix(texture(g_nor, u0, paint_bias).rgb, texture(g_nor, u1, paint_bias).rgb, bn);
		}
		vec2 up = wpos / tiles.y; vec2 uq = wpos / tiles.z; vec2 um = wpos / tiles.w;
		vec4 pc = texture(p_col, up, sharp_bias);
		vec4 qc = texture(q_col, uq, sharp_bias);
		vec4 mc = texture(m_col, um, paint_bias);
		// koyu temalı palet eşlemesi: her katmanın açıklığı kendi gece paletine (gölge·orta·ışık) oturur
		if (!old_base) gc = mix(pal(lum(gc), vec3(0.025, 0.04, 0.04), vec3(0.07, 0.11, 0.09), vec3(0.19, 0.27, 0.20)), gc * 0.5, hue_keep);
		vec3 mcc = mix(pal(lum(mc.rgb), m_pal0, m_pal1, m_pal2), mc.rgb * 0.5, hue_keep);
		vec3 pcc = mix(pal(lum(pc.rgb), p_pal0, p_pal1, p_pal2), pc.rgb * 0.55, hue_keep);
		vec3 qcc = mix(pal(lum(qc.rgb), q_pal0, q_pal1, q_pal2), qc.rgb * 0.55, hue_keep);
		// taş derzleri mürekkep çizgisi (yükseklik çukuru → koyu kontur): çizgi roman taşı
		pcc *= mix(ink, 1.0, smoothstep(0.18, 0.36, pc.a));
		qcc *= mix(ink, 1.0, smoothstep(0.18, 0.36, qc.a));
		// yüksekliğe duyarlı geçiş (A kanalı = yükseklik): taşlar çimenin içinden çıkar
		float wm = clamp((sp.b * 1.2 - 0.3) + (mc.a - 0.5) * 0.6, 0.0, 1.0);
		float wp = clamp((sp.r * 1.8 - 0.35) + (pc.a - 0.5) * 1.1, 0.0, 1.0);
		float wq = clamp((sp.g * 1.8 - 0.35) + (qc.a - 0.5) * 1.1, 0.0, 1.0);
		wp = smoothstep(0.1, 0.9, wp); wq = smoothstep(0.1, 0.9, wq);
		vec3 col = mix(gc, mcc, wm);
		vec3 nrm = mix(gn, texture(m_nor, um, paint_bias).rgb, wm);
		col = mix(col, pcc, wp); nrm = mix(nrm, texture(p_nor, up, sharp_bias).rgb, wp);
		col = mix(col, qcc, wq); nrm = mix(nrm, texture(q_nor, uq, sharp_bias).rgb, wq);
		// yol/meydan kenarı: ince koyu kontur
		float rim = max(wp * (1.0 - wp) * (1.0 - wq), wq * (1.0 - wq)) * 4.0;   // meydanın içinden geçen yolun kenarı çizilmez
		col *= 1.0 - 0.55 * smoothstep(0.35, 0.9, rim);
		// kademeli (toon) ay ışığı: GL normal (y yukarı) → resim uzayı (y aşağı); ay sol üstten
		vec3 n = normalize(vec3(nrm.x * 2.0 - 1.0, -(nrm.y * 2.0 - 1.0), max(nrm.z * 2.0 - 1.0, 0.05)));
		vec3 Lp = normalize(vec3(-0.55, -0.62, 0.56));
		float lit = dot(n, Lp) / Lp.z;
		float band = 0.62 + 0.38 * smoothstep(0.78, 0.92, lit) + 0.28 * smoothstep(1.12, 1.24, lit);
		vec3 pl = r3_lin(col) * pbr_expo * mix(1.0, band, pbr_light);
		// makro havası: haritanın ışık dağılımı (bulanık) tonlama olarak biner
		vec3 mlin = r3_lin(mb);
		float ml = max(dot(mlin, vec3(0.299, 0.587, 0.114)), 0.002);
		pl *= mix(vec3(1.0), mlin / ml * 0.33, mood * 0.35) * mix(1.0, clamp(ml / 0.03, 0.6, 1.45), mood);
		// taban: çizgi roman çimeni (eski detay dokusu) korunur; taş yol · meydan · çamur üstüne biner
		float wt = old_base ? max(wm * 0.75, max(wp, wq)) : 1.0;
		d = mix(d, pl, wt * sp.a);
		// kenar kor ışıltısı: splat geçişinin geniş bandı (taş kenarının dışına taşar)
		// yol + meydan birleşiminin DIŞ sınırı: birbirine geçtikleri yerde (toplam ≈ 1) çizgi oluşmaz
		float un = clamp(sp.r + sp.g, 0.0, 1.0);
		float eg = un * (1.0 - un) * 4.0;
		d += rim_glow * smoothstep(0.15, 0.85, eg) * (0.75 + 0.25 * sin(wpos.x * 0.013 + wpos.y * 0.017 + TIME * 1.3));
		if (pbr_dbg == 1) dbgc = sp.rgb;
		if (pbr_dbg == 2) dbgc = qc.rgb;
		if (pbr_dbg == 3) dbgc = gc;
	}
	// ada kenarı (uçuruma bakan): mürekkep çizgi · ışıklı dudak · içe doğru hafif gölge
	vec2 eu = min(v_uv, 1.0 - v_uv) * arena.zw;
	float e = min(eu.x, eu.y);
	float aa = max(fwidth(e), 0.5);
	d *= mix(0.72, 1.0, smoothstep(10.0, 70.0, e));
	d = mix(d, d * 1.55 + vec3(0.02), smoothstep(5.0 - aa, 5.0 + aa, e) * (1.0 - smoothstep(10.0 - aa, 10.0 + aa, e)));
	d = mix(vec3(0.004, 0.003, 0.006), d, smoothstep(4.0 - aa, 4.0 + aa, e));
	// renk tonlaması (ekran uzayında): pozlama · doygunluk · orta ton çevresinde kontrast
	vec3 c = r3_srgb(d) * grade_exp;
	float l0 = lum(c);
	c = mix(vec3(l0), c, grade_sat);
	c = (c - 0.42) * grade_con + 0.42 + grade_lift;
	ALBEDO = clamp(c, 0.0, 1.0);
	if (dbgc.x >= 0.0) ALBEDO = dbgc;
}
