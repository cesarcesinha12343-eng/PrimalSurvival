class_name HumanRig
extends RefCounted
## Personagem estilizado e suave (proporções de desenho animado): cabeça grande, olhos, cabelo, jaqueta, mochila, luvas e botas.
## Esqueleto de pivôs Node3D com os mesmos nomes do rig antigo (hips, torso, head, armL/R, foreL/R, legL/R, shinL/R).

const OUTFITS := [
	{"jacket": Color(0.3, 0.45, 0.3), "pants": Color(0.4, 0.32, 0.22), "boots": Color(0.2, 0.15, 0.1), "hair": Color(0.14, 0.09, 0.06), "skin": Color(0.88, 0.68, 0.52), "pack": Color(0.55, 0.4, 0.22), "long": false, "beard": true},
	{"jacket": Color(0.85, 0.25, 0.3), "pants": Color(0.25, 0.25, 0.28), "boots": Color(0.2, 0.2, 0.24), "hair": Color(0.9, 0.75, 0.3), "skin": Color(0.85, 0.62, 0.46), "pack": Color(0.3, 0.5, 0.85), "long": true},
	{"jacket": Color(0.45, 0.72, 0.28), "pants": Color(0.5, 0.38, 0.24), "boots": Color(0.35, 0.22, 0.14), "hair": Color(0.1, 0.08, 0.07), "skin": Color(0.62, 0.43, 0.31), "pack": Color(0.8, 0.7, 0.3), "long": false},
	{"jacket": Color(0.62, 0.38, 0.85), "pants": Color(0.18, 0.18, 0.3), "boots": Color(0.95, 0.95, 0.95), "hair": Color(0.85, 0.3, 0.4), "skin": Color(0.95, 0.8, 0.68), "pack": Color(0.2, 0.7, 0.7), "long": true},
	{"jacket": Color(0.95, 0.6, 0.15), "pants": Color(0.3, 0.3, 0.34), "boots": Color(0.25, 0.25, 0.28), "hair": Color(0.45, 0.25, 0.1), "skin": Color(0.78, 0.55, 0.4), "pack": Color(0.15, 0.4, 0.6), "long": false, "beard": true},
	{"jacket": Color(0.9, 0.9, 0.92), "pants": Color(0.2, 0.35, 0.3), "boots": Color(0.7, 0.3, 0.2), "hair": Color(0.3, 0.3, 0.34), "skin": Color(0.55, 0.38, 0.28), "pack": Color(0.85, 0.2, 0.25), "long": true},
	{"jacket": Color(0.2, 0.35, 0.7), "pants": Color(0.55, 0.5, 0.4), "boots": Color(0.15, 0.15, 0.18), "hair": Color(0.7, 0.15, 0.1), "skin": Color(0.97, 0.82, 0.7), "pack": Color(0.9, 0.8, 0.2), "long": false},
]
static var _mats := {}
static var _sphere: SphereMesh
static var _box: BoxMesh
static var _caps := {}

static func _mat(c: Color) -> StandardMaterial3D:
	var k := c.to_html(false)
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		m.metallic_specular = 0.15
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
		_mats[k] = m
	return _mats[k]

static func _add_sphere(parent: Node3D, pos: Vector3, sc: Vector3, c: Color, shadows: bool) -> void:
	if _sphere == null:
		_sphere = SphereMesh.new()
		_sphere.radius = 1.0
		_sphere.height = 2.0
		_sphere.radial_segments = 14
		_sphere.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = _sphere
	mi.material_override = _mat(c)
	mi.position = pos
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, c: Color, shadows: bool) -> void:
	if _box == null:
		_box = BoxMesh.new()
		_box.size = Vector3.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = _box
	mi.material_override = _mat(c)
	mi.position = pos
	mi.scale = sz
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

