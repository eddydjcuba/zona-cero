extends SceneTree
## Visor independiente. Los atajos de inspección no se procesan en Survival.
var demo=preload("res://bahia/escenario.gd").new()
func _initialize():
	start.call_deferred()

func start():
	root.add_child(demo)
	demo.boot()

func _physics_process(dt):
	return demo.demo_tick(dt)
