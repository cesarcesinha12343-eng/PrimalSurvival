class_name HumanAnimator
extends RefCounted
## Animação procedural do humano voxel (mesmo esqueleto do jogador): andar, correr, agachar, nadar, golpear, coletar, comer, construir, dormir.

var piv := {}
var rest := {}
var phase := 0.0
var t := 0.0

func setup(rig: Node3D) -> void:
	piv = rig.get_meta("pivots")
	rest = rig.get_meta("rest")

## st: {speed, crouch, swim, air, sleep, action ("hit","eat","use","gather","build"), action_t (0..0.45), pitch}
func update(dt: float, st: Dictionary) -> void:
	t += dt
	var sp: float = st.get("speed", 0.0)
	var moving := sp > 0.3
	if moving:
		phase += dt * sp * 1.8
	var a := clampf(sp / 6.5, 0.0, 1.0) * 0.8 + 0.2
	var sw := sin(phase)
	var cw := cos(phase)
	var crouching: bool = st.get("crouch", false)
	var hips = piv["hips"]
	var torso = piv["torso"]
	var head = piv["head"]
	var armL = piv["armL"]
	var armR = piv["armR"]
	var foreL = piv["foreL"]
	var foreR = piv["foreR"]
	var legL = piv["legL"]
	var legR = piv["legR"]
	var shinL = piv["shinL"]
	var shinR = piv["shinR"]
	var body_rest: Vector3 = rest["hips"]
	var crouch := 0.34 if crouching else 0.0
	var bob := 0.035 * absf(cw) * a if moving and not crouching else 0.0
	hips.position = body_rest + Vector3(0, -crouch + bob, 0)
	hips.rotation = Vector3(0.0, sw * 0.07 * a if moving else 0.0, 0.0)
	torso.rotation = Vector3(0.08 + (0.28 if crouching else 0.0), -sw * 0.1 * a if moving else 0.0, 0.0)
	torso.scale = Vector3.ONE if moving else Vector3(1, 1.0 + 0.012 * sin(t * 1.8), 1)
	if st.get("sleep", false):
		hips.position = body_rest + Vector3(0, -0.72, 0)
		hips.rotation = Vector3(-1.5, 0, 0)
		torso.rotation = Vector3.ZERO
		for n in ["armL", "armR", "foreL", "foreR", "legL", "legR", "shinL", "shinR"]:
			piv[n].rotation = Vector3(0.1, 0, 0.1 if n.ends_with("L") else -0.1)
		head.rotation = Vector3(0.0, 0.0, 0.0)
		return
	if st.get("swim", false):
		hips.position = body_rest + Vector3(0, -0.4, 0)
		hips.rotation = Vector3(1.25, 0, 0)
		torso.rotation = Vector3.ZERO
		var s2 := sin(t * 5.0)
		armL.rotation = Vector3(-2.3 + s2 * 0.9, 0, 0.2)
		armR.rotation = Vector3(-2.3 - s2 * 0.9, 0, -0.2)
		foreL.rotation = Vector3(-0.3, 0, 0)
		foreR.rotation = Vector3(-0.3, 0, 0)
		legL.rotation = Vector3(sin(t * 8.0) * 0.35, 0, 0)
		legR.rotation = Vector3(-sin(t * 8.0) * 0.35, 0, 0)
		shinL.rotation = Vector3(0.2, 0, 0)
		shinR.rotation = Vector3(0.2, 0, 0)
	elif st.get("air", false):
		armL.rotation = Vector3(-0.5, 0, 0.5)
		armR.rotation = Vector3(-0.5, 0, -0.5)
		foreL.rotation = Vector3(-0.4, 0, 0)
		foreR.rotation = Vector3(-0.4, 0, 0)
		legL.rotation = Vector3(-0.55, 0, 0)
		shinL.rotation = Vector3(0.9, 0, 0)
		legR.rotation = Vector3(0.3, 0, 0)
		shinR.rotation = Vector3(0.35, 0, 0)
	else:
		var cl := -0.85 if crouching else 0.0
		var cs := 1.25 if crouching else 0.0
		if moving:
			legL.rotation = Vector3(-sw * 0.7 * a + cl, 0, 0)
			legR.rotation = Vector3(sw * 0.7 * a + cl, 0, 0)
			shinL.rotation = Vector3(maxf(0.0, cw) * 0.95 * a + 0.05 + cs, 0, 0)
			shinR.rotation = Vector3(maxf(0.0, -cw) * 0.95 * a + 0.05 + cs, 0, 0)
			armL.rotation = Vector3(sw * 0.55 * a, 0, 0.04)
			armR.rotation = Vector3(-sw * 0.55 * a, 0, -0.04)
			foreL.rotation = Vector3(-0.25 - 0.3 * maxf(0.0, -sw) * a, 0, 0)
			foreR.rotation = Vector3(-0.25 - 0.3 * maxf(0.0, sw) * a, 0, 0)
		else:
			legL.rotation = Vector3(cl, 0, 0.02)
			legR.rotation = Vector3(cl, 0, -0.02)
			shinL.rotation = Vector3(cs, 0, 0)
			shinR.rotation = Vector3(cs, 0, 0)
			armL.rotation = Vector3(0.03 * sin(t * 1.7), 0, 0.06)
			armR.rotation = Vector3(-0.03 * sin(t * 1.7), 0, -0.06)
			foreL.rotation = Vector3(-0.12, 0, 0)
			foreR.rotation = Vector3(-0.12, 0, 0)
	var head_x := clampf(-float(st.get("pitch", 0.0)) * 0.45, -0.5, 0.5)
	var at: float = st.get("action_t", 0.0)
	if at > 0.0:
		var k := 1.0 - at / 0.45
		match str(st.get("action", "")):
			"hit":
				armR.rotation = Vector3(-2.7 + 2.4 * sin(k * PI), 0, -0.1)
				foreR.rotation = Vector3(-0.5, 0, 0)
				torso.rotation = Vector3(0.15, 0.3 * sin(k * PI), 0)
			"build":
				armR.rotation = Vector3(-1.6 + 1.2 * sin(k * PI), 0, -0.1)
				foreR.rotation = Vector3(-0.9, 0, 0)
				torso.rotation = Vector3(0.2, 0.15 * sin(k * PI), 0)
			"gather":
				hips.position = body_rest + Vector3(0, -0.3, 0)
				torso.rotation = Vector3(0.9, 0, 0)
				armL.rotation = Vector3(-1.0 + 0.5 * sin(k * PI), 0, 0.1)
				armR.rotation = Vector3(-1.0 - 0.5 * sin(k * PI), 0, -0.1)
				legL.rotation = Vector3(-0.7, 0, 0)
				legR.rotation = Vector3(-0.7, 0, 0)
				shinL.rotation = Vector3(1.1, 0, 0)
				shinR.rotation = Vector3(1.1, 0, 0)
				head_x = -0.5
			"eat":
				armR.rotation = Vector3(-1.9, 0, 0.1)
				foreR.rotation = Vector3(-1.7, 0, 0)
				head_x = 0.2
			"use":
				armR.rotation = Vector3(-1.4 * sin(k * PI), 0, 0)
	head.rotation = Vector3(head_x, 0, 0)
