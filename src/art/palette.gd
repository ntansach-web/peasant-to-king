class_name Palette
## Shared colours and cached materials/meshes so hundreds of units stay cheap.

const SKIN := Color(0.98, 0.84, 0.70)
const CHEEK := Color(0.97, 0.58, 0.60)
const EYE := Color(0.12, 0.10, 0.12)
const FRIEND := Color(0.25, 0.55, 1.0)
const ENEMY := Color(0.95, 0.30, 0.25)
const GRASS := Color(0.47, 0.76, 0.36)
const GRASS_DARK := Color(0.38, 0.66, 0.30)
const DIRT := Color(0.78, 0.63, 0.42)
const WOOD := Color(0.55, 0.36, 0.20)
const STEEL := Color(0.80, 0.84, 0.90)
const GOLD := Color(1.0, 0.80, 0.25)
const STRAW := Color(0.95, 0.82, 0.42)
const STONE := Color(0.70, 0.70, 0.74)
const WALL := Color(0.98, 0.93, 0.80)

## When true, primitives are built with very few segments. Crowd soldiers are
## baked in this mode: hundreds of them must stay cheap on weak phones/PCs.
static var low := false

static var _mats := {}
static var _meshes := {}


static func mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var key := "%s|%s" % [c.to_html(), unshaded]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


static func sphere(r: float) -> SphereMesh:
	var key := "sphere%.3f%s" % [r, low]
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 7 if low else 16
		m.rings = 3 if low else 8
		_meshes[key] = m
	return _meshes[key]


## Low-poly sphere for scenery bits that get baked into big meshes.
static func ball(r: float) -> SphereMesh:
	var key := "ball%.3f" % r
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 9
		m.rings = 5
		_meshes[key] = m
	return _meshes[key]


static func box(size: Vector3) -> BoxMesh:
	var key := "box%s" % size
	if not _meshes.has(key):
		var m := BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return _meshes[key]


static func cyl(top: float, bottom: float, h: float, seg := 12) -> CylinderMesh:
	if low:
		seg = mini(seg, 6)
	var key := "cyl%.3f_%.3f_%.3f_%d" % [top, bottom, h, seg]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = seg
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func capsule(r: float, h: float) -> CapsuleMesh:
	var key := "cap%.3f_%.3f%s" % [r, h, low]
	if not _meshes.has(key):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 7 if low else 14
		m.rings = 1 if low else 4
		_meshes[key] = m
	return _meshes[key]


static func torus(inner: float, outer: float) -> TorusMesh:
	var key := "tor%.3f_%.3f%s" % [inner, outer, low]
	if not _meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 9 if low else 20
		m.ring_segments = 3 if low else 6
		_meshes[key] = m
	return _meshes[key]


static func prism(size: Vector3) -> PrismMesh:
	var key := "prism%s" % size
	if not _meshes.has(key):
		var m := PrismMesh.new()
		m.size = size
		_meshes[key] = m
	return _meshes[key]


static func part(parent: Node3D, mesh: Mesh, color: Color, pos := Vector3.ZERO, scl := Vector3.ONE, rot_deg := Vector3.ZERO, unshaded := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(color, unshaded)
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
