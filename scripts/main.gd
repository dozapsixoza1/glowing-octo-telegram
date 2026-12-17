extends Node3D

const MOVE_SPEED := 6.0
const LOOK_SENSITIVITY := 0.004
const JOYSTICK_RADIUS := 110.0

var player: CharacterBody3D
var camera: Camera3D
var pitch := 0.0
var move_touch := -1
var look_touch := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var last_look_position := Vector2.ZERO
var hud_label: Label


func _ready() -> void:
    create_environment()
    create_arena()
    create_player()
    create_hud()


func create_environment() -> void:
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.035, 0.045, 0.065)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.62, 0.75)
    environment.ambient_light_energy = 0.8
    world.environment = environment
    add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
    sun.light_energy = 1.15
    add_child(sun)


func create_arena() -> void:
    create_box("ArenaFloor", Vector3(0, -0.5, 0), Vector3(42, 1, 42), Color(0.12, 0.16, 0.19))
    create_box("NorthBoundary", Vector3(0, 2, -21), Vector3(42, 4, 0.8), Color(0.20, 0.25, 0.30))
    create_box("SouthBoundary", Vector3(0, 2, 21), Vector3(42, 4, 0.8), Color(0.20, 0.25, 0.30))
    create_box("EastBoundary", Vector3(21, 2, 0), Vector3(0.8, 4, 42), Color(0.20, 0.25, 0.30))
    create_box("WestBoundary", Vector3(-21, 2, 0), Vector3(0.8, 4, 42), Color(0.20, 0.25, 0.30))

    create_box("CoverA", Vector3(-6, 1, -5), Vector3(5, 2, 2), Color(0.30, 0.34, 0.38))
    create_box("CoverB", Vector3(6, 1, 4), Vector3(3, 2, 4), Color(0.25, 0.31, 0.36))
    create_box("CoverC", Vector3(-8, 1, 9), Vector3(4, 2, 2), Color(0.30, 0.34, 0.38))
    create_box("CoverD", Vector3(9, 1, -9), Vector3(4, 2, 2), Color(0.30, 0.34, 0.38))

    create_beacon(Vector3(0, 1.2, -12), Color(0.1, 0.8, 1.0))
    create_beacon(Vector3(12, 1.2, 0), Color(0.35, 1.0, 0.55))
    create_beacon(Vector3(-12, 1.2, 0), Color(1.0, 0.65, 0.2))


func create_box(object_name: String, position_3d: Vector3, dimensions: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = object_name
    body.position = position_3d
    add_child(body)

    var mesh_instance := MeshInstance3D.new()
    var box_mesh := BoxMesh.new()
    box_mesh.size = dimensions
    mesh_instance.mesh = box_mesh

    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9
    mesh_instance.material_override = material
    body.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)


func create_beacon(beacon_position: Vector3, beacon_color: Color) -> void:
    var beacon := MeshInstance3D.new()
    beacon.position = beacon_position
    var sphere := SphereMesh.new()
    sphere.radius = 0.65
    sphere.height = 1.3
    beacon.mesh = sphere

    var material := StandardMaterial3D.new()
    material.albedo_color = beacon_color
    material.emission_enabled = true
    material.emission = beacon_color
    material.emission_energy_multiplier = 1.8
    beacon.material_override = material
    add_child(beacon)


func create_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1.5, 13)
    add_child(player)

    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.height = 1.8
    capsule.radius = 0.38
    collision.shape = capsule
    player.add_child(collision)

    camera = Camera3D.new()
    camera.position = Vector3(0, 0.58, 0)
    camera.current = true
    player.add_child(camera)


func create_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    hud_label = Label.new()
    hud_label.text = "PROJECT STRIKE  |  ARCADE ARENA\nLEFT SIDE: MOVE     RIGHT SIDE: LOOK"
    hud_label.position = Vector2(24, 22)
    hud_label.add_theme_font_size_override("font_size", 22)
    hud_label.add_theme_color_override("font_color", Color(0.78, 0.92, 1.0))
    layer.add_child(hud_label)


func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.5 and move_touch == -1:
                move_touch = event.index
                move_origin = event.position
                move_vector = Vector2.ZERO
            elif look_touch == -1:
                look_touch = event.index
                last_look_position = event.position
        else:
            if event.index == move_touch:
                move_touch = -1
                move_vector = Vector2.ZERO
            if event.index == look_touch:
                look_touch = -1

    elif event is InputEventScreenDrag:
        if event.index == move_touch:
            move_vector = ((event.position - move_origin) / JOYSTICK_RADIUS).limit_length(1.0)
        elif event.index == look_touch:
            rotate_player(event.relative)


func rotate_player(relative_motion: Vector2) -> void:
    if player == null:
        return
    player.rotate_y(-relative_motion.x * LOOK_SENSITIVITY)
    pitch = clampf(pitch - relative_motion.y * LOOK_SENSITIVITY, -1.2, 1.2)
    camera.rotation.x = pitch


func _physics_process(delta: float) -> void:
    if player == null:
        return

    var keyboard_input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    var input_vector := move_vector
    if keyboard_input.length() > 0.05:
        input_vector = keyboard_input

    var local_direction := Vector3(input_vector.x, 0, input_vector.y)
    var world_direction := player.global_transform.basis * local_direction
    world_direction.y = 0
    world_direction = world_direction.normalized()

    player.velocity.x = world_direction.x * MOVE_SPEED
    player.velocity.z = world_direction.z * MOVE_SPEED

    if not player.is_on_floor():
        player.velocity.y -= 22.0 * delta
    else:
        player.velocity.y = 0.0

    player.move_and_slide()
