extends RefCounted

const BACK = Vector2(709,233)
const BODY = Vector2(727,320)
const FOOT = Vector2(514,442)
const PRINCESS = Rect2(475,425,65,80)
const WING = [Vector2(786,286), Vector2(892,126), Vector2(1005,73),
	Vector2(1150,50), Vector2(1106,127), Vector2(1129,172),
	Vector2(1033,151), Vector2(1014,225), Vector2(918,209), Vector2(893,281)]

static func zone(p):
	if ((p-BACK)/Vector2(152,39)).length() < 1: return 1
	if p.x < 507: return 2
	if p.x > 965: return 3
	return 0

static func pos(f,t):
	return f.a.lerp(f.b,t) + Vector2.UP * 4 * f.arc * t * (1-t)

static func origin(w):
	return Vector2([296,718,1114][w],711)

static func valid(mask, p, wings):
	if PRINCESS.has_point(p): return false
	if wings and Geometry2D.is_point_in_polygon(p, PackedVector2Array(WING)):
		return true
	return Rect2(Vector2.ZERO,Vector2(mask.get_size())).has_point(p) and mask.get_bitv(Vector2i(p))
