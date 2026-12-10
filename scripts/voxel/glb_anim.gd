class_name GlbAnim
extends RefCounted
## Animação SEM OSSOS para os modelos .glb dos dinos (pendências 107, 108, 111, 112).
## Troca o material por um shader que deforma os vértices:
##  - pernas: balançam à frente e atrás, em pares (quadrúpede: diagonais), levantando o pé;
##  - cauda: ondula de um lado para o outro;
##  - cabeça e pescoço: balançam ao andar, olham em volta parado, baixam para comer, avançam ao atacar;
##  - nadar/cobra: o corpo inteiro ondula;
##  - voar: as pontas das asas batem para cima e para baixo;
##  - dormir: o corpo abaixa; tomar dano: treme.
## Quando existirem ossos de verdade (pendência 105), este arquivo pode ser aposentado.
## Funciona no renderizador de compatibilidade (celular): só usa uniforms comuns, sem instance uniform.

const SHADER_CODE := """
shader_type spatial;
//RENDER_MODE//
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float use_albedo = 0.0;
uniform float use_normal = 0.0;
uniform float use_orm = 0.0;
uniform float roughness_v = 0.8;
uniform float metallic_v = 0.0;
uniform mat4 to_model;
uniform mat4 to_local;
uniform vec3 center = vec3(0.0);
uniform vec3 fwd = vec3(0.0, 0.0, -1.0);
uniform vec3 lat = vec3(1.0, 0.0, 0.0);
uniform float body_len = 1.0;
uniform float body_h = 1.0;
uniform float half_w = 0.5;
uniform float min_y = 0.0;
uniform float t = 0.0;
uniform float phase = 0.0;
uniform float walk = 0.0;
uniform float quad = 0.0;
uniform float legs = 1.0;
uniform float swim = 0.0;
uniform float flap = 0.0;
uniform float flap_ph = 0.0;
uniform float fold = 0.0;   // asas DOBRADAS no chão (pousado): 0 = abertas, 1 = fechadas junto ao corpo
uniform float eat = 0.0;
uniform float atk = 0.0;
uniform float hurt = 0.0;
uniform float sleepv = 0.0;
uniform float look = 0.0;
uniform float ap = 0.0;      // progresso do ataque: 0 = sem ataque, 0.45 = momento do golpe, 1 = fim
uniform float akind = 0.0;   // 0 mordida, 1 chicote de cauda, 2 cabeçada, 3 pisão
uniform float roar_v = 0.0;
uniform float runv = 0.0;    // correr: passada longa, pés que levantam, corpo quicando e inclinado para frente  // rugido: cabeça sobe e o corpo treme

void vertex() {
	vec3 p = (to_model * vec4(VERTEX, 1.0)).xyz;
	vec3 q = p - center;
	float u = dot(q, fwd) / body_len;
	float sn = clamp(dot(q, lat) / half_w, -1.0, 1.0);
	float y = (p.y - min_y) / body_h;
	vec3 d = vec3(0.0);
	// olhar com a CABEÇA: só a parte da frente do corpo (cabeça, pescoço, tromba) gira em torno do pescoço
	float lw0 = (1.0 - smoothstep(0.0, 0.40, y)) * smoothstep(0.08, 0.25, abs(sn));
	float hl = smoothstep(0.12, 0.42, u) * (1.0 - lw0);
	float la = look * hl;
	vec3 pv = center + fwd * (body_len * 0.12);
	vec2 rr = vec2(p.x - pv.x, p.z - pv.z);
	float cs = cos(la);
	float sg = sin(la);
	d.x += rr.x * cs + rr.y * sg - rr.x;
	d.z += -rr.x * sg + rr.y * cs - rr.y;
	// pernas
	float heavy = step(2.5, akind);   // gigantes (saurópodes, mamute...): só a parte de baixo da perna mexe, passo curto (sem efeito 'saia')
	float lw = (1.0 - smoothstep(0.0, 0.46 - 0.26 * heavy, y)) * smoothstep(0.10, 0.30, abs(sn)) * legs * (1.0 - 0.55 * heavy);
	float ph = phase + (sn > 0.0 ? 0.0 : 3.14159) + ((quad > 0.5 && u < 0.0) ? 3.14159 : 0.0);
	d += fwd * (sin(ph) * walk * (0.11 + 0.10 * runv) * body_h * lw);
	d.y += max(0.0, cos(ph)) * walk * (0.07 + 0.11 * runv) * body_h * lw * (1.0 - y);
	// correr: o corpo quica a cada passada, a frente abaixa um pouco e a cabeça estica
	d.y += abs(sin(phase)) * runv * 0.045 * body_h * smoothstep(0.1, 0.5, y);
	d.y -= runv * 0.03 * body_h * smoothstep(0.0, 0.6, u) * y;
	// cauda
	float tw = clamp((-u - 0.12) / 0.38, 0.0, 1.0);
	d += lat * sin(t * 2.4 - u * 7.0 + phase * 0.5) * tw * tw * body_len * (0.032 + 0.085 * walk) * (1.0 - 0.5 * runv);
	d.y += runv * 0.05 * body_h * tw * tw;
	d += fwd * runv * 0.05 * body_len * clamp((u - 0.2) / 0.3, 0.0, 1.0) * smoothstep(0.3, 0.65, y);
	// cabeça e pescoço
	float hw = clamp((u - 0.20) / 0.30, 0.0, 1.0) * smoothstep(0.30, 0.65, y);
	d.y += (sin(phase * 2.0 + 0.7) * walk * 0.045 + sin(t * 0.9) * 0.008 - eat * 0.22) * body_h * hw;
	d += fwd * (eat * 0.05) * body_len * hw;
	// ---- COMBATE: preparo (recua) -> golpe (rápido) -> volta
	float wind = smoothstep(0.0, 0.5, ap) * (1.0 - smoothstep(0.5, 0.6, ap));
	float strike = smoothstep(0.48, 0.6, ap) * (1.0 - smoothstep(0.66, 1.0, ap));
	if (ap > 0.001) {
		if (akind < 0.5) {
			// mordida: cabeça sobe e recua, depois avança e desce com sacudida
			d.y += (wind * 0.34 - strike * 0.40) * body_h * hw + wind * 0.10 * body_h * smoothstep(0.0, 0.5, u) * y;
			d += fwd * (-wind * 0.20 + strike * 0.40) * body_len * hw;
			d += fwd * -wind * 0.05 * body_len * smoothstep(-0.2, 0.4, u);
			d += lat * sin(t * 30.0) * strike * 0.07 * body_len * hw;
			// o corpo todo se joga um pouco para frente no golpe
			d += fwd * strike * 0.04 * body_len * smoothstep(-0.2, 0.4, u);
		} else if (akind < 1.5) {
			// chicote de cauda: a cauda vai para um lado no preparo e varre para o outro no golpe
			float tw2 = clamp((-u - 0.05) / 0.5, 0.0, 1.0);
			d += lat * (strike * 1.0 - wind * 0.75) * tw2 * tw2 * body_len * 0.34;
			d.y += strike * 0.05 * body_h * tw2;
		} else if (akind < 2.5) {
			// cabeçada: a frente do corpo abaixa e investe
			float fw = smoothstep(0.0, 0.5, u);
			d.y += (wind * 0.10 - strike * 0.14) * body_h * fw * smoothstep(0.2, 0.6, y);
			d += fwd * (-wind * 0.12 + strike * 0.24) * body_len * fw;
		} else {
			// pisão: levanta as patas da frente e bate no chão
			float fl = (1.0 - smoothstep(0.0, 0.5, y)) * smoothstep(0.05, 0.3, u);
			d.y += wind * 0.32 * body_h * fl;
			d.y -= strike * 0.05 * body_h * smoothstep(0.0, 0.5, u) * y;
			d += fwd * strike * 0.06 * body_len * fl;
		}
	}
	// rugido: cabeça sobe e recua, peito e corpo tremem
	d.y += roar_v * 0.20 * body_h * hw;
	d += fwd * (-roar_v * 0.07) * body_len * hw;
	d += lat * sin(t * 32.0) * roar_v * 0.006 * body_len * smoothstep(-0.3, 0.5, u);
	d += lat * sin(t * 0.55 + 1.0) * 0.03 * body_len * hw * (1.0 - walk);
	// nadar / cobra
	float sw = swim * (0.35 + 0.65 * clamp(0.5 - u, 0.0, 1.0));
	d += lat * sin(t * 3.2 - u * 7.5 + phase) * sw * body_len * 0.045;
	// asas
	float ww = smoothstep(0.12, 0.9, abs(sn));
	float glide = smoothstep(-0.15, 0.35, sin(t * 0.5 + phase * 0.0));   // bate asa, depois PLANA de asas abertas
	float flap_e = flap * (0.15 + 0.85 * glide);
	d.y += (sin(flap_ph) * flap_e + (1.0 - glide) * flap * 0.22) * ww * ww * half_w * 0.55;
	d.y -= sin(flap_ph) * flap_e * 0.02 * body_h * (1.0 - ww);
	// VIDA: respiração, peso que passa de um lado a outro, balanço do corpo e olhar curioso
	float torso = smoothstep(0.25, 0.6, y) * (1.0 - tw * tw);
	float br = sin(t * 1.9 + phase * 0.0) * (1.0 - sleepv * 0.3);
	d.y += br * 0.014 * body_h * torso;
	d += lat * sn * half_w * br * 0.02 * torso;
	d += lat * sin(phase) * walk * 0.035 * half_w * torso;
	d.y += abs(cos(phase)) * walk * 0.022 * body_h * smoothstep(0.2, 0.6, y) * (1.0 - runv);
	d += lat * sin(t * 0.8 + 2.0) * (1.0 - walk) * 0.012 * body_len * clamp((-u) / 0.5, 0.0, 1.0);
	d += lat * sin(t * 1.3) * (0.04 + 0.03 * walk) * body_len * hw * (1.0 - eat);
	// tomar dano: o corpo recua de susto, a cabeça sacode para cima
	d += fwd * (-hurt * 0.05) * body_len * smoothstep(-0.3, 0.5, u);
	d.y += hurt * 0.10 * body_h * hw;
	// asas dobradas quando pousado: cada asa gira em torno do ombro, para baixo e para trás, junto ao corpo
	if (fold > 0.001) {
		float fside = sn >= 0.0 ? 1.0 : -1.0;
		vec3 sh = center + lat * (fside * half_w * 0.14);
		sh.y = min_y + body_h * 0.62;
		vec3 rv = p - sh;
		float srad = dot(rv, lat) * fside;
		float ang = fold * 1.35 * ww;
		float ca = cos(ang);
		float sa = sin(ang);
		float ns = srad * ca + rv.y * sa;
		float ny = -srad * sa + rv.y * ca;
		d += lat * fside * (ns - srad) + vec3(0.0, 1.0, 0.0) * (ny - rv.y);
		d -= fwd * fold * ww * ww * body_len * 0.1;   // e um pouco para trás
	}
	// dano e sono
	d += lat * sin(t * 50.0 + y * 6.0) * hurt * 0.012 * body_len;
	d.y -= sleepv * 0.22 * max(p.y - min_y, 0.0);
	p += d;
	VERTEX = (to_local * vec4(p, 1.0)).xyz;
}

void fragment() {
	vec4 a = vec4(1.0);
	if (use_albedo > 0.5) {
		a = texture(albedo_tex, UV);
	}
	a *= albedo_color;
	ALBEDO = a.rgb;
	//ALPHA//
	if (use_orm > 0.5) {
		vec4 o = texture(orm_tex, UV);
		ROUGHNESS = clamp(o.g * roughness_v, 0.04, 1.0);
		METALLIC = o.b * metallic_v;
	} else {
		ROUGHNESS = roughness_v;
		METALLIC = metallic_v;
	}
	if (use_normal > 0.5) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
}
"""

