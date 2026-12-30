extends RefCounted
## Presentation settings. Servers never construct or read this class.
const LEVELS=["Bajo","Medio","Alto","Ultra"]
const MSAA=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X]
const RESOLUTION=[.60,.75,.85,1.0,1.25,1.5]
const SHADOW_MAP=[0,1024,2048,4096]
const VALUES={
	"scale":["60 %","75 %","85 %","100 %","125 %","150 %"],
	"shadows":["Desactivadas","1024","2048","4096"],
	"aa":["Desactivado","MSAA 2×","MSAA 4×"],
	"foliage":LEVELS,
	"lighting":LEVELS,
	"post":["Desactivado","Tonal","Cinemático","Cinemático + oclusión"]
}
const PROFILES=[
	[1,0,0,0,0,0],
	[2,1,0,1,1,1],
	[3,2,1,2,2,2],
	[4,3,2,3,3,3]
]
var values={}
func _init():
	apply_preset(2)
func apply_preset(which:int):
	var keys=VALUES.keys()
	for i in keys.size():
		values[keys[i]]=PROFILES[which][i]

func preset()->int:
	for i in PROFILES.size():
		if values.values()==PROFILES[i]:return i
	return -1

func label(key:String)->String:
	if key=="preset":
		var idx=preset()
		return LEVELS[idx] if idx>=0 else "Personalizado"
	return VALUES[key][values[key]]

func adjust(key:String,dir:int):
	if key=="preset":
		var idx=preset()
		apply_preset(posmod(idx+dir,4) if idx>=0 else (3 if dir>0 else 0))
	elif key in VALUES:
		values[key]=posmod(values[key]+dir,VALUES[key].size())

func restore(config:ConfigFile):
	apply_preset(0 if config.get_value("video","ligero",OS.has_feature("android") or OS.get_cmdline_user_args().has("--mobile-test")) else 2)
	if not config.get_value("video","sombras",true):values.shadows=0
	for key in VALUES:
		var val=config.get_value("graficos",key,values[key])
		if val is int and val>=0 and val<VALUES[key].size():values[key]=val

func write(config:ConfigFile):
	for key in VALUES:config.set_value("graficos",key,values[key])

func apply(viewport:Viewport,stage:Node3D):
	viewport.scaling_3d_scale=RESOLUTION[values.scale]
	viewport.msaa_3d=MSAA[values.aa]
	stage.quality=values.duplicate()
	stage.sun.shadow_enabled=values.shadows!=0
	RenderingServer.directional_shadow_atlas_set_size(maxi(512,SHADOW_MAP[values.shadows]),true)

