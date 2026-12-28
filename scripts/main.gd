extends Node3D

# LAST SURVIVOR — enhanced visual prototype (Godot 4.x)
const BOT_COUNT := 8
const WORLD_LIMIT := 100.0
var player: CharacterBody3D
var camera: Camera3D
var bots: Array[CharacterBody3D] = []
var hp := 100
var ammo := 30
var reserve_ammo := 120
var zone_radius := 43.0
var elapsed := 0.0
var fire_cooldown := 0.0
var controls := {"forward":false,"back":false,"left":false,"right":false,"fire":false,"run":false}
var hud: Label
var status: Label
var crosshair: Label
var yaw := 0.0
var pitch := -0.12
# Cosmetic / progression prototype (fictional in-game currency; no real-money purchases).
var ls_coins := 1200
var crate_count := 2
var weapon_level := 1
var equipped_outfit := "مقاتل الصحراء"
var equipped_weapon_skin := "قياسي"
var owned_outfits: Array[String] = ["مقاتل الصحراء"]
var owned_weapon_skins: Array[String] = ["قياسي"]
var inventory_panel: Panel
var inventory_text: Label
var rng := RandomNumberGenerator.new()
var selected_gender := "شاب"
var selection_layer: CanvasLayer
var skin_catalog: Array[Dictionary] = []
var selected_crate_type := "كلاسيكي"
var last_reward := "لا توجد مكافأة بعد"
var collection_index := -1

# Mobile gameplay settings. Gyroscope values are device sensor angular velocity.
var gyro_enabled := true
var gyro_sensitivity := 1.0
var camera_sensitivity := 1.0
var aim_sensitivity := 0.8
var scope_sensitivity := 0.65
var invert_y := false
var graphics_quality := "مرتفع"
var master_volume := 0.85
var effects_volume := 1.0
var music_volume := 0.55
var settings_panel: Panel
var settings_info: Label
var touch_look_active := false
var last_touch_position := Vector2.ZERO
var gyro_available := false

func _ready() -> void:
    randomize()
    rng.randomize()
    _build_skin_catalog()
    _show_character_selection()

func _start_game() -> void:
    if selection_layer:
        selection_layer.queue_free()
        selection_layer = null
    _build_environment()
    _build_arena()
    _build_player()
    _build_bots()
    _build_hud()

func _show_character_selection() -> void:
    selection_layer = CanvasLayer.new()
    add_child(selection_layer)
    var backdrop := ColorRect.new()
    backdrop.color = Color(0.035,0.055,0.07,1.0)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    selection_layer.add_child(backdrop)
    var title := Label.new()
    title.text = "آخر ناجٍ"
    title.set_anchors_preset(Control.PRESET_CENTER_TOP)
    title.position = Vector2(-230,55)
    title.size = Vector2(460,70)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",42)
    title.add_theme_color_override("font_color",Color(0.95,0.82,0.48))
    selection_layer.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "اختر شخصيتك قبل الدخول إلى ساحة المعركة"
    subtitle.set_anchors_preset(Control.PRESET_CENTER_TOP)
    subtitle.position = Vector2(-360,135)
    subtitle.size = Vector2(720,48)
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size",22)
    subtitle.add_theme_color_override("font_color",Color.WHITE)
    selection_layer.add_child(subtitle)
    _gender_card(selection_layer,"شاب","مقاتل بزي ميداني وخوذة",Vector2(-330,225),Color(0.18,0.39,0.55))
    _gender_card(selection_layer,"بنت","مقاتلة بزي ميداني وخوذة",Vector2(40,225),Color(0.52,0.25,0.39))
    var note := Label.new()
    note.text = "يمكنك تغيير اختيارك لاحقاً من الخزانة"
    note.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    note.position = Vector2(-300,-105)
    note.size = Vector2(600,36)
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_font_size_override("font_size",17)
    note.add_theme_color_override("font_color",Color(0.78,0.82,0.84))
    selection_layer.add_child(note)

