extends RefCounted
const Traversal = preload("res://traversal.gd")
const HEIGHTS = {"pine": 6.0, "tower": 10.5, "wall": 3.0, "rock": 1.2}
# Effective speeds for the short ranges of this map.
const SPEED = {"pistol": 165.0, "rifle": 270.0, "shotgun": 96.0}
var boxes: Array[AABB] = []

func _init(obstacles: Array):
	for ob in obstacles:
		var h: float = Traversal.PROFILES[ob.type].height if Traversal.PROFILES.has(ob.type) else HEIGHTS.get(ob.type, 3.0)
		boxes.append(AABB(Vector3(ob.x-ob.w*.5, 0, ob.y-ob.h*.5), Vector3(ob.w,h,ob.h)))

static func height(p: Dictionary, eyes := true) -> float:
	var h := 1.62 if eyes else 1.39
	match p.get("stance","standing"):
		"crouched": h = 1.08 if eyes else .90
		"prone": h = .42 if eyes else .32
	return h + float(p.get("elevation",0.0))

func eye(p: Dictionary) -> Vector3:
	var start := Vector3(p.x,height(p),p.y)
	var lean := float(p.get("lean",0.0))
	if absf(lean) < .05: return start
	var offset := Vector2.from_angle(p.angle + PI*.5) * lean * .25
	var end := start + Vector3(offset.x,0,offset.y)
	return end if clear(start,end) else start

func clear(a: Vector3,b: Vector3) -> bool:
	for box in boxes:
		if box.intersects_segment(a,b) != null: return false
	return true

func sees(p: Dictionary,q: Dictionary) -> bool:
	return clear(eye(p),eye(q))

# Mouse distance is measured in map metres, independent of resolution.
static func pitch(p: Dictionary, distance: float) -> float:
	if distance <= 0.0: return 0.0
	var muzzle := height(p,false)-float(p.get("elevation",0.0))
	var rise := smoothstep(0.0,8.0,distance)
	var offset := -muzzle * (1.0-rise) + .29*smoothstep(8.0,16.0,distance)
	return clampf(offset/maxf(distance,1.0),-.85,.03)

static func drop_at(distance: float, gun: String) -> float:
	return 4.905 * pow(distance / SPEED[gun], 2)

# A parabola is concave. If both ends of the interval inside a box
# clear its top, the entire interval clears it.
func trace(origin: Vector2, direction: Vector2, limit: float, h: float, slope: float, gun: String) -> float:
	var k := drop_at(1.0,gun)
	limit = minf(limit,(slope + sqrt(slope*slope + 4*k*h))/(2*k))
	for box in boxes:
		var rect := Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
		var span := Traversal._ray_interval(rect,origin,direction)
		if span.x >= limit: continue
		var top := box.end.y
		if h + slope*span.x - k*span.x*span.x <= top:
			limit = span.x
		else:
			var d := minf(limit,span.y)
			if h + slope*d - k*d*d <= top:
				limit = (slope + sqrt(maxf(0,slope*slope + 4*k*(h-top))))/(2*k)
	return limit