static var _shaders := {}

static func _shader(alpha_mode: int, double_sided: bool) -> Shader:
	var key := "%d_%s" % [alpha_mode, double_sided]
	if _shaders.has(key):
		return _shaders[key]
	var code: String = SHADER_CODE
	var rm := "render_mode cull_disabled;" if double_sided else "render_mode cull_back;"
	code = code.replace("//RENDER_MODE//", rm)
	match alpha_mode:
		1: code = code.replace("//ALPHA//", "ALPHA = a.a;")
		2: code = code.replace("//ALPHA//", "ALPHA = a.a; ALPHA_SCISSOR_THRESHOLD = 0.5;")
		_: code = code.replace("//ALPHA//", "")
	var sh := Shader.new()
	sh.code = code
	_shaders[key] = sh
	return sh

static func _to_shader_material(base: Material) -> ShaderMaterial:
	if not (base is BaseMaterial3D):
		return null
	var b := base as BaseMaterial3D
	var am := 0
	if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
		am = 1
	elif b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		am = 2
	var sm := ShaderMaterial.new()
	sm.shader = _shader(am, b.cull_mode == BaseMaterial3D.CULL_DISABLED)
	sm.set_shader_parameter("albedo_color", b.albedo_color)
	if b.albedo_texture != null:
		sm.set_shader_parameter("albedo_tex", b.albedo_texture)
		sm.set_shader_parameter("use_albedo", 1.0)
	if b.normal_enabled and b.normal_texture != null:
		sm.set_shader_parameter("normal_tex", b.normal_texture)
		sm.set_shader_parameter("use_normal", 1.0)
	if b.roughness_texture != null:
		sm.set_shader_parameter("orm_tex", b.roughness_texture)
		sm.set_shader_parameter("use_orm", 1.0)
	sm.set_shader_parameter("roughness_v", b.roughness)
	sm.set_shader_parameter("metallic_v", b.metallic)
	return sm

