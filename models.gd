extends RefCounted
# Furniture, homeowner and pet models, assembled in code from rounded boxes, cylinders and spheres.
# Every builder returns a Node3D centred on its footprint and sitting on the floor.

const WOOD := 0x6b4a2e
const DARKWOOD := 0x3d2a1c
const WHITE := 0xe8e6e0
const STEEL := 0xa9b0b8

static var _mats := {}
static var _meshes := {}

static func col(h: int) -> Color:
	return Color(((h >> 16) & 255) / 255.0, ((h >> 8) & 255) / 255.0, (h & 255) / 255.0)

static func M(h: int, rough: float = 0.82, metal: float = 0.0, emit: int = -1, emit_e: float = 1.0) -> StandardMaterial3D:
	var key := "%d|%.2f|%.2f|%d|%.2f" % [h, rough, metal, emit, emit_e]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col(h)
	m.roughness = rough
	m.metallic = metal
	if emit >= 0:
		m.emission_enabled = true
		m.emission = col(emit)
		m.emission_energy_multiplier = emit_e
	_mats[key] = m
	return m

static func glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0, 0, 0)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m

static func rbox_mesh(w: float, h: float, d: float, r: float) -> Mesh:
	var key := "b%.3f,%.3f,%.3f,%.3f" % [w, h, d, r]
	if _meshes.has(key):
		return _meshes[key]
	var half := Vector3(w, h, d) * 0.5
	r = minf(r, minf(half.x, minf(half.y, half.z)) * 0.98)
	var mesh: Mesh
	if r < 0.004:
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, d)
		mesh = bm
	else:
		var inner := half - Vector3(r, r, r)
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var idx := PackedInt32Array()
		for a in 3:
			var u := (a + 1) % 3
			var v := (a + 2) % 3
			var cu := [-half[u], -inner[u], inner[u], half[u]]
			var cv := [-half[v], -inner[v], inner[v], half[v]]
			for s in [-1.0, 1.0]:
				var base := verts.size()
				for i in 4:
					for j in 4:
						var p := Vector3.ZERO
						p[a] = s * half[a]
						p[u] = cu[i]
						p[v] = cv[j]
						var q := Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
						var n := (p - q).normalized()
						verts.append(q + n * r)
						norms.append(n)
				for i in 3:
					for j in 3:
						var q0 := base + i * 4 + j
						var q1 := base + (i + 1) * 4 + j
						var q2 := base + (i + 1) * 4 + j + 1
						var q3 := base + i * 4 + j + 1
						for tri in [[q0, q1, q2], [q0, q2, q3]]:
							var t0: int = tri[0]
							var t1: int = tri[1]
							var t2: int = tri[2]
							var c := (verts[t1] - verts[t0]).cross(verts[t2] - verts[t0])
							if c.dot(norms[t0] + norms[t1] + norms[t2]) > 0.0:
								idx.append(t0); idx.append(t2); idx.append(t1)
							else:
								idx.append(t0); idx.append(t1); idx.append(t2)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh = am
	_meshes[key] = mesh
	return mesh

