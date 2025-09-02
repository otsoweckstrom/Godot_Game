# Main.gd - Simple 3D Sandbox
extends Node3D

func _ready() -> void:
	# Environment
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.3
	
	var world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	
	# Ground
	var ground = MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(50, 50)
	
	var ground_mat = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.2, 0.3, 0.2)
	ground.material_override = ground_mat
	add_child(ground)
	
	# Camera with controller
	var camera = Camera3D.new()
	camera.position = Vector3(5, 10, 10)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	var camera_script = load("res://scripts/CameraController.gd")
	camera.set_script(camera_script)
	add_child(camera)
	
	# Light
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -45, 0)
	sun.shadow_enabled = true
	add_child(sun)
	
	print("3D Sandbox ready!")