## Caminha pela árvore do modelo guardando a matriz de cada malha em relação ao nó raiz do modelo (m).
static func _collect(n: Node, xf: Transform3D, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append([n, xf])
	for c in n.get_children():
		var t := xf
		if c is Node3D:
			t = xf * (c as Node3D).transform
		_collect(c, t, out)

## Largura do corpo (metade) medida de lado a lado, uma vez por espécie.
static func _half_width(m: Node3D, center: Vector3, lat: Vector3) -> float:
	var vs := PackedVector3Array()
	GlbModel._verts(m, Transform3D.IDENTITY, vs)
	var w := 0.0
	for v in vs:
		w = maxf(w, absf((v - center).dot(lat)))
	return maxf(w, 0.01)

## Liga a animação por vértices. def = linha da espécie (data.gd). m = nó do modelo; info = _measure.
static func apply(root: Node3D, m: Node3D, info: Dictionary, def: Dictionary) -> void:
	if not info.has("hw"):
		var yaw0: float = float(info.yaw)
		var f0 := Vector3(sin(yaw0), 0.0, -cos(yaw0)).normalized()
		var l0 := Vector3.UP.cross(f0).normalized()
		info["fwd"] = f0
		info["lat"] = l0
		info["hw"] = _half_width(m, info.center, l0)
	var kind := str(def.get("kind", "quad"))
	var id := str(def.get("id", ""))
	var snake := id == "titanoboa"
	var water := bool(def.get("swims", false)) and (kind == "water")
	var akind := 0.0
	if id in ["stegosaurus", "ankylosaurus", "nodosaurus", "kentrosaurus", "doedicurus"]:
		akind = 1.0
	elif id in ["triceratops", "centrosaurus", "einiosaurus", "kosmoceratops", "pachyrhinosaurus", "pachycephalosaurus"]:
		akind = 2.0
	elif id in ["brontosaurus", "diplodocus", "brachiosaurus", "titanosaur", "mamenchisaurus", "nigersaurus", "mammoth", "paraceratherium", "ground_sloth", "megatherium"]:
		akind = 3.0
	var list: Array = []
	_collect(m, Transform3D.IDENTITY, list)
	var mats: Array = []
	var margin: float = float(info.long) * 0.3
	for e in list:
		var mi: MeshInstance3D = e[0]
		var xf: Transform3D = e[1]
		var mesh: Mesh = mi.mesh
		var done := false
		for s in mesh.get_surface_count():
			var base: Material = mi.get_surface_override_material(s)
			if base == null:
				base = mesh.surface_get_material(s)
			var sm := _to_shader_material(base)
			if sm == null:
				continue
			sm.set_shader_parameter("to_model", Projection(xf))
			sm.set_shader_parameter("to_local", Projection(xf.affine_inverse()))
			sm.set_shader_parameter("center", info.center)
			sm.set_shader_parameter("fwd", info.fwd)
			sm.set_shader_parameter("lat", info.lat)
			sm.set_shader_parameter("body_len", maxf(float(info.long), 0.01))
			sm.set_shader_parameter("body_h", maxf(float(info.height), 0.01))
			sm.set_shader_parameter("half_w", float(info.hw))
			sm.set_shader_parameter("min_y", float(info.min_y))
			sm.set_shader_parameter("quad", 1.0 if kind == "quad" else 0.0)
			sm.set_shader_parameter("legs", 0.0 if (snake or water) else 1.0)
			sm.set_shader_parameter("akind", akind)
			mi.set_surface_override_material(s, sm)
			mats.append(sm)
			done = true
		if done:
			mi.extra_cull_margin = margin
	root.set_meta("glb_mats", mats)
	root.set_meta("glb_cfg", {"snake": snake, "water": water, "flyer": kind == "ptera", "run": maxf(float(def.get("run", 6.0)), 1.0)})
	root.set_meta("glb_st", {"walk": 0.0, "eat": 0.0, "atk": 0.0, "hurt": 0.0, "sleep": 0.0, "swim": 0.0, "flap": 0.0, "fold": 0.0})

static func _tgt(cur: float, target: float, k: float) -> float:
	return lerpf(cur, target, k)

## Chamada todo quadro (pelo GlbModel.animate). st = estado do creature.gd.
static func update(root: Node3D, st: String, spd: float, t: float, phase: float) -> void:
	var mats: Array = root.get_meta("glb_mats", [])
	if mats.is_empty():
		return
	var cfg: Dictionary = root.get_meta("glb_cfg", {})
	var cur: Dictionary = root.get_meta("glb_st", {})
	var run: float = float(cfg.get("run", 6.0))
	var walk_t := clampf(spd / maxf(run * 0.55, 1.0), 0.0, 1.0) if spd > 0.1 else 0.0
	var swim_t := 0.0
	if bool(cfg.get("snake", false)):
		swim_t = clampf(0.25 + walk_t, 0.0, 1.0)
	elif st == "swim" or bool(cfg.get("water", false)):
		swim_t = clampf(0.45 + walk_t * 0.55, 0.0, 1.0)
	var flap_t := 0.0
	if st == "fly":
		flap_t = clampf(0.55 + walk_t * 0.45, 0.0, 1.0)
	cur.walk = _tgt(float(cur.walk), walk_t if st != "swim" else 0.0, 0.18)
	cur.eat = _tgt(float(cur.eat), 1.0 if st == "eat" else 0.0, 0.12)
	cur.atk = _tgt(float(cur.atk), 1.0 if st == "attack" else 0.0, 0.3)
	cur["run"] = _tgt(float(cur.get("run", 0.0)), 1.0 if (st == "run" and walk_t > 0.5) else 0.0, 0.15)
	cur["roar"] = _tgt(float(cur.get("roar", 0.0)), 1.0 if st == "roar" else 0.0, 0.15)
	# progresso do ataque (0 a 1) enviado pelo creature.gd; fora do ataque fica 0
	var ap_v: float = float(root.get_meta("glb_atk", 0.0)) / 1.6 if st == "attack" else 0.0
	cur.hurt = _tgt(float(cur.hurt), 1.0 if st == "hurt" else 0.0, 0.4)
	cur.sleep = _tgt(float(cur.sleep), 1.0 if st == "sleep" else 0.0, 0.05)
	cur.swim = _tgt(float(cur.swim), swim_t, 0.1)
	cur.flap = _tgt(float(cur.flap), flap_t, 0.1)
	# pousado = asas dobradas; voando = abertas
	cur["fold"] = _tgt(float(cur.get("fold", 0.0)), 1.0 if (bool(cfg.get("flyer", false)) and st != "fly") else 0.0, 0.07)
	root.set_meta("glb_st", cur)
	var flap_ph := t * (6.0 if st == "fly" else 2.0)
	var look_v: float = float(root.get_meta("glb_look", 0.0))
	for sm in mats:
		var m := sm as ShaderMaterial
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("phase", phase)
		m.set_shader_parameter("walk", float(cur.walk))
		m.set_shader_parameter("eat", float(cur.eat))
		m.set_shader_parameter("atk", float(cur.atk))
		m.set_shader_parameter("ap", clampf(ap_v, 0.0, 1.0))
		m.set_shader_parameter("roar_v", float(cur.get("roar", 0.0)))
		m.set_shader_parameter("runv", float(cur.get("run", 0.0)))
		m.set_shader_parameter("hurt", float(cur.hurt))
		m.set_shader_parameter("sleepv", float(cur.sleep))
		m.set_shader_parameter("swim", float(cur.swim))
		m.set_shader_parameter("flap", float(cur.flap))
		m.set_shader_parameter("flap_ph", flap_ph)
		m.set_shader_parameter("fold", float(cur.get("fold", 0.0)))
		m.set_shader_parameter("look", look_v)
