extends SceneTree
const Survivor=preload('res://survivor_animated.gd')
var stage=Node3D.new()
var cam=Camera3D.new()
var folder=OS.get_environment('TEMP').path_join('zc_agarres')
func _initialize():call_deferred('run')
func run():
 DirAccess.make_dir_recursive_absolute(folder)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
 root.content_scale_size=Vector2i(1400,1000)
 await process_frame
 root.add_child(stage);stage.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.45
 var env=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color('#303838');env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color.WHITE;env.ambient_light_energy=.75;cam.environment=env
 var sun=DirectionalLight3D.new();stage.add_child(sun);sun.rotation_degrees=Vector3(-32,-34,0);sun.light_energy=1.5
 var fill=DirectionalLight3D.new();stage.add_child(fill);fill.rotation_degrees=Vector3(-40,133,0);fill.light_energy=.9
 var actor=Survivor.new();stage.add_child(actor)
 var p={'weapon':'pistol','stance':'standing','aiming':false,'angle':PI/2}
 actor.setup(p,true)
 for gun in ['pistol','rifle','shotgun']:
  p.weapon=gun
  for aim in [false,true]:
   p.aiming=aim
   for f in 18:actor.pose(p,1.0/30.0,0.0,PI/2,0.0)
   for view in ['right','left']:
    cam.position=Vector3(-3 if view=='right' else 3,1.63,1.85)
    cam.look_at(Vector3(0,1.09,.25))
    await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(folder.path_join('%s_%s_%s.png'%[gun,'aim' if aim else 'rest',view]))
   var m=actor._held.find_child('Muzzle',true,false)
   var support=actor._held.find_child('Support',true,false)
   var hand=actor._skeleton.to_global(actor._skeleton.get_bone_global_pose(actor._skeleton.find_bone('wrist.L'))*actor._weapon_pose.LEFT_PALM)
   print(gun,' aim ',aim,' support distance ',hand.distance_to(support.global_position),' muzzle ',m.global_position,' forward ',actor._held.global_transform.basis.z)
 p.weapon='rifle';p.aiming=true;p.stance='prone'
 for f in 55:actor.pose(p,1.0/30.0,0.0,PI/2,0.0)
 cam.position=Vector3(-2.6,1.18,2.2);cam.look_at(Vector3(0,.21,.42))
 await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder.path_join('rifle_prone.png'))
 print('Capturas ',folder)
 quit()
