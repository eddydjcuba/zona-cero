extends RefCounted
## Host-owned obstacle traversal. Dimensions come from the current map meshes.
const PROFILES = {
	"barrier": {"height": 1.05, "kind": "vault"},
	"fence": {"height": 1.46, "kind": "vault"},
	"crate": {"height": .46, "kind": "climb"},
	"barrel": {"height": 1.27, "kind": "climb"},
	"car": {"height": 1.84, "kind": "climb"}
}
const DURATION = {"jump": 1.25, "vault": 1.21, "climb": 2.65, "drop": .55}
const REACH := 1.1
const MAX_CLIMB_HEIGHT := 1.9

static func reset(p: Dictionary) -> void:
	p.elevation = 0.0
	p.lean = 0.0
	p.traversal = ""
	p.traverse_progress = 0.0
	p.traverse_angle = float(p.angle)
	p.platform = -1
	p.traverse_data = {}
	p.safe_ground = Vector2(p.x, p.y)
	p.movement = "idle"
	p.posture_timer = 0.0

static func obstacle_rect(ob: Dictionary) -> Rect2:
	var size := Vector2(ob.w, ob.h)
	return Rect2(Vector2(ob.x, ob.y) - size * .5, size)

static func platform_rect(ob: Dictionary) -> Rect2:
	if ob.type == "car":
		# The roof is shorter than the vehicle's collision footprint.
		return Rect2(Vector2(ob.x - .64, ob.y - .1), Vector2(1.28, .6))
	return obstacle_rect(ob).grow(-.25)

static func _ray_interval(rect: Rect2, origin: Vector2, dir: Vector2) -> Vector2:
	var enter := -INF
	var leave := INF
	for axis in 2:
		if absf(dir[axis]) < .00001:
			if origin[axis] < rect.position[axis] or origin[axis] > rect.end[axis]: return Vector2(INF, -INF)
			continue
		var a := (rect.position[axis] - origin[axis]) / dir[axis]
		var b := (rect.end[axis] - origin[axis]) / dir[axis]
		enter = maxf(enter, minf(a, b))
		leave = minf(leave, maxf(a, b))
	return Vector2(maxf(0.0, enter), leave) if leave >= maxf(0.0, enter) else Vector2(INF, -INF)

static func _first_obstacle(game, origin: Vector2, dir: Vector2, limit: float) -> Dictionary:
	var closest := limit
	var result := {}
	for i in game.world.obstacles.size():
		var ob: Dictionary = game.world.obstacles[i]
		var interval := _ray_interval(obstacle_rect(ob).grow(game.RADIUS), origin, dir)
		if interval.x < closest:
			closest = interval.x
			result = {"index": i, "interval": interval, "obstacle": ob}
	return result

static func _clear_path(game, start: Vector2, target: Vector2, except: int) -> bool:
	var ignored := Rect2()
	if except >= 0:
		ignored = obstacle_rect(game.world.obstacles[except]).grow(game.RADIUS)
	var samples := maxi(1, ceili(start.distance_to(target) / .1))
	for i in range(1, samples + 1):
		var point := start.lerp(target, float(i) / samples)
		if not game._bounds.has_point(point): return false
		for rect in game._nearby.get(Vector2i(point / game.CELL), []):
			if rect != ignored and rect.has_point(point): return false
	return true

static func _begin(p: Dictionary, kind: String, target: Vector2, end_height: float, platform: int, clearance: float, dir: Vector2) -> void:
	p.traversal = kind
	p.traverse_progress = 0.0
	p.traverse_angle = dir.angle()
	p.lean = 0.0
	p.stance = "standing"
	p.movement = "idle"
	p.traverse_data = {"origin": Vector2(p.x, p.y), "target": target, "height": float(p.elevation), "end_height": end_height, "platform": platform, "clearance": clearance, "elapsed": 0.0}

