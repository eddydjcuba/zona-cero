extends RefCounted
## Pure rule shared by the HUD and the authoritative simulation.
const REACH := 2.0

static func choose(origin:Vector2,items:Array,now:float,walls:Array[AABB])->Dictionary:
	var best:Dictionary={}
	var best_distance:=INF
	for item in items:
		if not item is Dictionary or not item.has_all(["x","y","type"]):continue
		if item.get("ready",-INF)>now:continue
		var point=Vector2(item.x,item.y)
		var distance=origin.distance_squared_to(point)
		if distance>REACH*REACH or not _clear(origin,point,walls):continue
		if best.is_empty() or distance<best_distance or (distance==best_distance and _before(item,best)):
			best=item
			best_distance=distance
	return best

static func _clear(origin:Vector2,point:Vector2,walls:Array[AABB])->bool:
	var start=Vector3(origin.x,origin.y,0)
	var end=Vector3(point.x,point.y,0)
	for wall in walls:
		if wall.intersects_segment(start,end)!=null:return false
	return true

static func _before(left:Dictionary,right:Dictionary)->bool:
	if left.x!=right.x:return left.x<right.x
	if left.y!=right.y:return left.y<right.y
	if left.type!=right.type:return String(left.type)<String(right.type)
	return left.get("item_id","")<right.get("item_id","")