func _gender_card(layer:CanvasLayer,gender:String,description:String,pos:Vector2,tint:Color) -> void:
    var panel := Panel.new()
    panel.position = pos
    panel.size = Vector2(290,330)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.10,0.14,0.17,1)
    style.border_color = tint
    style.set_border_width_all(3)
    style.set_corner_radius_all(18)
    panel.add_theme_stylebox_override("panel",style)
    layer.add_child(panel)
    var avatar := ColorRect.new()
    avatar.color = tint
    avatar.position = Vector2(95,24)
    avatar.size = Vector2(100,135)
    panel.add_child(avatar)
    var silhouette := Label.new()
    silhouette.text = "♟" if gender == "شاب" else "♟"
    silhouette.position = Vector2(15,5)
    silhouette.size = Vector2(70,110)
    silhouette.add_theme_font_size_override("font_size",78)
    silhouette.add_theme_color_override("font_color",Color.WHITE)
    avatar.add_child(silhouette)
    var name := Label.new()
    name.text = gender
    name.position = Vector2(0,175)
    name.size = Vector2(290,40)
    name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name.add_theme_font_size_override("font_size",28)
    name.add_theme_color_override("font_color",Color.WHITE)
    panel.add_child(name)
    var desc := Label.new()
    desc.text = description
    desc.position = Vector2(12,218)
    desc.size = Vector2(266,35)
    desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    desc.add_theme_font_size_override("font_size",16)
    desc.add_theme_color_override("font_color",Color(0.78,0.82,0.84))
    panel.add_child(desc)
    var choose := Button.new()
    choose.text = "اختيار " + gender
    choose.position = Vector2(35,265)
    choose.size = Vector2(220,48)
    choose.pressed.connect(func():
        selected_gender = gender
        _start_game()
    )
    panel.add_child(choose)

func _process(delta: float) -> void:
    elapsed += delta
    if gyro_enabled and player and gyro_available:
        var gyro := Input.get_gyroscope()
        yaw -= gyro.y * gyro_sensitivity * delta
        pitch += gyro.x * gyro_sensitivity * delta * (-1.0 if invert_y else 1.0)
        pitch = clampf(pitch, -0.85, 0.35)
    fire_cooldown = maxf(0.0, fire_cooldown-delta)
    zone_radius = maxf(13.0, 43.0-elapsed*0.13)
    if controls.fire and fire_cooldown <= 0.0:
        _shoot()
        fire_cooldown = 0.22
    if player and Vector2(player.global_position.x,player.global_position.z).length() > zone_radius:
        hp = maxi(0,hp-int(5.0*delta))
    if hud:
        hud.text = "الصحة %03d     الذخيرة %02d / %03d     الخصوم %02d     المنطقة %02d م" % [hp,ammo,reserve_ammo,bots.size(),int(zone_radius)]
    if hp <= 0 and status:
        status.text = "انتهت الجولة — اضغط إعادة الجولة"
        get_tree().paused = true
    if bots.is_empty() and status:
        status.text = "فوز! تم القضاء على جميع الخصوم"

func _physics_process(delta: float) -> void:
    if not player: return
    var move := Vector3.ZERO
    if controls.forward or Input.is_key_pressed(KEY_W): move.z -= 1
    if controls.back or Input.is_key_pressed(KEY_S): move.z += 1
    if controls.left or Input.is_key_pressed(KEY_A): move.x -= 1
    if controls.right or Input.is_key_pressed(KEY_D): move.x += 1
    move = move.normalized()
    var forward := -camera.global_transform.basis.z
    var right := camera.global_transform.basis.x
    var dir := (right*move.x + forward*move.z)
    dir.y = 0
    dir = dir.normalized()
    var speed := 10.0 if controls.run else 6.2
    player.velocity.x = dir.x*speed
    player.velocity.z = dir.z*speed
    if not player.is_on_floor(): player.velocity.y -= 24.0*delta
    else: player.velocity.y = -0.5
    player.move_and_slide()
    if dir.length() > 0.1:
        player.look_at(player.global_position+dir,Vector3.UP)
    var orbit := Vector3(sin(yaw) * 7.2, 3.0 + sin(pitch) * 3.0, cos(yaw) * 7.2)
    camera.global_position = player.global_position + orbit
    camera.look_at(player.global_position + Vector3(0,1.35,0),Vector3.UP)
    for bot in bots:
        if not is_instance_valid(bot): continue
        var to_player := player.global_position-bot.global_position
        to_player.y = 0
        var dist := to_player.length()
        if dist > 2.1:
            var d := to_player.normalized()
            bot.velocity.x = d.x*2.8
            bot.velocity.z = d.z*2.8
            bot.look_at(bot.global_position+d,Vector3.UP)
        else:
            bot.velocity.x = 0
            bot.velocity.z = 0
            if randf() < delta*0.55: hp = maxi(0,hp-7)
        if not bot.is_on_floor(): bot.velocity.y -= 24.0*delta
        else: bot.velocity.y = -0.5
        bot.move_and_slide()

func _build_environment() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48,-32,0)
    sun.light_energy = 1.55
    sun.shadow_enabled = true
    add_child(sun)
    var we := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.10,0.25,0.48)
    sky_mat.sky_horizon_color = Color(0.65,0.76,0.82)
    sky_mat.ground_bottom_color = Color(0.12,0.16,0.12)
    sky_mat.ground_horizon_color = Color(0.42,0.48,0.38)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.05
    env.ssr_enabled = false
    we.environment = env
    add_child(we)