## cápsula vertical de y0 a y1 (valores negativos para baixo) com raio r
static func _add_cap(parent: Node3D, y0: float, y1: float, r: float, c: Color, shadows: bool, z: float = 0.0) -> void:
	var len := absf(y1 - y0) + r * 2.0
	var key := "%d_%d" % [int(len * 1000.0), int(r * 1000.0)]
	if not _caps.has(key):
		var cm := CapsuleMesh.new()
		cm.radius = r
		cm.height = len
		cm.radial_segments = 12
		cm.rings = 4
		_caps[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = _caps[key]
	mi.material_override = _mat(c)
	mi.position = Vector3(0, (y0 + y1) * 0.5, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func build(variant: int, shadows: bool = false) -> Node3D:
	var o: Dictionary = OUTFITS[variant % OUTFITS.size()]
	var root := Node3D.new()
	var piv := {}
	var rest := {}
	var mk := func(nm: String, parent: Node3D, pos: Vector3) -> Node3D:
		var n := Node3D.new()
		n.name = nm
		n.position = pos
		parent.add_child(n)
		piv[nm] = n
		rest[nm] = pos
		return n
	var long: bool = bool(o.get("long", false))
	var sw := 1.0 if long else 1.14
	var hips: Node3D = mk.call("hips", root, Vector3(0, 0.92, 0))
	_add_sphere(hips, Vector3(0, -0.02, 0), Vector3(0.17 * sw, 0.13, 0.115), o.pants, shadows)
	_add_box(hips, Vector3(0, 0.07, 0), Vector3(0.36 * sw, 0.045, 0.24), Color(0.25, 0.17, 0.1), shadows)
	var torso: Node3D = mk.call("torso", hips, Vector3(0, 0.1, 0))
	_add_sphere(torso, Vector3(0, 0.17, 0), Vector3(0.185 * sw, 0.2, 0.12), o.jacket, shadows)
	_add_sphere(torso, Vector3(0, 0.3, 0), Vector3(0.2 * sw, 0.11, 0.12), o.jacket, shadows)
	_add_sphere(torso, Vector3(0, 0.2, -0.15), Vector3(0.14, 0.17, 0.07), o.pack, shadows)
	var head: Node3D = mk.call("head", torso, Vector3(0, 0.42, 0))
	_add_cap(head, 0.0, 0.04, 0.055 if long else 0.065, o.skin, shadows)
	_add_sphere(head, Vector3(0, 0.2, 0), Vector3(0.2, 0.21, 0.195), o.skin, shadows)
	if long:
		_add_sphere(head, Vector3(0, 0.29, -0.025), Vector3(0.212, 0.14, 0.21), o.hair, shadows)
		_add_sphere(head, Vector3(0, 0.18, -0.12), Vector3(0.19, 0.17, 0.1), o.hair, shadows)
		for sx2 in [-1.0, 1.0]:
			_add_sphere(head, Vector3(0.17 * sx2, 0.13, -0.02), Vector3(0.05, 0.17, 0.09), o.hair, shadows)
	else:
		_add_sphere(head, Vector3(0, 0.315, -0.03), Vector3(0.212, 0.125, 0.205), o.hair, shadows)
		_add_sphere(head, Vector3(0, 0.22, -0.1), Vector3(0.19, 0.14, 0.08), o.hair, shadows)
		for sx3 in [-1.0, 1.0]:
			_add_sphere(head, Vector3(0.18 * sx3, 0.22, 0.0), Vector3(0.03, 0.07, 0.08), o.hair, shadows)
		_add_box(head, Vector3(0, 0.07, 0.06), Vector3(0.15, 0.07, 0.13), o.skin, shadows)
	for sx in [-1.0, 1.0]:
		var ew := 0.046 if long else 0.036
		var eh := 0.054 if long else 0.04
		_add_sphere(head, Vector3(0.075 * sx, 0.215, 0.165), Vector3(ew, eh, 0.03), Color(1, 1, 1), shadows)
		_add_sphere(head, Vector3(0.075 * sx, 0.212, 0.19), Vector3(0.02, 0.026, 0.015), Color(0.1, 0.1, 0.18), shadows)
		_add_sphere(head, Vector3(0.2 * sx, 0.2, 0.0), Vector3(0.025, 0.045, 0.035), o.skin, shadows)
		if not long:
			_add_box(head, Vector3(0.075 * sx, 0.262, 0.178), Vector3(0.07, 0.016, 0.02), o.hair, shadows)
	_add_sphere(head, Vector3(0, 0.185, 0.2), Vector3(0.03 if not long else 0.025, 0.026, 0.024), (o.skin as Color).darkened(0.1), shadows)
	if bool(o.get("beard", false)):
		_add_sphere(head, Vector3(0, 0.075, 0.09), Vector3(0.14, 0.055, 0.1), (o.hair as Color), shadows)
		_add_box(head, Vector3(0, 0.125, 0.2), Vector3(0.06, 0.012, 0.012), Color(0.55, 0.25, 0.25), shadows)
	else:
		_add_box(head, Vector3(0, 0.12, 0.185), Vector3(0.06, 0.012, 0.012), Color(0.7, 0.28, 0.3), shadows)
	for side in [1.0, -1.0]:
		var sn := "L" if side > 0.0 else "R"
		var arm: Node3D = mk.call("arm" + sn, torso, Vector3(0.235 * side * sw, 0.34, 0))
		_add_sphere(arm, Vector3.ZERO, Vector3(0.075, 0.075, 0.075) * (1.0 if long else 1.15), o.jacket, shadows)
		_add_cap(arm, 0.0, -0.22, 0.062 if long else 0.07, o.jacket, shadows)
		var fore: Node3D = mk.call("fore" + sn, arm, Vector3(0, -0.27, 0))
		_add_cap(fore, 0.0, -0.18, 0.052 if long else 0.06, o.jacket, shadows)
		_add_sphere(fore, Vector3(0, -0.3, 0.01), Vector3(0.062, 0.07, 0.058), Color(0.2, 0.2, 0.24), shadows)
		var leg: Node3D = mk.call("leg" + sn, hips, Vector3(0.09 * side, -0.06, 0))
		_add_cap(leg, 0.0, -0.34, 0.088 if long else 0.095, o.pants, shadows)
		var shin: Node3D = mk.call("shin" + sn, leg, Vector3(0, -0.42, 0.01))
		_add_cap(shin, 0.0, -0.28, 0.07 if long else 0.076, o.pants, shadows)
		_add_sphere(shin, Vector3(0, -0.38, 0.05), Vector3(0.075, 0.06, 0.125), o.boots, shadows)
		_add_cap(shin, -0.26, -0.33, 0.078 if long else 0.084, o.boots, shadows)
	root.set_meta("pivots", piv)
	root.set_meta("rest", rest)
	return root