static func try_start(game, p: Dictionary, intent: Dictionary) -> bool:
	if p.traversal != "" or p.stamina < 8.0 or p.stance == "prone": return false
	var origin := Vector2(p.x, p.y)
	var dir := Vector2(intent.get("dx", 0), intent.get("dy", 0)).normalized()
	if dir == Vector2.ZERO: dir = Vector2.from_angle(p.angle)
	if p.platform >= 0:
		return try_drop(game, p, dir)
	var hit := _first_obstacle(game, origin, dir, REACH)
	if hit.is_empty():
		var target := origin + dir * (1.1 if Vector2(intent.get("dx", 0), intent.get("dy", 0)).length() > .1 else 0.0)
		if not _clear_path(game, origin, target, -1): target = origin
		_begin(p, "jump", target, 0.0, -1, .48, dir)
	else:
		var profile: Dictionary = PROFILES.get(hit.obstacle.type, {})
		if profile.is_empty() or profile.height > MAX_CLIMB_HEIGHT: return false
		if profile.kind == "vault":
			if hit.interval.y - hit.interval.x > 2.2: return false
			var target: Vector2 = origin + dir * (float(hit.interval.y) + .15)
			if not game._free(target) or not _clear_path(game, origin, target, hit.index): return false
			_begin(p, "vault", target, 0.0, -1, maxf(.55, profile.height - .18), dir)
		else:
			var top := platform_rect(hit.obstacle)
			var entry: Vector2 = origin + dir * (float(hit.interval.x) + game.RADIUS + .42)
			var target: Vector2 = entry.clamp(top.position, top.end)
			if origin.distance_to(target) > 3.1 or not _clear_path(game, origin, target, hit.index): return false
			_begin(p, "climb", target, profile.height, hit.index, 0.0, (target - origin).normalized())
	p.stamina = maxf(0.0, p.stamina - (12.0 if p.traversal == "climb" else 8.0))
	return true

static func try_drop(game, p: Dictionary, dir: Vector2) -> bool:
	if p.platform < 0 or p.traversal != "" or dir == Vector2.ZERO: return false
	var origin := Vector2(p.x, p.y)
	var interval := _ray_interval(obstacle_rect(game.world.obstacles[p.platform]).grow(game.RADIUS), origin, dir)
	if not is_finite(interval.y): return false
	var target := origin + dir * (interval.y + .15)
	if not game._free(target) or not _clear_path(game, origin, target, p.platform): return false
	_begin(p, "drop", target, 0.0, -1, 0.0, dir)
	return true

static func advance(p: Dictionary, dt: float) -> void:
	var data: Dictionary = p.traverse_data
	var kind: String = p.traversal
	data.elapsed += dt
	var phase := clampf(data.elapsed / DURATION[kind], 0.0, 1.0)
	p.traverse_progress = phase
	var horizontal := smoothstep(0.0, 1.0, phase)
	if kind == "climb": horizontal = smoothstep(.22, .92, phase)
	var point: Vector2 = data.origin.lerp(data.target, horizontal)
	p.x = point.x
	p.y = point.y
	if kind == "climb":
		p.elevation = lerpf(data.height, data.end_height, smoothstep(.08, .78, phase))
	elif kind == "drop":
		p.elevation = lerpf(data.height, 0.0, phase * phase)
	else:
		p.elevation = data.clearance * sin(PI * phase)
	if phase >= 1.0:
		p.elevation = data.end_height
		p.platform = data.platform
		if p.platform < 0: p.safe_ground = point
		p.traversal = ""
		p.traverse_data = {}
		p.traverse_progress = 0.0

static func move_on_platform(game, p: Dictionary, displacement: Vector2) -> void:
	var origin := Vector2(p.x, p.y)
	var target := origin + displacement
	var top := platform_rect(game.world.obstacles[p.platform])
	if top.has_point(target):
		p.x = target.x
		p.y = target.y
	elif displacement.length_squared() > .000001:
		try_drop(game, p, displacement.normalized())