func _build_arena() -> void:
    _box("أرض الجزيرة",Vector3(0,-0.7,0),Vector3(100,1.2,100),Color(0.22,0.34,0.19),true)
    _box("الشارع الرئيسي",Vector3(0,-0.05,0),Vector3(12,0.12,100),Color(0.16,0.17,0.16),false)
    _building(Vector3(-25,0,-22),Vector3(14,8,12),Color(0.72,0.68,0.57),"مركز الشرطة")
    _building(Vector3(24,0,-22),Vector3(15,9,12),Color(0.78,0.75,0.66),"المستشفى")
    _building(Vector3(-25,0,22),Vector3(16,7,13),Color(0.68,0.55,0.39),"السوق الشعبي")
    _building(Vector3(25,0,23),Vector3(17,8,13),Color(0.52,0.55,0.52),"مستودع الأسلحة")
    _building(Vector3(0,0,-37),Vector3(12,6,9),Color(0.72,0.63,0.45),"محطة الوقود")
    for i in range(16):
        var x := randf_range(-43,43)
        var z := randf_range(-43,43)
        if absf(x)<12 or absf(z)<12: continue
        _tree(Vector3(x,0,z))
    for i in range(18):
        var q := Vector3(randf_range(-42,42),0,randf_range(-42,42))
        if absf(q.x)>12 and absf(q.z)>12:
            _box("صندوق إمدادات",q+Vector3(0,0.65,0),Vector3(1.7,1.3,1.7),Color(0.34,0.27,0.17),true)
    _world_sign(Vector3(0,2.5,-7),"حيّ النخيل")
    _world_sign(Vector3(0,2.5,8),"منطقة الإمدادات")

func _tree(p: Vector3) -> void:
    var trunk := _cylinder("Tree trunk",p+Vector3(0,1.2,0),0.28,2.4,Color(0.25,0.16,0.09))
    var crown := _sphere("Tree crown",p+Vector3(0,3.0,0),Vector3(1.7,2.0,1.7),Color(0.10,0.25,0.12))

func _building(p:Vector3,size:Vector3,c:Color,arabic_name:String) -> void:
    _box("مبنى "+arabic_name,p+Vector3(0,size.y/2,0),size,c,true)
    _box("سطح المبنى",p+Vector3(0,size.y+0.25,0),Vector3(size.x+0.5,0.5,size.z+0.5),Color(0.22,0.24,0.23),true)
    _box("باب المدخل",p+Vector3(0,1.25,-size.z/2-0.06),Vector3(1.5,2.5,0.12),Color(0.19,0.13,0.08),false)
    _box("مظلة المدخل",p+Vector3(0,2.65,-size.z/2-0.5),Vector3(4.0,0.18,1.0),Color(0.27,0.29,0.26),false)
    for side in [-1,1]:
        _box("نافذة زجاجية",p+Vector3(side*(size.x/2+0.03),size.y*0.62,0),Vector3(0.08,1.5,2.2),Color(0.08,0.19,0.25),false)
    _arabic_sign(p+Vector3(0,size.y*0.72,-size.z/2-0.12),arabic_name,size.x*0.75)

func _arabic_sign(pos:Vector3,caption:String,board_width:float) -> void:
    var board := _box("لوحة عربية",pos,Vector3(board_width,1.05,0.18),Color(0.10,0.19,0.16),false)
    var label := Label3D.new()
    label.text = caption
    label.position = Vector3(0,0,0.11)
    label.font_size = 48
    label.pixel_size = 0.004
    label.modulate = Color(1.0,0.88,0.58)
    label.outline_size = 8
    label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
    board.add_child(label)

func _world_sign(pos:Vector3,caption:String) -> void:
    _arabic_sign(pos,caption,8.0)

func _box(n:String,p:Vector3,s:Vector3,c:Color,collision:bool) -> Node3D:
    var root: Node3D
    if collision:
        var body := StaticBody3D.new()
        root = body
    else:
        root = Node3D.new()
    root.name = n
    root.position = p
    var mi := MeshInstance3D.new()
    var m := BoxMesh.new(); m.size=s
    mi.mesh=m; mi.material_override=_mat(c)
    root.add_child(mi)
    if collision:
        var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size=s; cs.shape=sh; root.add_child(cs)
    add_child(root)
    return root

func _cylinder(n:String,p:Vector3,r:float,h:float,c:Color) -> MeshInstance3D:
    var mi := MeshInstance3D.new(); mi.name=n; mi.position=p
    var m := CylinderMesh.new(); m.top_radius=r; m.bottom_radius=r*1.15; m.height=h
    mi.mesh=m; mi.material_override=_mat(c); add_child(mi); return mi

func _sphere(n:String,p:Vector3,s:Vector3,c:Color) -> MeshInstance3D:
    var mi := MeshInstance3D.new(); mi.name=n; mi.position=p; mi.scale=s
    var m := SphereMesh.new(); mi.mesh=m; mi.material_override=_mat(c); add_child(mi); return mi

