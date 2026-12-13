class_name ShipMeshFactory
extends RefCounted
## Proceduralne modele okrętów (decyzja 003): kadłub budowany z przekrojów
## (ostry dziób, pawęż na rufie, linia wodna w kolorze antyporostowym),
## piętrowe nadbudówki z oknami mostka, wieże o skośnych pancerzach, kominy
## z czarnymi czapami, maszty trójnożne i piana przy burtach (decyzja 006).
## Klasy wg długości: 4 = pancernik, 3 = krążownik, 2 = niszczyciel, 1 = okręt podwodny.

const CLASS_NAMES := {5: "Okręt flagowy", 4: "Pancernik", 3: "Krążownik", 2: "Niszczyciel", 1: "Okręt podwodny"}

const HULL_GREY := Color("#6d7782")
const DECK_GREY := Color("#4f5862")
const DECK_WOOD := Color("#6f6352")
const ANTIFOUL := Color("#7c2f25")
const BOOT_TOP := Color("#1c1f22")
const STEEL_DARK := Color("#3b4148")
const SUB_BLACK := Color("#24282c")


const SHIP_SHADER := preload("res://assets/shaders/ship.gdshader")


## Zwykły materiał (boje i drobne elementy spoza okrętów).
static func _mat(color: Color, roughness := 0.65, metallic := 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


## Materiał okrętu z proceduralną teksturą (shader ship.gdshader, tryby opisane w nim).
static func _ship_mat(mode: int, color: Color, tint: Color, livery: Dictionary = {}) -> ShaderMaterial:
	# Materiały są wspólne dla okrętów o tym samym kolorze: mniej zmian stanu karty graficznej.
	var pattern := int(livery.get("pattern", 0)) if mode <= 1 else 0
	var key := [mode, color, tint, pattern, livery.get("pattern_color", Color.BLACK), livery.get("antifoul", Color.BLACK)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = SHIP_SHADER
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("pattern", pattern)
	if livery.has("pattern_color"):
		m.set_shader_parameter("pattern_color", livery["pattern_color"])
	if livery.has("antifoul"):
		m.set_shader_parameter("antifoul", livery["antifoul"])
	_mat_cache[key] = m
	return m


static var _mat_cache: Dictionary = {}


static func _hull_mat(tint: Color, sub := false, livery: Dictionary = {}) -> ShaderMaterial:
	return _ship_mat(3 if sub else 1, livery.get("hull", HULL_GREY), tint, livery)


const FOAM_SHADER := preload("res://assets/shaders/foam.gdshader")
static var _foam_mat: ShaderMaterial


## Wspólny materiał piany wszystkich okrętów; Ocean aktualizuje w nim czas fal.
static func foam_material() -> ShaderMaterial:
	if _foam_mat == null:
		_foam_mat = ShaderMaterial.new()
		_foam_mat.shader = FOAM_SHADER
	return _foam_mat


## Połowa szerokości kadłuba w przekroju t (rufa -1 → dziób 1) na poziomie pokładu.
static func _half_w(t: float, beam: float, sub: bool) -> float:
	if sub:
		return beam * 0.5 * sqrt(maxf(0.0, 1.0 - pow(absf(t), 2.6)))
	if t > 0.0:
		return beam * 0.5 * (1.0 - pow(t, 2.2))  # ostry dziób
	return beam * 0.5 * (1.0 - pow(-t, 5.0) * 0.55)  # pełna rufa z pawężą


static func _sheer(t: float, freeboard: float, sub: bool) -> float:
	return freeboard + (pow(maxf(t, 0.0), 2.0) * freeboard * 0.6 if not sub else 0.0)


## Punkt przekroju: t wzdłuż okrętu, a od pokładu (0) do stępki (1). Burta po stronie +z.
static func _section_point(t: float, a: float, length: float, beam: float, freeboard: float, draft: float, sub: bool) -> Vector3:
	var w := _half_w(t, beam, sub)
	var top := _sheer(t, freeboard, sub)
	var x := t * length * 0.5
	if sub:
		return Vector3(x, lerpf(top, -draft, 0.5 - 0.5 * cos(a * PI)), w * sin(a * PI))
	var z := w * (0.35 + 0.65 * cos(a * PI * 0.5))
	# Wychylenie dziobu: górna część burty rozchyla się na zewnątrz (lepiej tnie fale).
	var flare := pow(clampf((t - 0.35) / 0.65, 0.0, 1.0), 1.4) * (1.0 - pow(t, 6.0))
	z += beam * 0.07 * flare * pow(1.0 - a, 2.0)
	return Vector3(x, lerpf(top, -draft, a), z)


## Kadłub z przekrojów wzdłuż osi X.
static func _hull(length: float, beam: float, freeboard: float, draft: float, rings := 32, sub := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section := 10
	var rows: Array = []
	for i in rings + 1:
		var t := lerpf(-1.0, 1.0, float(i) / rings)
		var ring: Array = []
		for j in section + 1:
			ring.append(_section_point(t, float(j) / section, length, beam, freeboard, draft, sub))
		rows.append(ring)

	for side in [1.0, -1.0]:
		for i in rings:
			for j in section:
				var quad := [rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]]
				var pts: Array[Vector3] = []
				for p in quad:
					pts.append(Vector3(p.x, p.y, p.z * side))
				var order := [0, 1, 2, 0, 2, 3] if side > 0 else [0, 2, 1, 0, 3, 2]
				for k in order:
					st.add_vertex(pts[k])
	# Pawęż (płaska rufa).
	if not sub:
		var stern: Array = rows[0]
		for j in section:
			var p0: Vector3 = stern[j]
			var p1: Vector3 = stern[j + 1]
			for p in [p0, p1, Vector3(p0.x, p0.y, -p0.z), p1, Vector3(p1.x, p1.y, -p1.z), Vector3(p0.x, p0.y, -p0.z)]:
				st.add_vertex(p)
	st.generate_normals()
	var mesh := st.commit()

	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings:
		var a: Vector3 = rows[i][0]
		var b: Vector3 = rows[i + 1][0]
		var lift := Vector3(0, 0.002, 0)
		for p in [Vector3(a.x, a.y, -a.z), Vector3(b.x, b.y, -b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, a.y, -a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, a.y, a.z)]:
			deck.set_normal(Vector3.UP)
			deck.add_vertex(p + lift)
	deck.commit(mesh)
	return mesh


## Piana przy burtach: pas wokół linii wodnej, szerszy przy dziobie (fala dziobowa)
## i na rufie. UV.x biegnie wzdłuż obwodu, UV.y od burty (0) na zewnątrz (1),
## COLOR.a to siła piany.
static func _foam(length: float, beam: float, freeboard: float, draft: float, sub: bool) -> ArrayMesh:
	var n := 40
	var outline: Array[Vector3] = []
	var strength: Array[float] = []
	var widths: Array[float] = []
	for side in [1.0, -1.0]:
		for k in n + 1:
			var i := k if side > 0 else n - k
			var t := lerpf(-0.995, 0.995, float(i) / n)
			# Szukamy a, dla którego przekrój przecina linię wody (y = 0).
			var lo := 0.0
			var hi := 1.0
			for _it in 16:
				var mid := (lo + hi) * 0.5
				if _section_point(t, mid, length, beam, freeboard, draft, sub).y > 0.0:
					lo = mid
				else:
					hi = mid
			var p := _section_point(t, lo, length, beam, freeboard, draft, sub)
			outline.append(Vector3(p.x, 0.0, p.z * side))
			var bow := smoothstep(0.55, 1.0, t)
			var stern := smoothstep(-0.6, -1.0, t)
			strength.append(0.7 + bow * 0.3 + stern * 0.3)
			widths.append(0.07 + bow * 0.16 + stern * 0.1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := outline.size()
	var u := 0.0
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	var us: Array[float] = []
	for k in count:
		var prev := outline[(k - 1 + count) % count]
		var next := outline[(k + 1) % count]
		var tangent := (next - prev).normalized()
		var normal := Vector3(tangent.z, 0.0, -tangent.x)
		if normal.dot(outline[k]) < 0.0:
			normal = -normal
		var o := outline[k]
		# Przy samym dziobie fala wychodzi do przodu.
		if absf(o.z) < beam * 0.12 and o.x > 0.0:
			normal = (normal + Vector3(1.2, 0, 0)).normalized()
		inner.append(o - normal * 0.006 + Vector3(0, 0.004, 0))
		outer.append(o + normal * widths[k] + Vector3(0, 0.004, 0))
		if k > 0:
			u += outline[k].distance_to(outline[k - 1])
		us.append(u)
	for k in count:
		var k2 := (k + 1) % count
		var u2 := us[k2] if k2 > 0 else u + outline[k].distance_to(outline[0])
		var verts := [[inner[k], Vector2(us[k], 0.0), strength[k]], [outer[k], Vector2(us[k], 1.0), strength[k]],
				[outer[k2], Vector2(u2, 1.0), strength[k2]], [inner[k2], Vector2(u2, 0.0), strength[k2]]]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_uv(verts[idx][1])
			st.set_color(Color(1, 1, 1, verts[idx][2]))
			st.set_normal(Vector3.UP)
			st.add_vertex(verts[idx][0])
	return st.commit()


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot := Vector3.ZERO, segments := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = segments
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


## Bryła o skośnych ścianach (ścięty prostopadłościan): podstawa x w [bot.x, bot.y],
## z w [-bot.z, bot.z], górna ściana analogicznie z `top`, wysokość h; pos to środek podstawy.
static func _prism(parent: Node3D, bot: Vector3, top: Vector3, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var b := [Vector3(bot.x, 0, -bot.z), Vector3(bot.y, 0, -bot.z), Vector3(bot.y, 0, bot.z), Vector3(bot.x, 0, bot.z)]
	var t := [Vector3(top.x, h, -top.z), Vector3(top.y, h, -top.z), Vector3(top.y, h, top.z), Vector3(top.x, h, top.z)]
	var faces := [[t[0], t[1], t[2], t[3]], [b[3], b[2], b[1], b[0]], [b[0], b[1], t[1], t[0]],
			[b[1], b[2], t[2], t[1]], [b[2], b[3], t[3], t[2]], [b[3], b[0], t[0], t[3]]]
	var center := Vector3((bot.x + bot.y) * 0.5, h * 0.5, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in faces:
		var q: Array = f
		var fc: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
		var nrm: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
		if nrm.length() < 1e-8:
			nrm = (q[2] - q[0]).cross(q[3] - q[0])
		if nrm.dot(fc - center) > 0.0:
			q = [q[3], q[2], q[1], q[0]]
		else:
			nrm = -nrm
		nrm = nrm.normalized()
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.add_vertex(q[idx])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## Piętro nadbudówki o lekko pochylonych ścianach, z cienką płytą dachu.
## Zwraca wysokość dachu. Z `glass` dostaje pas okien mostka i skrzydła mostka.
static func _level(parent: Node3D, x: float, y: float, ln: float, w: float, h: float, mat: Material, roof: Material, glass: Material = null, wings := 0.0) -> float:
	var inset := minf(0.012, h * 0.15)
	_prism(parent, Vector3(-ln * 0.5, ln * 0.5, w * 0.5), Vector3(-ln * 0.5 + inset, ln * 0.5 - inset * 0.5, w * 0.5 - inset), h, Vector3(x, y, 0), mat)
	_box(parent, Vector3(ln - inset * 0.5, 0.006, w - inset * 1.4), Vector3(x + inset * 0.25, y + h + 0.003, 0), roof)
	if glass:
		# Pas okien dopasowany do pochylonych ścian, odsunięty o włos na zewnątrz.
		var f0 := 0.56
		var f1 := 0.92
		var e := 0.0015
		_prism(parent, Vector3(-ln * 0.5 + inset * f0 - e, ln * 0.5 - inset * 0.5 * f0 + e, w * 0.5 - inset * f0 + e),
				Vector3(-ln * 0.5 + inset * f1 - e, ln * 0.5 - inset * 0.5 * f1 + e, w * 0.5 - inset * f1 + e), h * (f1 - f0),
				Vector3(x, y + h * f0, 0), glass)
		if wings > w:
			_box(parent, Vector3(ln * 0.35, 0.008, wings), Vector3(x + ln * 0.25, y + h * 0.55, 0), roof)
	return y + h + 0.006


## Komin owalny z pochyleniem, czarną czapą i ciemnym wylotem.
static func _funnel(parent: Node3D, x: float, base_y: float, r: float, h: float, rake: float, mat: Material, black: Material) -> void:
	var f := Node3D.new()
	f.position = Vector3(x, base_y, 0)
	f.rotation_degrees = Vector3(0, 0, rake)
	f.scale = Vector3(1.0, 1.0, 0.68)
	parent.add_child(f)
	_cyl(f, r, r * 1.08, h, Vector3(0, h * 0.5, 0), mat, Vector3.ZERO, 16)
	_cyl(f, r * 1.04, r * 1.02, h * 0.12, Vector3(0, h * 0.95, 0), black, Vector3.ZERO, 16)
	_cyl(f, r * 0.9, r * 0.9, 0.004, Vector3(0, h * 1.01, 0), black, Vector3.ZERO, 16)
	# Kołnierz u podstawy.
	_cyl(f, r * 1.12, r * 1.18, h * 0.06, Vector3(0, h * 0.03, 0), mat, Vector3.ZERO, 16)


## Maszt trójnożny: pionowa noga i dwie zastrzały do tyłu, mars (stanowisko kierowania
## ogniem), stenga z rejką i antenami. Zwraca wysokość szczytu.
static func _tripod(parent: Node3D, x: float, base_y: float, h: float, size: float, mat: Material, dark: Material) -> void:
	var top := base_y + h
	_cyl(parent, 0.008 * size, 0.011 * size, h, Vector3(x, base_y + h * 0.5, 0), dark, Vector3.ZERO, 8)
	for side in [-1.0, 1.0]:
		var foot := Vector3(x - h * 0.28, base_y, side * h * 0.2)
		var head := Vector3(x, top - h * 0.05, 0)
		var leg := head - foot
		var mi := _cyl(parent, 0.006 * size, 0.008 * size, leg.length(), (foot + head) * 0.5, dark, Vector3.ZERO, 6)
		mi.basis = Basis(Quaternion(Vector3.UP, leg.normalized()))
	_prism(parent, Vector3(-0.045, 0.04, 0.04) * size, Vector3(-0.038, 0.034, 0.034) * size, 0.04 * size, Vector3(x, top, 0), mat)
	_box(parent, Vector3(0.012, 0.01, 0.1) * size, Vector3(x + 0.01 * size, top + 0.045 * size, 0), dark)
	var pole_h := h * 0.55
	_cyl(parent, 0.003 * size, 0.005 * size, pole_h, Vector3(x - 0.01 * size, top + 0.04 * size + pole_h * 0.5, 0), dark, Vector3.ZERO, 6)
	_box(parent, Vector3(0.006, 0.006, 0.2) * size, Vector3(x - 0.01 * size, top + 0.04 * size + pole_h * 0.62, 0), dark)
	_box(parent, Vector3(0.02, 0.016, 0.03) * size, Vector3(x - 0.004 * size, top + 0.04 * size + pole_h * 0.8, 0), dark)
	_mast_tops.append(Vector3(x - 0.01 * size, top + 0.04 * size + pole_h + 0.01, 0))


static func _pole_mast(parent: Node3D, x: float, base_y: float, h: float, yard: float, dark: Material) -> void:
	_cyl(parent, 0.004, 0.007, h, Vector3(x, base_y + h * 0.5, 0), dark, Vector3.ZERO, 6)
	_box(parent, Vector3(0.006, 0.006, yard), Vector3(x, base_y + h * 0.75, 0), dark)
	_mast_tops.append(Vector3(x, base_y + h + 0.01, 0))


## Wieża artyleryjska: barbeta, pancerna wieża o skośnej czołownicy, lufy z osłonami.
## yaw w stopniach: 0 = lufy w stronę dziobu, 180 = rufy, -90 / 90 = burty +z / -z.
static func _turret(parent: Node3D, pos: Vector3, scale: float, barrels: int, yaw: float, mat: Material, dark: Material) -> void:
	var t := Node3D.new()
	t.position = pos
	t.rotation_degrees = Vector3(0, yaw, 0)
	parent.add_child(t)
	var s := scale
	_cyl(t, 0.072 * s, 0.078 * s, 0.03 * s, Vector3(0, 0.015 * s, 0), mat, Vector3.ZERO, 20)
	var half_w := (0.034 + 0.017 * barrels) * s
	_prism(t, Vector3(-0.075 * s, 0.065 * s, half_w), Vector3(-0.07 * s, 0.035 * s, half_w * 0.82), 0.052 * s, Vector3(0, 0.028 * s, 0), mat)
	# Dalmierz wieży (uszy po bokach) w dużych wieżach.
	if s >= 0.9 and barrels >= 3:
		_cyl(t, 0.008 * s, 0.008 * s, half_w * 2.5, Vector3(-0.045 * s, 0.07 * s, 0), dark, Vector3(90, 0, 0), 8)
	# Włazy celowników na dachu.
	for side in [-1.0, 1.0]:
		_box(t, Vector3(0.022, 0.01, 0.016) * s, Vector3(-0.005 * s, 0.084 * s, side * half_w * 0.45), mat)
	for i in barrels:
		var z := (float(i) - (barrels - 1) * 0.5) * 0.034 * s
		var b := Node3D.new()
		b.position = Vector3(0.06 * s, 0.054 * s, z)
		b.rotation_degrees = Vector3(0, 0, 5)
		t.add_child(b)
		_cyl(b, 0.014 * s, 0.015 * s, 0.025 * s, Vector3(0.008 * s, 0, 0), dark, Vector3(0, 0, -90), 10)
		_cyl(b, 0.0075 * s, 0.0105 * s, 0.2 * s, Vector3(0.11 * s, 0, 0), dark, Vector3(0, 0, -90), 10)
		_cyl(b, 0.0095 * s, 0.0095 * s, 0.012 * s, Vector3(0.205 * s, 0, 0), dark, Vector3(0, 0, -90), 10)


## Falochron w kształcie V przed pierwszą wieżą.
static func _breakwater(parent: Node3D, apex_x: float, y: float, depth: float, half_w: float, mat: Material) -> void:
	for side in [-1.0, 1.0]:
		var dir := Vector3(-depth, 0, side * half_w)
		var ln := dir.length()
		dir /= ln
		var mi := _box(parent, Vector3(ln, 0.026, 0.006), Vector3(apex_x, y + 0.013, 0) + dir * ln * 0.5, mat)
		mi.rotation = Vector3(0, atan2(-dir.z, dir.x), 0)


## Kotwice w kluzach i kabestany na dziobówce.
static func _bow_fittings(parent: Node3D, L: float, beam: float, freeboard: float, dark: Material) -> void:
	var t := 0.86
	var x := t * L * 0.5
	var deck := _sheer(t, freeboard, false)
	var z := _section_point(t, 0.12, L, beam, freeboard, 0.1, false).z
	for side in [-1.0, 1.0]:
		var a := _box(parent, Vector3(0.03, 0.03, 0.008), Vector3(x, deck - 0.03, side * (z + 0.002)), dark)
		a.rotation = Vector3(0, side * 0.35, 0)
		_cyl(parent, 0.009, 0.011, 0.012, Vector3(x - 0.05, deck + 0.006, side * beam * 0.07), dark, Vector3.ZERO, 8)


## Relingi (wydanie 3.5, decyzja 023): słupki i dwie linki wzdłuż burt, od rufy po dziób,
## po linii pokładu (z uniesieniem dziobu). Łączą się z resztą części w jedną siatkę.
static func _railings(parent: Node3D, L: float, beam: float, freeboard: float, mat: Material) -> void:
	var height := 0.022
	var step := 0.075
	var count := int(L / step)
	for side in [-1.0, 1.0]:
		var prev := Vector3.INF
		for i in count + 1:
			var t := lerpf(-0.97, 0.9, float(i) / count)
			var top := _sheer(t, freeboard, false)
			var z := _section_point(t, 0.0, L, beam, freeboard, 0.1, false).z - 0.006
			var p := Vector3(t * L * 0.5, top, side * z)
			_box(parent, Vector3(0.0025, height, 0.0025), p + Vector3(0, height * 0.5, 0), mat)
			if prev != Vector3.INF:
				for k in [0.55, 1.0]:
					var a := prev + Vector3(0, height * k, 0)
					var b := p + Vector3(0, height * k, 0)
					var seg := _box(parent, Vector3(a.distance_to(b), 0.0015, 0.0015), (a + b) * 0.5, mat)
					var d := b - a
					seg.rotation = Vector3(0.0, atan2(-d.z, d.x), atan2(d.y, Vector2(d.x, d.z).length()))
			prev = p


## Reflektor na mostku: obudowa i jasna szyba.
static func _searchlight(parent: Node3D, pos: Vector3, side: float, mat: Material, lens: Material) -> void:
	_cyl(parent, 0.008, 0.009, 0.01, pos, mat, Vector3.ZERO, 8)
	_cyl(parent, 0.012, 0.012, 0.018, pos + Vector3(0.004, 0.016, 0), mat, Vector3(0, 0, 90), 10)
	_cyl(parent, 0.0105, 0.0105, 0.002, pos + Vector3(0.0135, 0.016, 0), lens, Vector3(0, 0, 90), 10)


static func _lifeboat(parent: Node3D, pos: Vector3, mat: Material) -> void:
	var b := _cyl(parent, 0.02, 0.02, 0.15, pos, mat, Vector3(0, 0, 90), 10)
	b.scale = Vector3(1.0, 0.75, 0.7)


static func _aa(parent: Node3D, pos: Vector3, grey: Material, dark: Material) -> void:
	_cyl(parent, 0.016, 0.02, 0.022, pos + Vector3(0, 0.011, 0), grey, Vector3.ZERO, 8)
	for dz in [-0.006, 0.006]:
		_cyl(parent, 0.0025, 0.0025, 0.05, pos + Vector3(0.018, 0.03, dz), dark, Vector3(0, 0, -55), 4)


## Łączy drobne części okrętu (wieże, nadbudówki, maszty...) w jedną siatkę na materiał.
## Okręt miał kilkadziesiąt osobnych obiektów, a ma kilka, więc mniej wywołań rysowania
## także w przebiegach cieni. Kadłub zostaje osobno (dwie powierzchnie i piana).
static func _merge_parts(root: Node3D, hull: MeshInstance3D) -> void:
	var groups := {}  # Material -> {v, n, i}
	var stack: Array = []
	for child in root.get_children():
		if child != hull:
			stack.append([child, Transform3D.IDENTITY])
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var node: Node = item[0]
		var xf: Transform3D = item[1]
		if node is Node3D:
			xf = xf * (node as Node3D).transform
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null and (node as MeshInstance3D).material_override != null:
			_append(groups, node as MeshInstance3D, xf)
		for c in node.get_children():
			stack.append([c, xf])
	for child in root.get_children():
		if child != hull:
			root.remove_child(child)
			child.free()
	for mat in groups:
		var g: Dictionary = groups[mat]
		if (g.v as PackedVector3Array).is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g.v
		arrays[Mesh.ARRAY_NORMAL] = g.n
		arrays[Mesh.ARRAY_INDEX] = g.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		root.add_child(mi)


static func _append(groups: Dictionary, mi: MeshInstance3D, xf: Transform3D) -> void:
	var arrays := mi.mesh.surface_get_arrays(0)
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
		return  # tryb headless: serwer renderowania nie przechowuje siatek
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var mat: Material = mi.material_override
	if not groups.has(mat):
		groups[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "i": PackedInt32Array()}
	var g: Dictionary = groups[mat]
	var gv: PackedVector3Array = g.v
	var gn: PackedVector3Array = g.n
	var gi: PackedInt32Array = g.i
	var offset := gv.size()
	var nbasis := xf.basis.inverse().transposed()
	for k in verts.size():
		gv.append(xf * verts[k])
		gn.append((nbasis * normals[k]).normalized() if k < normals.size() else Vector3.UP)
	var idx = arrays[Mesh.ARRAY_INDEX]
	var flip := xf.basis.determinant() < 0.0
	if idx == null or (idx as PackedInt32Array).is_empty():
		for k in range(0, verts.size(), 3):
			_tri(gi, offset + k, offset + k + 1, offset + k + 2, flip)
	else:
		var ia: PackedInt32Array = idx
		for k in range(0, ia.size(), 3):
			_tri(gi, offset + ia[k], offset + ia[k + 1], offset + ia[k + 2], flip)
	# Tablice pakowane trzeba zapisać z powrotem do słownika (rzutowanie robi kopię).
	g.v = gv
	g.n = gn
	g.i = gi


static func _tri(out: PackedInt32Array, a: int, b: int, c: int, flip: bool) -> void:
	if flip:
		out.append_array([a, c, b])
	else:
		out.append_array([a, b, c])


## Warstwa renderowania okrętów: ślady trafień (Decal) mają rzutować się tylko na okręty, nie na wodę.
const SHIP_LAYER := 2


static func _set_ship_layers(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			var g := child as GeometryInstance3D
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			g.layers = 1 | SHIP_LAYER
		_set_ship_layers(child)


static var _burn_tex: Texture2D


## Tekstura osmalenia po trafieniu: ciemny środek z poszarpanym, rdzawym brzegiem.
static func burn_texture() -> Texture2D:
	if _burn_tex:
		return _burn_tex
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.06
	for y in n:
		for x in n:
			var p := Vector2(x, y) / float(n) * 2.0 - Vector2.ONE
			var d := p.length() + noise.get_noise_2d(x, y) * 0.35
			var a := clampf(1.0 - smoothstep(0.35, 0.95, d), 0.0, 1.0)
			var core := 1.0 - smoothstep(0.0, 0.3, d)
			var c := Color(0.06, 0.05, 0.045).lerp(Color(0.32, 0.17, 0.08), smoothstep(0.3, 0.8, d))
			c = c.lerp(Color(0.01, 0.01, 0.01), core)
			c.a = a * 0.95
			img.set_pixel(x, y, c)
	_burn_tex = ImageTexture.create_from_image(img)
	return _burn_tex


## Szczyty masztów zbierane podczas budowy okrętu (miejsca na lampki).
static var _mast_tops: Array[Vector3] = []
static var _light_mesh: QuadMesh
static var _light_mat: ShaderMaterial


## Gotowe okręty według rodzaju (wydanie 2.0.1): budowa kadłuba i nadbudówek z siatek trwa
## 4–17 ms, a rozstawianie przebudowywało całą flotę przy każdym kliknięciu (do 60 ms, przycięcie).
## Teraz każdy rodzaj budujemy raz, a kolejne okręty to kopie dzielące siatki i materiały.
static var _templates: Dictionary = {}


## livery: malowanie floty gracza (wydanie 1.6, klucze jak w Skins.CATALOG), puste = szary standard.
static func build(length: int, tint: Color = Color.WHITE, foam := true, livery: Dictionary = {}) -> Node3D:
	var key := [length, tint, foam, livery.hash()]
	if not _templates.has(key):
		_templates[key] = _build_fresh(length, tint, foam, livery)
	var node := (_templates[key] as Node3D).duplicate() as Node3D
	# Każdy okręt miga lampkami we własnym rytmie, jak przy budowie od zera.
	var lamps := node.get_node_or_null("Lampy")
	if lamps:
		var shift := randf()
		for lamp in lamps.get_children():
			var mi := lamp as GeometryInstance3D
			mi.set_instance_shader_parameter("phase", float(mi.get_instance_shader_parameter("phase")) + shift)
	return node


## Wzorce okrętów budowane przy starcie gry (duch przy rozstawianiu i flota w danym malowaniu).
static func prewarm(livery: Dictionary = {}) -> void:
	for length in range(1, 5):
		build(length, Color.WHITE, true, livery).free()
		build(length, Palette.VALID, false).free()
		build(length, Palette.INVALID, false).free()


static func _build_fresh(length: int, tint: Color, foam: bool, livery: Dictionary) -> Node3D:
	var root := Node3D.new()
	_mast_tops.clear()
	var bridge_x := 0.0
	var bridge_y := 0.0  # wysokość dachu mostka (reflektory, wydanie 3.5)
	var bridge_w := 0.0
	root.name = CLASS_NAMES.get(length, "Okret")
	var hull_mat := _hull_mat(tint, length == 1, livery)
	var grey := _ship_mat(0, livery.get("steel", HULL_GREY), tint, livery)
	var deck_grey := _ship_mat(0, livery.get("deck", DECK_GREY), tint)
	var dark := _ship_mat(0, livery.get("dark", STEEL_DARK), tint)
	var black := _ship_mat(0, Color("#17191b"), tint)
	var glass := _ship_mat(4, HULL_GREY, tint)
	var boat := _ship_mat(0, Color("#a9a69c"), tint)
	var deck_mat := _ship_mat(3 if length == 1 else 2, DECK_WOOD, tint)
	var L := length * 0.94
	var hull := MeshInstance3D.new()
	var dims := Vector3.ZERO  # beam, freeboard, draft
	match length:
		5:
			# Okręt flagowy (wydanie 2.8): szerszy kadłub, cztery wieże, dwa kominy i wysoki mostek.
			dims = Vector3(0.64, 0.14, 0.13)
			hull.mesh = _hull(L, dims.x, dims.y, dims.z)
			root.add_child(hull)
			_turret(root, Vector3(L * 0.33, 0.155, 0), 1.4, 3, 0.0, grey, dark)
			_turret(root, Vector3(L * 0.22, 0.2, 0), 1.4, 3, 0.0, grey, dark)
			_prism(root, Vector3(-0.12, 0.12, 0.1), Vector3(-0.11, 0.11, 0.095), 0.05, Vector3(L * 0.22, 0.145, 0), deck_grey)
			_turret(root, Vector3(-L * 0.22, 0.2, 0), 1.4, 3, 180.0, grey, dark)
			_prism(root, Vector3(-0.12, 0.12, 0.1), Vector3(-0.11, 0.11, 0.095), 0.05, Vector3(-L * 0.22, 0.145, 0), deck_grey)
			_turret(root, Vector3(-L * 0.33, 0.155, 0), 1.4, 3, 180.0, grey, dark)
			_breakwater(root, L * 0.41, 0.15, 0.14, 0.19, grey)
			var y := _level(root, L * 0.02, 0.14, L * 0.24, 0.34, 0.12, deck_grey, dark)
			var y2 := _level(root, L * 0.08, y, L * 0.11, 0.24, 0.1, grey, dark)
			var y3 := _level(root, L * 0.09, y2, L * 0.07, 0.19, 0.07, grey, dark, glass, 0.34)
			var y4 := _level(root, L * 0.09, y3, 0.11, 0.12, 0.045, deck_grey, dark)
			_box(root, Vector3(0.03, 0.022, 0.24), Vector3(L * 0.09, y3 + 0.06, 0), dark)
			bridge_x = L * 0.09
			bridge_y = y3
			bridge_w = 0.1
			_tripod(root, L * 0.05, y4, 0.32, 1.3, deck_grey, dark)
			_funnel(root, -L * 0.04, y, 0.07, 0.28, 8.0, deck_grey, black)
			_funnel(root, -L * 0.11, y, 0.065, 0.25, 8.0, deck_grey, black)
			_pole_mast(root, -L * 0.16, y, 0.34, 0.2, dark)
			for side in [-1.0, 1.0]:
				for k in 3:
					_turret(root, Vector3(L * (0.1 - k * 0.09), 0.145, side * 0.245), 0.42, 2, -90.0 * side, grey, dark)
				for i in 3:
					_aa(root, Vector3(-L * (0.0 + i * 0.07), y, side * 0.13), grey, dark)
				_lifeboat(root, Vector3(-L * 0.13, 0.27, side * 0.1), boat)
		4:
			dims = Vector3(0.56, 0.12, 0.12)
			hull.mesh = _hull(L, dims.x, dims.y, dims.z)
			root.add_child(hull)
			_turret(root, Vector3(L * 0.31, 0.135, 0), 1.25, 3, 0.0, grey, dark)
			_turret(root, Vector3(L * 0.18, 0.175, 0), 1.25, 3, 0.0, grey, dark)
			_prism(root, Vector3(-0.11, 0.11, 0.09), Vector3(-0.1, 0.1, 0.085), 0.045, Vector3(L * 0.18, 0.125, 0), deck_grey)
			_turret(root, Vector3(-L * 0.31, 0.13, 0), 1.25, 3, 180.0, grey, dark)
			_breakwater(root, L * 0.4, 0.13, 0.12, 0.17, grey)
			# Nadbudówka: pokładówka, wieża dowodzenia z mostkiem, stanowisko kierowania ogniem.
			var y := _level(root, -L * 0.01, 0.12, L * 0.22, 0.3, 0.11, deck_grey, dark)
			var y2 := _level(root, L * 0.06, y, L * 0.1, 0.2, 0.09, grey, dark)
			var y3 := _level(root, L * 0.075, y2, L * 0.065, 0.16, 0.06, grey, dark, glass, 0.3)
			_level(root, L * 0.075, y3, 0.09, 0.1, 0.035, deck_grey, dark)
			_box(root, Vector3(0.025, 0.02, 0.2), Vector3(L * 0.075, y3 + 0.05, 0), dark)
			bridge_x = L * 0.075
			bridge_y = y3
			bridge_w = 0.085
			_tripod(root, L * 0.035, y2, 0.26, 1.2, deck_grey, dark)
			_funnel(root, -L * 0.075, y, 0.065, 0.26, 8.0, deck_grey, black)
			_level(root, -L * 0.17, 0.12, L * 0.12, 0.2, 0.08, deck_grey, dark)
			_pole_mast(root, -L * 0.19, 0.2, 0.32, 0.18, dark)
			for side in [-1.0, 1.0]:
				_turret(root, Vector3(L * 0.07, 0.125, side * 0.215), 0.42, 2, -90.0 * side, grey, dark)
				_turret(root, Vector3(-L * 0.07, 0.125, side * 0.215), 0.42, 2, -90.0 * side, grey, dark)
				for i in 2:
					_aa(root, Vector3(-L * (0.02 + i * 0.09), y, side * 0.115), grey, dark)
				_lifeboat(root, Vector3(-L * 0.16, 0.25, side * 0.08), boat)
		3:
			dims = Vector3(0.46, 0.11, 0.1)
			hull.mesh = _hull(L, dims.x, dims.y, dims.z)
			root.add_child(hull)
			_turret(root, Vector3(L * 0.29, 0.125, 0), 1.0, 3, 0.0, grey, dark)
			_turret(root, Vector3(-L * 0.31, 0.115, 0), 1.0, 3, 180.0, grey, dark)
			_breakwater(root, L * 0.38, 0.12, 0.1, 0.14, grey)
			var y := _level(root, L * 0.07, 0.11, L * 0.22, 0.24, 0.09, deck_grey, dark)
			var y2 := _level(root, L * 0.13, y, 0.16, 0.17, 0.07, grey, dark)
			var y3 := _level(root, L * 0.14, y2, 0.11, 0.14, 0.05, grey, dark, glass, 0.24)
			_level(root, L * 0.14, y3, 0.06, 0.07, 0.03, deck_grey, dark)
			_box(root, Vector3(0.02, 0.016, 0.15), Vector3(L * 0.14, y3 + 0.042, 0), dark)
			bridge_x = L * 0.14
			bridge_y = y3
			bridge_w = 0.07
			_tripod(root, L * 0.085, y, 0.24, 1.0, deck_grey, dark)
			_funnel(root, -L * 0.005, y, 0.045, 0.19, 6.0, deck_grey, black)
			_level(root, -L * 0.13, 0.11, L * 0.15, 0.18, 0.06, deck_grey, dark)
			_funnel(root, -L * 0.1, 0.176, 0.045, 0.21, 6.0, deck_grey, black)
			_pole_mast(root, -L * 0.2, 0.176, 0.26, 0.14, dark)
			for side in [-1.0, 1.0]:
				_aa(root, Vector3(L * 0.0, 0.11, side * 0.17), grey, dark)
				_aa(root, Vector3(L * 0.17, 0.11, side * 0.16), grey, dark)
				_lifeboat(root, Vector3(-L * 0.05, 0.16, side * 0.17), boat)
		2:
			dims = Vector3(0.32, 0.09, 0.08)
			hull.mesh = _hull(L, dims.x, dims.y, dims.z)
			root.add_child(hull)
			_turret(root, Vector3(L * 0.28, 0.105, 0), 0.75, 1, 0.0, grey, dark)
			_turret(root, Vector3(-L * 0.33, 0.095, 0), 0.75, 1, 180.0, grey, dark)
			_breakwater(root, L * 0.36, 0.1, 0.07, 0.09, grey)
			var y := _level(root, L * 0.13, 0.095, L * 0.15, 0.17, 0.07, deck_grey, dark)
			var y2 := _level(root, L * 0.15, y, 0.12, 0.12, 0.05, grey, dark, glass, 0.19)
			_box(root, Vector3(0.016, 0.014, 0.1), Vector3(L * 0.15, y2 + 0.008, 0), dark)
			bridge_x = L * 0.15
			bridge_y = y2
			bridge_w = 0.05
			_pole_mast(root, L * 0.09, y, 0.24, 0.12, dark)
			_level(root, -L * 0.03, 0.095, L * 0.2, 0.11, 0.035, deck_grey, dark)
			_funnel(root, -L * 0.01, 0.131, 0.034, 0.15, 8.0, deck_grey, black)
			# Wyrzutnia torped (trzy rury na obrotowej podstawie).
			_cyl(root, 0.032, 0.034, 0.014, Vector3(-L * 0.17, 0.102, 0), deck_grey, Vector3.ZERO, 12)
			for dz in [-0.022, 0.0, 0.022]:
				_cyl(root, 0.009, 0.009, 0.17, Vector3(-L * 0.17, 0.12, dz), dark, Vector3(0, 0, 90), 8)
			# Zrzutnie bomb głębinowych na rufie.
			for side in [-1.0, 1.0]:
				_box(root, Vector3(0.07, 0.022, 0.025), Vector3(-L * 0.45, 0.106, side * 0.05), dark)
				_aa(root, Vector3(-L * 0.08, 0.095, side * 0.11), grey, dark)
		_:
			dims = Vector3(0.24, 0.05, 0.08)
			hull.mesh = _hull(L, dims.x, dims.y, dims.z, 24, true)
			root.add_child(hull)
			var sub_mat := _ship_mat(3, SUB_BLACK, tint)
			# Pokład-osłona wzdłuż grzbietu.
			_prism(root, Vector3(-L * 0.36, L * 0.33, 0.035), Vector3(-L * 0.35, L * 0.31, 0.028), 0.016, Vector3(0, 0.042, 0), sub_mat)
			# Kiosk z opływową przednią ścianą i sterami głębokości.
			_prism(root, Vector3(-0.08, 0.1, 0.034), Vector3(-0.065, 0.045, 0.027), 0.1, Vector3(L * 0.05, 0.056, 0), sub_mat)
			_box(root, Vector3(0.035, 0.005, 0.15), Vector3(L * 0.05 + 0.04, 0.12, 0), sub_mat)
			_cyl(root, 0.004, 0.004, 0.09, Vector3(L * 0.05 + 0.01, 0.19, 0.008), dark, Vector3.ZERO, 6)
			_mast_tops.append(Vector3(L * 0.05 + 0.01, 0.245, 0.008))
			_cyl(root, 0.003, 0.003, 0.07, Vector3(L * 0.05 - 0.02, 0.18, -0.008), dark, Vector3.ZERO, 6)
			_cyl(root, 0.006, 0.006, 0.05, Vector3(L * 0.05 - 0.045, 0.17, 0), dark, Vector3.ZERO, 6)
			# Działo pokładowe.
			_cyl(root, 0.012, 0.016, 0.02, Vector3(L * 0.24, 0.068, 0), dark, Vector3.ZERO, 8)
			_cyl(root, 0.004, 0.005, 0.09, Vector3(L * 0.24 + 0.04, 0.082, 0), dark, Vector3(0, 0, -82), 6)
			# Stery na rufie.
			_box(root, Vector3(0.06, 0.09, 0.006), Vector3(-L * 0.47, 0.0, 0), sub_mat)
			_box(root, Vector3(0.05, 0.005, 0.13), Vector3(-L * 0.46, -0.01, 0), sub_mat)
	if length >= 2:
		_bow_fittings(root, L, dims.x, dims.y, dark)
		_railings(root, L, dims.x, dims.y, dark)
		if bridge_y > 0.0:
			var lens := _ship_mat(4, Color("#e8e4d0"), tint)
			for side in [-1.0, 1.0]:
				_searchlight(root, Vector3(bridge_x - 0.02, bridge_y, side * bridge_w), side, dark, lens)
	hull.mesh.surface_set_material(0, hull_mat)
	hull.mesh.surface_set_material(1, deck_mat)
	_merge_parts(root, hull)
	_set_ship_layers(root)
	if foam:
		var f := MeshInstance3D.new()
		f.name = "Piana"
		f.mesh = _foam(L, dims.x, dims.y, dims.z, length == 1)
		f.material_override = foam_material()
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(f)
		_add_lights(root, length, bridge_x, dims)
	return root


## Lampki (wersja 1.0): błyskające światła na szczytach masztów (czerwone na głównym,
## białe na pozostałych) i stałe światła burtowe przy mostku: czerwone z lewej, zielone z prawej.
## Wszystkie w węźle „Lampy”, który gaśnie, gdy okręt idzie na dno.
static func _add_lights(root: Node3D, length: int, bridge_x: float, dims: Vector3) -> void:
	if _light_mesh == null:
		_light_mesh = QuadMesh.new()
		_light_mesh.size = Vector2(0.34, 0.34)
		_light_mat = ShaderMaterial.new()
		_light_mat.shader = preload("res://assets/shaders/mast_light.gdshader")
	var lamps := Node3D.new()
	lamps.name = "Lampy"
	root.add_child(lamps)
	var seed_phase := randf()
	for i in _mast_tops.size():
		var color := Color(1.0, 0.18, 0.12) if i == 0 else Color(1.0, 0.92, 0.75)
		_lamp(lamps, _mast_tops[i], color, 1.6 + i * 0.7 + length * 0.1, seed_phase + i * 0.37, false, 1.0)
	if length >= 2:
		var y := dims.y + 0.1
		_lamp(lamps, Vector3(bridge_x, y, -dims.x * 0.4), Color(1.0, 0.15, 0.1), 1.0, seed_phase, true, 0.55)
		_lamp(lamps, Vector3(bridge_x, y, dims.x * 0.4), Color(0.2, 1.0, 0.4), 1.0, seed_phase + 0.5, true, 0.55)


static func _lamp(parent: Node3D, pos: Vector3, color: Color, period: float, phase: float, steady: bool, scale: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _light_mesh
	mi.material_override = _light_mat
	mi.position = pos
	mi.scale = Vector3.ONE * scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | SHIP_LAYER
	mi.set_instance_shader_parameter("light_color", color)
	mi.set_instance_shader_parameter("period", period)
	mi.set_instance_shader_parameter("phase", phase)
	mi.set_instance_shader_parameter("steady", 1.0 if steady else 0.0)
	parent.add_child(mi)