static func _mi(g: Node3D, mesh: Mesh, m: Material, x: float, y: float, z: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = Vector3(x, y, z)
	g.add_child(mi)
	return mi

static func B(g: Node3D, w: float, h: float, d: float, m: Material, x: float = 0.0, y: float = 0.0, z: float = 0.0, r: float = 0.04) -> MeshInstance3D:
	return _mi(g, rbox_mesh(w, h, d, r), m, x, y, z)

static func C(g: Node3D, rt: float, rb: float, h: float, m: Material, x: float = 0.0, y: float = 0.0, z: float = 0.0, seg: int = 20) -> MeshInstance3D:
	var key := "c%.3f,%.3f,%.3f,%d" % [rt, rb, h, seg]
	if not _meshes.has(key):
		var cm := CylinderMesh.new()
		cm.top_radius = rt
		cm.bottom_radius = rb
		cm.height = h
		cm.radial_segments = seg
		cm.rings = 1
		_meshes[key] = cm
	return _mi(g, _meshes[key], m, x, y, z)

static func Sp(g: Node3D, r: float, m: Material, x: float = 0.0, y: float = 0.0, z: float = 0.0) -> MeshInstance3D:
	var key := "s%.3f" % r
	if not _meshes.has(key):
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 20
		sm.rings = 12
		_meshes[key] = sm
	return _mi(g, _meshes[key], m, x, y, z)

static func build(type: String, w: float, h: float, o: Dictionary) -> Node3D:
	var g := Node3D.new()
	match type:
		"bed":
			var wd := M(DARKWOOD)
			B(g, w - 0.1, 0.3, h - 0.1, wd, 0, 0.15, 0)
			B(g, w - 0.16, 0.22, h - 0.2, M(WHITE, 0.9), 0, 0.41, 0, 0.08)
			B(g, w - 0.12, 0.1, (h - 0.2) * 0.62, M(0x3f587e, 0.95), 0, 0.55, (h - 0.2) * 0.19, 0.05)
			B(g, w - 0.04, 1.0, 0.1, wd, 0, 0.5, -h / 2 + 0.06)
			var n := 2 if w > 1.5 else 1
			for i in n:
				var px := 0.0
				if n == 2:
					px = 0.45 if i == 1 else -0.45
				B(g, 0.62, 0.14, 0.4, M(0xf4f1ea, 0.95), px, 0.58, -h / 2 + 0.42, 0.07)
		"nightstand":
			B(g, 0.66, 0.5, 0.6, M(DARKWOOD), 0, 0.25, 0)
			B(g, 0.5, 0.02, 0.02, M(0xc9a25a, 0.4, 0.6), 0, 0.3, 0.31, 0)
			C(g, 0.1, 0.12, 0.04, M(0x2a2a2a), 0, 0.52, 0)
			C(g, 0.02, 0.02, 0.3, M(0x2a2a2a), 0, 0.68, 0, 8)
			var sm := StandardMaterial3D.new()
			sm.albedo_color = col(0xe9d9b0)
			sm.roughness = 1.0
			sm.emission_enabled = true
			sm.emission = Color(1.0, 0.66, 0.35)
			sm.emission_energy_multiplier = 0.0
			var shade := C(g, 0.11, 0.19, 0.24, sm, 0, 0.9, 0)
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if o.get("lamp", false):
				g.set_meta("lamp_shade", sm)
		"sofa", "armchair":
			var f := M(0x556579, 0.95)
			var d := minf(h, 1.0) - 0.12
			B(g, w - 0.1, 0.36, d, f, 0, 0.24, 0, 0.1)
			B(g, w - 0.1, 0.52, 0.24, f, 0, 0.56, d / 2 - 0.12, 0.1)
			B(g, 0.2, 0.52, d, f, -w / 2 + 0.15, 0.4, 0, 0.09)
			B(g, 0.2, 0.52, d, f, w / 2 - 0.15, 0.4, 0, 0.09)
			var n := maxi(1, roundi(w - 0.4))
			var cw := (w - 0.5) / n
			for i in n:
				B(g, cw - 0.04, 0.12, d - 0.34, M(0x61738a, 1.0), -w / 2 + 0.25 + cw * (i + 0.5), 0.46, -0.1, 0.05)
		"coffee":
			var wd := M(WOOD, 0.5)
			B(g, w - 0.2, 0.06, h - 0.3, wd, 0, 0.4, 0, 0.02)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					B(g, 0.06, 0.38, 0.06, wd, sx * (w / 2 - 0.2), 0.19, sz * (h / 2 - 0.25), 0.01)
			C(g, 0.08, 0.06, 0.1, M(0xdad4c5, 0.4), w / 2 - 0.4, 0.48, 0.05, 14)
		"tv":
			B(g, w - 0.2, 0.42, 0.46, M(DARKWOOD), 0, 0.21, -0.2)
			B(g, w - 0.55, 0.72, 0.05, M(0x0c0d10, 0.12, 0.4), 0, 0.98, -0.25, 0.015)
			B(g, 0.4, 0.2, 0.2, M(0x15161a), 0, 0.5, -0.25, 0.02)
		"counter":
			B(g, w - 0.02, 0.86, 0.66, M(0x8a8f86), 0, 0.43, -0.14, 0.02)
			B(g, w, 0.06, 0.74, M(0xd9d5cc, 0.25), 0, 0.89, -0.12, 0.02)
			for i in roundi(w):
				B(g, 0.84, 0.66, 0.02, M(0x7c8178), -w / 2 + 0.5 + i, 0.44, 0.2, 0.01)
			B(g, 0.6, 0.02, 0.42, M(0x40464c, 0.3, 0.7), -w / 2 + 1.5, 0.925, -0.12, 0.005)
			C(g, 0.02, 0.02, 0.26, M(STEEL, 0.25, 0.8), -w / 2 + 1.5, 1.05, -0.36, 8)
			if w >= 3:
				B(g, 0.8, 0.02, 0.6, M(0x111214, 0.15), w / 2 - 0.6, 0.925, -0.12, 0.005)
				for a in [-0.2, 0.2]:
					for b in [-0.15, 0.15]:
						C(g, 0.09, 0.09, 0.02, M(0x2a2c30), w / 2 - 0.6 + a, 0.94, -0.12 + b, 14)
		"fridge":
			B(g, 0.9, 1.8, 0.8, M(0xb9bec4, 0.3, 0.6), 0, 0.9, -0.05, 0.05)
			B(g, 0.03, 0.5, 0.04, M(0x55595e, 0.3, 0.8), 0.34, 1.3, 0.37, 0.01)
			B(g, 0.03, 0.3, 0.04, M(0x55595e, 0.3, 0.8), 0.34, 0.5, 0.37, 0.01)
			B(g, 0.9, 0.012, 0.02, M(0x303338), 0, 0.72, 0.355, 0)
		"table":
			var wd := M(WOOD, 0.5)
			B(g, w - 0.3, 0.07, h - 0.3, wd, 0, 0.74, 0, 0.03)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					B(g, 0.08, 0.72, 0.08, wd, sx * (w / 2 - 0.3), 0.36, sz * (h / 2 - 0.3), 0.01)
			C(g, 0.16, 0.1, 0.09, M(0x8fa7b8, 0.3), 0, 0.82, 0, 18)
			var k := 0
			for a in [0.0, 2.1, 4.2]:
				Sp(g, 0.06, M(0xd9b23a if k == 0 else 0xc9552e, 0.6), cos(a) * 0.06, 0.89, sin(a) * 0.06)
				k += 1
		"desk":
			var wd := M(0x7a5a3c, 0.55)
			B(g, w - 0.1, 0.06, 0.72, wd, 0, 0.74, -0.1, 0.02)
			B(g, 0.05, 0.72, 0.66, wd, -w / 2 + 0.1, 0.36, -0.1, 0.01)
			B(g, 0.45, 0.72, 0.66, wd, w / 2 - 0.3, 0.36, -0.1, 0.02)
			B(g, 0.8, 0.46, 0.04, glow_mat(Color(0.2, 0.34, 0.9), 1.6), -0.15, 1.12, -0.32, 0.01)
			B(g, 0.08, 0.14, 0.05, M(0x1a1b1f), -0.15, 0.84, -0.33, 0.01)
			B(g, 0.5, 0.02, 0.16, M(0x1a1b1f), -0.15, 0.78, 0.02, 0.005)
		"chair":
			var f := M(0x24262c, 0.9)
			C(g, 0.26, 0.26, 0.05, M(0x1a1b1f), 0, 0.06, 0, 5)
			C(g, 0.03, 0.03, 0.4, M(STEEL, 0.3, 0.8), 0, 0.27, 0, 8)
			B(g, 0.46, 0.08, 0.46, f, 0, 0.5, 0, 0.04)
			B(g, 0.44, 0.5, 0.07, f, 0, 0.82, 0.22, 0.035)
		"bookshelf":
			var wd := M(DARKWOOD)
			B(g, w - 0.06, 1.75, 0.38, wd, 0, 0.875, -0.28, 0.02)
			var cols := [0x8c3b2e, 0x2e5d7a, 0x3f6b46, 0xb08a3a, 0x6a4a7c, 0xcfc8b6, 0x303640]
			for s in 4:
				var x := -w / 2 + 0.12
				while x < w / 2 - 0.18:
					var bw := snappedf(0.05 + randf() * 0.07, 0.01)
					var bh := snappedf(0.24 + randf() * 0.1, 0.02)
					B(g, bw, bh, 0.2, M(cols[randi() % cols.size()], 0.7), x + bw / 2, 0.14 + s * 0.42 + bh / 2, -0.08, 0.006)
					x += bw + 0.008
				B(g, w - 0.1, 0.03, 0.3, wd, 0, 0.12 + s * 0.42, -0.1, 0.005)
		"toilet":
			var p := M(0xf2f1ec, 0.2)
			C(g, 0.17, 0.14, 0.34, p, 0, 0.17, 0.05)
			C(g, 0.24, 0.2, 0.1, p, 0, 0.39, 0.08)
			C(g, 0.23, 0.23, 0.03, p, 0, 0.455, 0.08)
			B(g, 0.46, 0.36, 0.18, p, 0, 0.6, -0.26, 0.04)
			B(g, 0.08, 0.02, 0.03, M(STEEL, 0.3, 0.8), 0.14, 0.72, -0.16, 0.005)
		"tub":
			B(g, w - 0.1, 0.56, h - 0.14, M(0xf2f1ec, 0.18), 0, 0.28, 0, 0.1)
			B(g, w - 0.34, 0.03, h - 0.38, M(0x7fa1b3, 0.05, 0.1), 0, 0.555, 0, 0.012)
			C(g, 0.025, 0.025, 0.2, M(STEEL, 0.2, 0.9), -w / 2 + 0.25, 0.66, 0, 8)
		"vanity":
			B(g, 0.84, 0.8, 0.6, M(0xdedbd2), 0, 0.4, 0, 0.03)
			B(g, 0.9, 0.05, 0.66, M(0xf2f1ec, 0.2), 0, 0.83, 0, 0.02)
			C(g, 0.2, 0.15, 0.04, M(0xc5cbd0, 0.15), 0, 0.845, 0.03)
			C(g, 0.02, 0.02, 0.18, M(STEEL, 0.2, 0.9), 0, 0.95, -0.2, 8)
		"washer":
			B(g, 0.9, 0.92, 0.84, M(0xd6d9dc if o.get("dryer", false) else 0xf0f0ee, 0.35), 0, 0.46, 0, 0.04)
			var d := C(g, 0.26, 0.26, 0.04, M(0x1b2530, 0.1, 0.5), 0, 0.46, -0.43, 24)
			d.rotation.x = PI / 2
			var rr := C(g, 0.31, 0.31, 0.03, M(STEEL, 0.3, 0.8), 0, 0.46, -0.42, 24)
			rr.rotation.x = PI / 2
			B(g, 0.8, 0.1, 0.02, M(0x2a2d33), 0, 0.84, -0.43, 0.005)
		"basket":
			C(g, 0.32, 0.25, 0.5, M(0xb39468, 1.0), 0, 0.25, 0, 14)
			Sp(g, 0.24, M(0xcfd6e0, 1.0), 0.03, 0.5, 0).scale = Vector3(1, 0.5, 1)
		"dresser":
			B(g, w - 0.12, 0.86, 0.56, M(WOOD, 0.6), 0, 0.43, -0.16, 0.03)
			for i in 3:
				B(g, w - 0.24, 0.22, 0.02, M(0x7a5636, 0.6), 0, 0.17 + i * 0.27, 0.125, 0.008)
				for s in [-1.0, 1.0]:
					Sp(g, 0.025, M(0xc9a25a, 0.35, 0.7), s * (w / 2 - 0.45), 0.17 + i * 0.27, 0.15)
		"wardrobe":
			B(g, w - 0.14, 1.9, h - 0.1, M(DARKWOOD, 0.7), 0, 0.95, 0, 0.03)
			B(g, 0.02, 1.7, 0.02, M(0x1c120b), w / 2 - 0.07, 0.95, 0, 0)
		"plant":
			C(g, 0.22, 0.16, 0.34, M(0x9a5b3c, 0.9), 0, 0.17, 0)
			C(g, 0.03, 0.03, 0.5, M(0x3c2f22), 0, 0.55, 0, 6)
			var lf := M(0x2f6a3c, 0.7)
			for i in 9:
				var a := i * 0.7
				var r := 0.1 + (i % 3) * 0.09
				var s := Sp(g, 0.2, lf, cos(a) * r, 0.75 + (i % 4) * 0.13, sin(a) * r)
				s.scale = Vector3(1, 0.38, 0.6)
				s.rotation = Vector3(sin(a) * 0.6, a, cos(a) * 0.6)
		"rug":
			var c := col(int(o.get("c", 0x5a4a6a)))
			var m1 := StandardMaterial3D.new()
			m1.albedo_color = c * 0.32
			m1.roughness = 1.0
			var m2 := StandardMaterial3D.new()
			m2.albedo_color = c * 0.6
			m2.roughness = 1.0
			B(g, w - 0.15, 0.03, h - 0.15, m1, 0, 0.015, 0, 0.01).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			B(g, w - 0.5, 0.02, h - 0.5, m2, 0, 0.03, 0, 0.004).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"petbed":
			C(g, 0.44, 0.48, 0.14, M(0x7c4f3e, 1.0), 0, 0.07, 0, 24)
			C(g, 0.33, 0.33, 0.04, M(0xc9b79a, 1.0), 0, 0.14, 0, 24)
		"car":
			var p := M(0x7c1f24, 0.25, 0.6)
			B(g, w - 0.3, 0.5, h - 0.25, p, 0, 0.5, 0, 0.16)
			B(g, w - 0.45, 0.42, h * 0.5, M(0x121820, 0.1, 0.6), 0, 0.93, 0.1, 0.16)
			B(g, w - 0.42, 0.06, h * 0.46, p, 0, 1.15, 0.1, 0.03)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var wh := C(g, 0.3, 0.3, 0.2, M(0x101012, 0.9), sx * (w / 2 - 0.2), 0.3, sz * (h / 2 - 0.75), 22)
					wh.rotation.z = PI / 2
				B(g, 0.28, 0.1, 0.04, M(0xf5efd2, 0.2), sx * (w / 2 - 0.45), 0.55, -h / 2 + 0.13, 0.02)
	return g

static func _limb(g: Node3D, x: float, y: float, length: float, r: float, m: Material, foot: bool, skin: Material) -> Node3D:
	var p := Node3D.new()
	p.position = Vector3(x, y, 0)
	C(p, r, r * 0.9, length, m, 0, -length / 2, 0, 12)
	if foot:
		B(p, 0.13, 0.07, 0.24, M(0x8a7a66), 0, -length - 0.02, 0.05, 0.03)
	else:
		Sp(p, 0.065, skin, 0, -length - 0.03, 0)
	g.add_child(p)
	return p

static func person(pj_h: int = 0x4f6896, pj2_h: int = 0x42587f, hair_h: int = 0x2e2420) -> Node3D:
	var g := Node3D.new()
	var pj := M(pj_h, 0.95)
	var pj2 := M(pj2_h, 0.95)
	var skin := M(0xd3a27d, 0.6)
	var hair := M(hair_h, 1.0)
	C(g, 0.19, 0.23, 0.62, pj, 0, 0.98, 0)
	Sp(g, 0.19, pj, 0, 1.29, 0).scale = Vector3(1, 0.5, 0.95)
	Sp(g, 0.165, skin, 0, 1.5, 0.01)
	Sp(g, 0.172, hair, 0, 1.535, -0.03).scale = Vector3(1, 0.85, 1)
	C(g, 0.06, 0.07, 0.08, skin, 0, 1.35, 0, 10)
	Sp(g, 0.022, M(0x1b1b1b), -0.06, 1.51, 0.155)
	Sp(g, 0.022, M(0x1b1b1b), 0.06, 1.51, 0.155)
	g.set_meta("leg_l", _limb(g, -0.1, 0.68, 0.62, 0.085, pj2, true, skin))
	g.set_meta("leg_r", _limb(g, 0.1, 0.68, 0.62, 0.085, pj2, true, skin))
	g.set_meta("arm_l", _limb(g, -0.27, 1.26, 0.5, 0.062, pj, false, skin))
	var arm_r := _limb(g, 0.27, 1.26, 0.5, 0.062, pj, false, skin)
	g.set_meta("arm_r", arm_r)
	var fl := C(arm_r, 0.035, 0.045, 0.2, M(0x202226, 0.4, 0.6), 0, -0.56, 0.08, 12)
	fl.rotation.x = PI / 2
	return g

static func pet(kind: String) -> Node3D:
	var g := Node3D.new()
	var cat := kind == "cat"
	var fur := M(0x2b2b33 if cat else 0xb5834f, 1.0)
	var dark := M(0x1b1b21 if cat else 0x7a5632, 1.0)
	var body := Node3D.new()
	g.add_child(body)
	B(body, 0.26, 0.24, 0.62, fur, 0, 0.36, 0, 0.1)
	B(body, 0.22, 0.2, 0.24, fur, 0, 0.52, 0.38, 0.08)
	B(body, 0.12, 0.1, 0.14, fur if cat else dark, 0, 0.47, 0.53, 0.04)
	Sp(body, 0.025, M(0x111111), 0, 0.5, 0.6)
	for s in [-1.0, 1.0]:
		var e := B(body, 0.07, 0.12 if cat else 0.13, 0.05, dark, s * 0.09, 0.66 if cat else 0.6, 0.36, 0.02)
		if not cat:
			e.rotation.z = s * -0.5
		Sp(body, 0.018, glow_mat(Color(0.8, 0.85, 0.3), 1.5) if cat else M(0x111111), s * 0.06, 0.55, 0.5)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			C(body, 0.045, 0.04, 0.26, fur, sx * 0.09, 0.13, sz * 0.22, 8)
	var tail := Node3D.new()
	tail.position = Vector3(0, 0.44, -0.3)
	C(tail, 0.03, 0.02, 0.42 if cat else 0.3, dark, 0, 0.19 if cat else 0.13, -0.03, 8)
	tail.rotation.x = -0.6
	body.add_child(tail)
	g.set_meta("tail", tail)
	g.set_meta("body", body)
	g.scale = Vector3.ONE * (0.8 if cat else 1.1)
	return g