func _mat(c:Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new(); m.albedo_color=c; m.roughness=0.82; return m

func _make_humanoid(pos:Vector3,enemy:bool,female:bool=false) -> CharacterBody3D:
    var body := CharacterBody3D.new(); body.position=pos
    body.name = "Enemy soldier" if enemy else "Player soldier"
    var cloth := Color(0.20,0.27,0.18) if enemy else Color(0.17,0.23,0.29)
    var vest := Color(0.12,0.15,0.12)
    var torso_width := 0.68 if female else 0.78
    var vest_width := 0.72 if female else 0.82
    _part(body,"Torso",Vector3(0,1.18,0),Vector3(torso_width,0.9,0.42),cloth)
    _part(body,"Armor vest",Vector3(0,1.25,-0.03),Vector3(vest_width,0.64,0.46),vest)
    if female:
        _part(body,"Waist belt",Vector3(0,0.91,-0.02),Vector3(0.60,0.16,0.43),Color(0.12,0.14,0.11))
    _part(body,"Head",Vector3(0,1.92,0),Vector3(0.34,0.40,0.34),Color(0.58,0.43,0.31))
    _part(body,"Helmet",Vector3(0,2.12,0),Vector3(0.43,0.25,0.43),Color(0.19,0.24,0.16))
    var shoulder_offset := 0.47 if female else 0.52
    _part(body,"Left shoulder",Vector3(-shoulder_offset,1.48,0),Vector3(0.27,0.34,0.32),cloth)
    _part(body,"Right shoulder",Vector3(shoulder_offset,1.48,0),Vector3(0.27,0.34,0.32),cloth)
    _part(body,"Left arm",Vector3(-0.57,1.12,-0.02),Vector3(0.22,0.55,0.23),cloth)
    _part(body,"Right arm",Vector3(0.57,1.12,-0.02),Vector3(0.22,0.55,0.23),cloth)
    _part(body,"Left leg",Vector3(-0.22,0.48,0),Vector3(0.29,0.75,0.34),Color(0.16,0.19,0.13))
    _part(body,"Right leg",Vector3(0.22,0.48,0),Vector3(0.29,0.75,0.34),Color(0.16,0.19,0.13))
    _part(body,"Boot L",Vector3(-0.22,0.12,-0.09),Vector3(0.32,0.20,0.48),Color(0.08,0.08,0.07))
    _part(body,"Boot R",Vector3(0.22,0.12,-0.09),Vector3(0.32,0.20,0.48),Color(0.08,0.08,0.07))
    # A simple rifle silhouette held across the front.
    _part(body,"Rifle body",Vector3(0.28,1.20,-0.43),Vector3(0.14,0.14,0.95),Color(0.055,0.065,0.055))
    _part(body,"Rifle barrel",Vector3(0.28,1.22,-0.96),Vector3(0.055,0.055,0.48),Color(0.035,0.04,0.035))
    var col := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius=0.36; cap.height=2.1; col.shape=cap; col.position.y=1.05; body.add_child(col)
    add_child(body)
    return body

func _part(parent:Node3D,n:String,p:Vector3,s:Vector3,c:Color) -> void:
    var mi := MeshInstance3D.new(); mi.name=n; mi.position=p
    var m := BoxMesh.new(); m.size=s; mi.mesh=m; mi.material_override=_mat(c); parent.add_child(mi)

func _build_player() -> void:
    player = _make_humanoid(Vector3(0,0.05,0),false,selected_gender == "بنت")
    camera = Camera3D.new(); camera.current=true; camera.fov=72; add_child(camera)

func _build_bots() -> void:
    for i in range(BOT_COUNT):
        var a := TAU*float(i)/BOT_COUNT
        var p := Vector3(cos(a)*randf_range(22,35),0.05,sin(a)*randf_range(22,35))
        bots.append(_make_humanoid(p,true))

func _build_hud() -> void:
    var layer := CanvasLayer.new(); add_child(layer)
    hud=Label.new(); hud.position=Vector2(22,16); hud.add_theme_font_size_override("font_size",20); hud.add_theme_color_override("font_color",Color.WHITE); layer.add_child(hud)
    status=Label.new(); status.anchor_left=0.5; status.position=Vector2(-250,54); status.add_theme_font_size_override("font_size",19); status.add_theme_color_override("font_color",Color(1,0.86,0.48)); layer.add_child(status)
    crosshair=Label.new(); crosshair.text="＋"; crosshair.anchor_left=0.5; crosshair.anchor_top=0.5; crosshair.position=Vector2(-10,-18); crosshair.add_theme_font_size_override("font_size",32); crosshair.add_theme_color_override("font_color",Color.WHITE); layer.add_child(crosshair)
    _touch_button(layer,"▲",Vector2(105,-185),"forward")
    _touch_button(layer,"▼",Vector2(105,-78),"back")
    _touch_button(layer,"◀",Vector2(0,-132),"left")
    _touch_button(layer,"▶",Vector2(210,-132),"right")
    _touch_button(layer,"RUN",Vector2(235,-220),"run")
    _touch_button(layer,"FIRE",Vector2(-145,-140),"fire",true)
    var reload := Button.new(); reload.text="تلقيم"; reload.anchor_left=1; reload.anchor_top=1; reload.position=Vector2(-155,-75); reload.size=Vector2(120,48); reload.pressed.connect(_reload); layer.add_child(reload)
    var retry := Button.new(); retry.text="إعادة الجولة"; retry.anchor_left=1; retry.position=Vector2(-150,15); retry.size=Vector2(130,42); retry.pressed.connect(_restart); layer.add_child(retry)
    var locker := Button.new()
    locker.text = "الخزانة والصناديق"
    locker.position = Vector2(22,62)
    locker.size = Vector2(190,46)
    locker.pressed.connect(_toggle_inventory)
    layer.add_child(locker)
    var settings_button := Button.new()
    settings_button.text = "الإعدادات"
    settings_button.position = Vector2(22,116)
    settings_button.size = Vector2(190,46)
    settings_button.pressed.connect(_toggle_settings)
    layer.add_child(settings_button)
    _build_inventory(layer)
    _build_settings(layer)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            # Reserve the left third for movement; drag elsewhere to look around.
            touch_look_active = event.position.x > get_viewport().get_visible_rect().size.x * 0.34
            last_touch_position = event.position
        else:
            touch_look_active = false
    elif event is InputEventScreenDrag and touch_look_active:
        var delta_pos: Vector2 = event.position - last_touch_position
        last_touch_position = event.position
        yaw -= delta_pos.x * 0.0045 * camera_sensitivity
        pitch += delta_pos.y * 0.0035 * camera_sensitivity * (-1.0 if invert_y else 1.0)
        pitch = clampf(pitch, -0.85, 0.35)

func _toggle_settings() -> void:
    settings_panel.visible = not settings_panel.visible
    if settings_panel.visible:
        inventory_panel.visible = false
    _refresh_settings_info()

func _build_settings(layer:CanvasLayer) -> void:
    gyro_available = Input.get_gyroscope() != Vector3.ZERO
    settings_panel = Panel.new()
    settings_panel.visible = false
    settings_panel.anchor_left = 0.5
    settings_panel.anchor_top = 0.5
    settings_panel.anchor_right = 0.5
    settings_panel.anchor_bottom = 0.5
    settings_panel.position = Vector2(-350,-300)
    settings_panel.size = Vector2(700,600)
    layer.add_child(settings_panel)

    var heading := Label.new()
    heading.text = "إعدادات اللعب والتحكم"
    heading.position = Vector2(22,12)
    heading.add_theme_font_size_override("font_size",25)
    settings_panel.add_child(heading)

    settings_info = Label.new()
    settings_info.position = Vector2(22,48)
    settings_info.size = Vector2(650,42)
    settings_info.add_theme_font_size_override("font_size",14)
    settings_panel.add_child(settings_info)

    _settings_slider("حساسية الكاميرا", Vector2(25,105), 0.2, 3.0, camera_sensitivity, func(v): camera_sensitivity = v)
    _settings_slider("حساسية التصويب", Vector2(25,175), 0.2, 3.0, aim_sensitivity, func(v): aim_sensitivity = v)
    _settings_slider("حساسية المنظار", Vector2(25,245), 0.2, 3.0, scope_sensitivity, func(v): scope_sensitivity = v)
    _settings_slider("حساسية الجيروسكوب", Vector2(365,105), 0.1, 3.0, gyro_sensitivity, func(v): gyro_sensitivity = v)
    _settings_slider("الصوت العام", Vector2(365,175), 0.0, 1.0, master_volume, func(v): master_volume = v; _apply_audio_settings())
    _settings_slider("المؤثرات الصوتية", Vector2(365,245), 0.0, 1.0, effects_volume, func(v): effects_volume = v)
    _settings_slider("الموسيقى", Vector2(365,315), 0.0, 1.0, music_volume, func(v): music_volume = v)

    var gyro_toggle := CheckButton.new()
    gyro_toggle.text = "تشغيل الجيروسكوب"
    gyro_toggle.button_pressed = gyro_enabled
    gyro_toggle.position = Vector2(28,330)
    gyro_toggle.toggled.connect(func(v): gyro_enabled = v; _refresh_settings_info())
    settings_panel.add_child(gyro_toggle)

    var invert_toggle := CheckButton.new()
    invert_toggle.text = "عكس محور النظر العمودي"
    invert_toggle.button_pressed = invert_y
    invert_toggle.position = Vector2(28,375)
    invert_toggle.toggled.connect(func(v): invert_y = v)
    settings_panel.add_child(invert_toggle)

    var quality_label := Label.new()
    quality_label.text = "جودة الرسومات"
    quality_label.position = Vector2(28,430)
    settings_panel.add_child(quality_label)

    var quality := OptionButton.new()
    quality.position = Vector2(155,422)
    quality.size = Vector2(190,42)
    for item in ["اقتصادي","متوازن","مرتفع","فائق"]:
        quality.add_item(item)
    quality.select(2)
    quality.item_selected.connect(_set_graphics_quality)
    settings_panel.add_child(quality)

    var close := Button.new()
    close.text = "حفظ وإغلاق"
    close.position = Vector2(480,520)
    close.size = Vector2(190,48)
    close.pressed.connect(_toggle_settings)
    settings_panel.add_child(close)

    var note := Label.new()
    note.text = "اسحب بإصبعك في يمين الشاشة لتحريك الكاميرا. الجيروسكوب يحتاج هاتفاً يدعم مستشعر الدوران."
    note.position = Vector2(25,520)
    note.size = Vector2(430,55)
    note.autowrap_mode = TextServer.AUTOWRAP_WORD
    note.add_theme_font_size_override("font_size",13)
    settings_panel.add_child(note)
    _refresh_settings_info()

func _settings_slider(caption:String, pos:Vector2, min_value:float, max_value:float, initial:float, callback:Callable) -> void:
    var label := Label.new()
    label.text = caption
    label.position = pos
    label.size = Vector2(300,24)
    label.add_theme_font_size_override("font_size",15)
    settings_panel.add_child(label)
    var slider := HSlider.new()
    slider.position = pos + Vector2(0,28)
    slider.size = Vector2(290,24)
    slider.min_value = min_value
    slider.max_value = max_value
    slider.step = 0.05
    slider.value = initial
    slider.value_changed.connect(callback)
    settings_panel.add_child(slider)

func _set_graphics_quality(index:int) -> void:
    graphics_quality = ["اقتصادي","متوازن","مرتفع","فائق"][index]
    if graphics_quality == "اقتصادي":
        Engine.max_fps = 30
    elif graphics_quality == "متوازن":
        Engine.max_fps = 45
    else:
        Engine.max_fps = 60
    _refresh_settings_info()

func _apply_audio_settings() -> void:
    var bus := AudioServer.get_bus_index("Master")
    if bus >= 0:
        AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.001)))

