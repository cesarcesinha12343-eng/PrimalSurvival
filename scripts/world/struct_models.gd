class_name StructModels
extends RefCounted
## Modelos de construção feitos em código (caixas coloridas), sem arquivo .vxm: janela, vão, portal, portão, pilar, rampa, escada, corrimão,
## espinhos, lampião, tanque, canteiro, forja e torreta. Origem no chão, no centro da peça.

static func _mat(c: Color, metal: bool, emis: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.roughness = 0.45 if metal else 0.9
	m.metallic = 0.6 if metal else 0.0
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_x: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.x = rot_x
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

const RAMP_ANGLE := 0.61   # ~35 graus
const RAMP_LEN := 5.0

## Mesmo desenho para colisão da rampa e da escada (laje inclinada).
static func ramp_transform() -> Transform3D:
	var b := Basis(Vector3(1, 0, 0), -RAMP_ANGLE)
	return Transform3D(b, Vector3(0, 1.43, 2.05))

static func build(shape: String, tint: Color, metal: bool) -> Node3D:
	var root := Node3D.new()
	root.name = shape
	var pivots := {}
	var m := _mat(tint, metal)
	var m2 := _mat(tint.darkened(0.25), metal)
	match shape:
		"janela":
			_box(root, Vector3(2.5, 0.9, 0.2), Vector3(0, 0.45, 0), m)
			_box(root, Vector3(2.5, 0.7, 0.2), Vector3(0, 2.25, 0), m)
			_box(root, Vector3(0.55, 1.0, 0.2), Vector3(-0.975, 1.4, 0), m)
			_box(root, Vector3(0.55, 1.0, 0.2), Vector3(0.975, 1.4, 0), m)
			_box(root, Vector3(1.4, 1.0, 0.04), Vector3(0, 1.4, 0), _mat(Color(0.6, 0.85, 0.95), false, 0.0, 0.35))
		"vao", "portal", "portao":
			var w := 0.6 if shape == "vao" else 0.45
			_box(root, Vector3(w, 2.6, 0.2), Vector3(-1.25 + w * 0.5, 1.3, 0), m)
			_box(root, Vector3(w, 2.6, 0.2), Vector3(1.25 - w * 0.5, 1.3, 0), m)
			_box(root, Vector3(2.5, 0.6 if shape == "vao" else 0.3, 0.2), Vector3(0, 2.3 if shape == "vao" else 2.45, 0), m2)
			if shape == "portao":
				var piv := Node3D.new()
				piv.name = "leaf"
				piv.position = Vector3(-0.8, 0, 0)
				root.add_child(piv)
				_box(piv, Vector3(1.6, 2.1, 0.1), Vector3(0.8, 1.05, 0), m2)
				_box(piv, Vector3(0.1, 0.1, 0.14), Vector3(1.4, 1.0, 0), _mat(Color(0.25, 0.25, 0.28), true))
				pivots["leaf"] = piv
		"pilar":
			_box(root, Vector3(0.4, 2.6, 0.4), Vector3(0, 1.3, 0), m)
			_box(root, Vector3(0.55, 0.12, 0.55), Vector3(0, 0.06, 0), m2)
			_box(root, Vector3(0.55, 0.12, 0.55), Vector3(0, 2.54, 0), m2)
		"rampa":
			var t := ramp_transform()
			_box(root, Vector3(1.6, 0.15, RAMP_LEN), t.origin, m, -RAMP_ANGLE)
			for sx in [-0.78, 0.78]:
				_box(root, Vector3(0.06, 0.25, RAMP_LEN), t.origin + Vector3(sx, 0.18, 0), m2, -RAMP_ANGLE)
		"escada":
			for i in 12:
				var top := 0.24 * float(i + 1)
				_box(root, Vector3(1.4, top, 0.34), Vector3(0, top * 0.5, 0.17 + 0.34 * float(i)), m if i % 2 == 0 else m2)
			for sx in [-0.72, 0.72]:
				_box(root, Vector3(0.06, 1.0, 4.4), Vector3(sx, 1.95, 2.05), m2, -RAMP_ANGLE)
		"corrimao":
			for px in [-1.0, 0.0, 1.0]:
				_box(root, Vector3(0.1, 1.0, 0.1), Vector3(px, 0.5, 0), m)
			_box(root, Vector3(2.2, 0.08, 0.08), Vector3(0, 0.95, 0), m2)
			_box(root, Vector3(2.2, 0.06, 0.06), Vector3(0, 0.5, 0), m2)
		"espinhos":
			_box(root, Vector3(2.2, 0.4, 0.3), Vector3(0, 0.2, 0), m2)
			for i in 6:
				var sp := _box(root, Vector3(0.12, 0.7, 0.12), Vector3(-0.92 + 0.37 * float(i), 0.7, 0), _mat(Color(0.7, 0.7, 0.72), true))
				sp.rotation.z = 0.0
		"lampiao":
			_box(root, Vector3(0.12, 2.2, 0.12), Vector3(0, 1.1, 0), m2)
			_box(root, Vector3(0.34, 0.34, 0.34), Vector3(0, 2.3, 0), _mat(Color(1.0, 0.85, 0.45), false, 2.2))
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.85, 0.55)
			l.light_energy = 1.6
			l.omni_range = 16.0
			l.position = Vector3(0, 2.3, 0)
			l.name = "lamp_light"
			root.add_child(l)
		"tanque":
			_box(root, Vector3(1.2, 1.0, 1.2), Vector3(0, 0.5, 0), m)
			_box(root, Vector3(1.0, 0.04, 1.0), Vector3(0, 0.96, 0), _mat(Color(0.3, 0.6, 0.95), false, 0.3, 0.8))
		"canteiro":
			_box(root, Vector3(1.6, 0.3, 1.6), Vector3(0, 0.15, 0), m2)
			_box(root, Vector3(1.4, 0.04, 1.4), Vector3(0, 0.3, 0), _mat(Color(0.28, 0.18, 0.1), false))
			var crop := Node3D.new()
			crop.name = "crop"
			crop.visible = false
			root.add_child(crop)
			for ix in 3:
				for iz in 3:
					_box(crop, Vector3(0.14, 0.5, 0.14), Vector3(-0.45 + 0.45 * float(ix), 0.55, -0.45 + 0.45 * float(iz)), _mat(Color(0.3, 0.7, 0.25), false))
			pivots["crop"] = crop
		"forja":
			_box(root, Vector3(1.1, 1.0, 1.1), Vector3(0, 0.5, 0), _mat(Color(0.45, 0.45, 0.48), false))
			_box(root, Vector3(0.5, 0.9, 0.5), Vector3(0, 1.45, 0), _mat(Color(0.35, 0.35, 0.38), false))
			_box(root, Vector3(0.6, 0.12, 0.05), Vector3(0, 0.6, 0.56), _mat(Color(1.0, 0.45, 0.1), false, 2.0))
			var fl := OmniLight3D.new()
			fl.light_color = Color(1.0, 0.5, 0.2)
			fl.light_energy = 1.2
			fl.omni_range = 8.0
			fl.position = Vector3(0, 0.8, 0.8)
			root.add_child(fl)
		"torreta":
			_box(root, Vector3(0.7, 0.5, 0.7), Vector3(0, 0.25, 0), m2)
			_box(root, Vector3(0.5, 0.4, 0.5), Vector3(0, 0.7, 0), m)
			var gun := Node3D.new()
			gun.name = "gun"
			gun.position = Vector3(0, 0.75, 0)
			root.add_child(gun)
			_box(gun, Vector3(0.12, 0.12, 0.8), Vector3(0, 0, 0.5), _mat(Color(0.2, 0.2, 0.22), true))
			pivots["gun"] = gun
	root.set_meta("pivots", pivots)
	root.set_meta("rest", {})
	return root