func _refresh_settings_info() -> void:
    if not settings_info: return
    var gyro_text := "متاح" if gyro_available else "لم يُكتشف مستشعر الجيروسكوب في بيئة التشغيل الحالية"
    settings_info.text = "الجيروسكوب: %s | الجودة: %s | السحب باللمس: مفعّل" % [gyro_text,graphics_quality]

func _touch_button(layer:CanvasLayer,label_text:String,offset:Vector2,action:String,right_side:=false) -> void:
    var b:=Button.new(); b.text=label_text; b.size=Vector2(78,66)
    b.anchor_left=1.0 if right_side else 0.0; b.anchor_top=1.0; b.position=offset
    b.modulate=Color(1,1,1,0.83)
    b.button_down.connect(func(): controls[action]=true)
    b.button_up.connect(func(): controls[action]=false)
    layer.add_child(b)

func _shoot() -> void:
    if ammo<=0: return
    ammo-=1
    var from:=camera.global_position
    var to:=from + -camera.global_transform.basis.z*110.0
    var query:=PhysicsRayQueryParameters3D.create(from,to)
    query.exclude=[player.get_rid()]
    var hit:=get_world_3d().direct_space_state.intersect_ray(query)
    if hit and hit.collider in bots:
        var target:CharacterBody3D=hit.collider
        bots.erase(target); target.queue_free()
        status.text="تم إسقاط الخصم!"

func _reload() -> void:
    var amount:=mini(30-ammo,reserve_ammo); ammo+=amount; reserve_ammo-=amount

func _restart() -> void:
    get_tree().paused=false
    get_tree().reload_current_scene()


func _build_inventory(layer:CanvasLayer) -> void:
    inventory_panel = Panel.new()
    inventory_panel.visible = false
    inventory_panel.anchor_left = 0.5
    inventory_panel.anchor_top = 0.5
    inventory_panel.anchor_right = 0.5
    inventory_panel.anchor_bottom = 0.5
    inventory_panel.position = Vector2(-330,-285)
    inventory_panel.size = Vector2(660,570)
    layer.add_child(inventory_panel)
    var title := Label.new()
    title.text = "خزانة الأزياء والصناديق"
    title.position = Vector2(18,10)
    title.add_theme_font_size_override("font_size",24)
    inventory_panel.add_child(title)
    inventory_text = Label.new()
    inventory_text.position = Vector2(18,48)
    inventory_text.size = Vector2(620,86)
    inventory_text.autowrap_mode = TextServer.AUTOWRAP_WORD
    inventory_text.add_theme_font_size_override("font_size",16)
    inventory_panel.add_child(inventory_text)
    _inventory_button("صندوق كلاسيكي",Vector2(18,145),Vector2(195,48),func(): _open_typed_crate("كلاسيكي"))
    _inventory_button("صندوق مميز",Vector2(232,145),Vector2(195,48),func(): _open_typed_crate("مميز"))
    _inventory_button("صندوق مخصص",Vector2(446,145),Vector2(195,48),func(): _open_typed_crate("مخصص"))
    _inventory_button("دولاب الحظ",Vector2(18,205),Vector2(195,48),_spin_lucky_wheel)
    _inventory_button("مكافأة يومية",Vector2(232,205),Vector2(195,48),_daily_reward)
    _inventory_button("تطوير السلاح",Vector2(446,205),Vector2(195,48),_upgrade_weapon)
    _inventory_button("السكن التالي",Vector2(18,265),Vector2(195,48),_cycle_outfit)
    _inventory_button("تبديل مظهر السلاح",Vector2(232,265),Vector2(195,48),_cycle_weapon_skin)
    _inventory_button("إغلاق",Vector2(446,265),Vector2(195,48),_toggle_inventory)
    var collection_title := Label.new()
    collection_title.text = "مجموعتك — أكثر من 300 مظهر متاح للاكتشاف"
    collection_title.position = Vector2(18,330)
    collection_title.add_theme_font_size_override("font_size",18)
    inventory_panel.add_child(collection_title)
    var collection_help := Label.new()
    collection_help.text = "تُضاف المكافآت التي تحصل عليها إلى الخزانة تلقائياً. الندرة تحدد فرصة الظهور."
    collection_help.position = Vector2(18,365)
    collection_help.size = Vector2(620,55)
    collection_help.autowrap_mode = TextServer.AUTOWRAP_WORD
    collection_help.add_theme_font_size_override("font_size",15)
    inventory_panel.add_child(collection_help)
    _refresh_inventory()

func _inventory_button(caption:String,pos:Vector2,button_size:Vector2,callback:Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.position = pos
    b.size = button_size
    b.pressed.connect(callback)
    inventory_panel.add_child(b)

func _toggle_inventory() -> void:
    inventory_panel.visible = not inventory_panel.visible
    if inventory_panel.visible and settings_panel:
        settings_panel.visible = false
    _refresh_inventory()

func _build_skin_catalog() -> void:
    skin_catalog.clear()
    var themes := ["الصحراء","العاصفة","الشبح","النخبة","الصقر","العقرب","التنين","الذئب","الفهد","الحارس","البرق","الظل","الذهب","الجليد","اللهب","المرجان","الليل","الرعد","الواحة","المحارب"]
    var finishes := ["الرملي","الفولاذي","الذهبي","الأسود","الأزرق","الأحمر","الفضي","الزمردي"]
    var pieces := ["زي","درع","خوذة","قناع","مظهر بندقية","مظهر مسدس","حقيبة","حذاء"]
    var rarities := ["شائع","غير شائع","نادر","ملحمي","أسطوري","خرافي"]
    for i in range(320):
        var theme:String = themes[i % themes.size()]
        var finish:String = finishes[(i / themes.size()) % finishes.size()]
        var piece:String = pieces[(i / (themes.size()*finishes.size())) % pieces.size()]
        var rarity_index := 0
        if i >= 120: rarity_index = 1
        if i >= 190: rarity_index = 2
        if i >= 250: rarity_index = 3
        if i >= 285: rarity_index = 4
        if i >= 310: rarity_index = 5
        skin_catalog.append({
            "id": i,
            "name": piece+" "+theme+" "+finish,
            "rarity": rarities[rarity_index],
            "type": "سلاح" if piece.contains("مظهر") else "ملابس"
        })

func _refresh_inventory() -> void:
    if not inventory_text: return
    inventory_text.text = "الرصيد: %d عملة   |   الصناديق المجانية: %d\\nالزي المجهز: %s   |   السلاح: %s (مستوى %d)\\nالمظاهر التي تملكها: %d   |   المتاحة في مجموعة اللعبة: %d\\nآخر مكافأة: %s" % [ls_coins,crate_count,equipped_outfit,equipped_weapon_skin,weapon_level,owned_outfits.size()+owned_weapon_skins.size(),skin_catalog.size(),last_reward]

func _open_typed_crate(crate_type:String) -> void:
    selected_crate_type = crate_type
    var cost := 0
    if crate_type == "مميز": cost = 180
    elif crate_type == "مخصص": cost = 300
    else: cost = 0
    if crate_type == "كلاسيكي":
        if crate_count <= 0:
            status.text = "لا يوجد صندوق كلاسيكي مجاني. احصل على مكافأة يومية."
            return
        crate_count -= 1
    else:
        if ls_coins < cost:
            status.text = "تحتاج إلى %d عملة لفتح الصندوق %s" % [cost,crate_type]
            return
        ls_coins -= cost
    _roll_skin_reward(crate_type)
    _refresh_inventory()

func _roll_skin_reward(crate_type:String) -> void:
    var roll := rng.randf()
    var rarity_index := 0
    if crate_type == "كلاسيكي":
        if roll > 0.62: rarity_index = 1
        if roll > 0.88: rarity_index = 2
        if roll > 0.985: rarity_index = 3
    elif crate_type == "مميز":
        if roll > 0.25: rarity_index = 1
        if roll > 0.62: rarity_index = 2
        if roll > 0.88: rarity_index = 3
        if roll > 0.985: rarity_index = 4
    else:
        if roll > 0.15: rarity_index = 2
        if roll > 0.48: rarity_index = 3
        if roll > 0.82: rarity_index = 4
        if roll > 0.97: rarity_index = 5
    var candidates:Array[Dictionary] = []
    for item in skin_catalog:
        var rarity_name:String = str(item["rarity"])
        var target := ["شائع","غير شائع","نادر","ملحمي","أسطوري","خرافي"][rarity_index]
        if rarity_name == target:
            candidates.append(item)
    if candidates.is_empty(): candidates = skin_catalog
    var reward:Dictionary = candidates[rng.randi_range(0,candidates.size()-1)]
    var reward_name:String = str(reward["name"])
    var reward_type:String = str(reward["type"])
    if reward_type == "سلاح":
        if not owned_weapon_skins.has(reward_name): owned_weapon_skins.append(reward_name)
        equipped_weapon_skin = reward_name
    else:
        if not owned_outfits.has(reward_name): owned_outfits.append(reward_name)
        equipped_outfit = reward_name
    last_reward = "%s — %s (%s)" % [reward_name,reward["rarity"],crate_type]
    status.text = "مبروك! حصلت على %s" % last_reward

func _spin_lucky_wheel() -> void:
    var cost := 100
    if ls_coins < cost:
        status.text = "تحتاج إلى 100 عملة لتدوير دولاب الحظ"
        return
    ls_coins -= cost
    var roll := rng.randf()
    if roll < 0.02:
        ls_coins += 1500
        last_reward = "جائزة كبرى: 1500 عملة"
    elif roll < 0.12:
        crate_count += 3
        last_reward = "ثلاثة صناديق كلاسيكية"
    elif roll < 0.35:
        ls_coins += 250
        last_reward = "250 عملة"
    else:
        _roll_skin_reward("مميز")
        _refresh_inventory()
        return
    status.text = "دولاب الحظ: " + last_reward
    _refresh_inventory()

func _cycle_outfit() -> void:
    if owned_outfits.size() < 2:
        status.text = "لا تملك أزياء إضافية بعد. افتح صندوقاً أولاً."
        return
    var index := owned_outfits.find(equipped_outfit)
    equipped_outfit = owned_outfits[(index + 1) % owned_outfits.size()]
    status.text = "تم تجهيز الزي: " + equipped_outfit
    _refresh_inventory()

func _cycle_weapon_skin() -> void:
    if owned_weapon_skins.size() < 2:
        status.text = "لا تملك مظاهر أسلحة إضافية بعد."
        return
    var index := owned_weapon_skins.find(equipped_weapon_skin)
    equipped_weapon_skin = owned_weapon_skins[(index + 1) % owned_weapon_skins.size()]
    status.text = "تم تجهيز مظهر السلاح: " + equipped_weapon_skin
    _refresh_inventory()

func _daily_reward() -> void:
    ls_coins += 300
    crate_count += 1
    status.text = "مكافأة مجانية: +300 عملة وصندوق"
    _refresh_inventory()

func _upgrade_weapon() -> void:
    var cost := weapon_level * 250
    if weapon_level >= 5:
        status.text = "وصل السلاح إلى أعلى مستوى تجريبي"
        return
    if ls_coins < cost:
        status.text = "تحتاج %d عملة لتطوير السلاح" % cost
        return
    ls_coins -= cost
    weapon_level += 1
    status.text = "تم تطوير السلاح إلى المستوى %d" % weapon_level
    _refresh_inventory()

func _cycle_outfit() -> void:
    if owned_outfits.size() < 2:
        status.text = "افتح صندوقاً للحصول على أزياء إضافية"
        return
    var index := owned_outfits.find(equipped_outfit)
    equipped_outfit = owned_outfits[(index + 1) % owned_outfits.size()]
    status.text = "تم تجهيز: " + equipped_outfit
    _refresh_inventory()
