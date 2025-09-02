# Pasture.gd - Procedural pasture environment
extends Node3D

@export_group("Terrain")
@export var terrain_size: Vector2 = Vector2(100, 100)
@export var terrain_subdivisions: int = 50
@export var hill_height: float = 3.0
@export var hill_frequency: float = 0.05

@export_group("Grass")
@export var grass_color_1: Color = Color(0.3, 0.5, 0.2)
@export var grass_color_2: Color = Color(0.4, 0.6, 0.3)
@export var enable_grass_texture: bool = true

@export_group("Fencing")
@export var create_fences: bool = true
@export var fence_height: float = 1.5
@export var fence_post_spacing: float = 4.0

@export_group("Props")
@export var tree_count: int = 5
@export var rock_count: int = 10
@export var flower_patch_count: int = 8

@export_group("Atmosphere")
@export var time_of_day: float = 14.0  # 24-hour format
@export var fog_enabled: bool = false
@export var wind_strength: float = 0.5

var terrain_mesh: MeshInstance3D
var props_container: Node3D


func _ready() -> void:
	create_environment()
	create_terrain()
	if create_fences:
		create_fence_boundary()
	populate_props()
	setup_lighting()
	create_camera()


func create_camera() -> void:
	var camera = Camera3D.new()
	camera.position = Vector3(5, 10, 10)
	camera.look_at_from_position(Vector3.ZERO, Vector3.ZERO)
	var camera_script = load("res://scripts/CameraController.gd")
	camera.set_script(camera_script)
	add_child(camera)


func create_environment() -> void:
	var env = Environment.new()
	
	# Sky
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.4, 0.6, 0.9)
	sky_mat.sky_horizon_color = Color(0.8, 0.85, 0.95)
	sky_mat.ground_bottom_color = grass_color_1
	sky_mat.ground_horizon_color = Color(0.9, 0.9, 0.85)
	sky.sky_material = sky_mat
	env.sky = sky
	
	# Lighting
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.4
	env.ambient_light_color = Color(1.0, 0.98, 0.95)
	
	# Fog for depth
	if fog_enabled:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.005
		env.volumetric_fog_albedo = Color(0.9, 0.95, 1.0)
		env.volumetric_fog_emission = Color(0.8, 0.85, 0.9)
		env.volumetric_fog_emission_energy = 0.1
	
	var world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func create_terrain() -> void:
	terrain_mesh = MeshInstance3D.new()
	terrain_mesh.name = "Terrain"
	
	# Create plane mesh with subdivisions for hills
	var plane = PlaneMesh.new()
	plane.size = terrain_size
	plane.subdivide_width = terrain_subdivisions
	plane.subdivide_depth = terrain_subdivisions
	
	terrain_mesh.mesh = plane
	
	# Create material with grass appearance
	var mat = StandardMaterial3D.new()
	mat.albedo_color = grass_color_1
	mat.roughness = 0.9
	
	if enable_grass_texture:
		# Create simple grass texture with noise
		var img = Image.create(256, 256, false, Image.FORMAT_RGB8)
		for x in 256:
			for y in 256:
				var noise_val = sin(x * 0.1) * cos(y * 0.1) + randf() * 0.2
				var color = grass_color_1.lerp(grass_color_2, noise_val)
				img.set_pixel(x, y, color)
		
		var tex = ImageTexture.create_from_image(img)
		mat.albedo_texture = tex
		mat.uv1_scale = Vector3(10, 10, 1)  # Tile the texture
	
	terrain_mesh.material_override = mat
	
	# Add collision
	terrain_mesh.create_trimesh_collision()
	
	# Deform mesh for rolling hills
	if hill_height > 0:
		deform_terrain_hills()
	
	add_child(terrain_mesh)


func deform_terrain_hills() -> void:
	# Get mesh data
	var array_mesh = terrain_mesh.mesh as PlaneMesh
	if not array_mesh:
		return
	
	# This would require converting to ArrayMesh for vertex manipulation
	# For now, we'll add hill props instead
	pass


func create_fence_boundary() -> void:
	var fence_container = Node3D.new()
	fence_container.name = "Fences"
	
	var post_material = StandardMaterial3D.new()
	post_material.albedo_color = Color(0.4, 0.3, 0.2)
	
	var rail_material = StandardMaterial3D.new()
	rail_material.albedo_color = Color(0.5, 0.4, 0.3)
	
	# Calculate fence positions
	var half_width = terrain_size.x / 2
	var half_depth = terrain_size.y / 2
	
	# Create fence posts along each edge
	for side in 4:
		var post_count = int(terrain_size.x / fence_post_spacing)
		
		for i in post_count + 1:
			var post = MeshInstance3D.new()
			var post_mesh = BoxMesh.new()
			post_mesh.size = Vector3(0.15, fence_height, 0.15)
			post.mesh = post_mesh
			post.material_override = post_material
			
			# Position based on side
			match side:
				0:  # North
					post.position = Vector3(-half_width + i * fence_post_spacing, fence_height/2, half_depth)
				1:  # South
					post.position = Vector3(-half_width + i * fence_post_spacing, fence_height/2, -half_depth)
				2:  # East
					post.position = Vector3(half_width, fence_height/2, -half_depth + i * fence_post_spacing)
				3:  # West
					post.position = Vector3(-half_width, fence_height/2, -half_depth + i * fence_post_spacing)
			
			fence_container.add_child(post)
			
			# Add horizontal rails between posts
			if i > 0:
				for rail_height in [0.3, 0.7]:
					var rail = MeshInstance3D.new()
					var rail_mesh = BoxMesh.new()
					rail_mesh.size = Vector3(fence_post_spacing, 0.1, 0.05)
					rail.mesh = rail_mesh
					rail.material_override = rail_material
					
					# Position rails
					match side:
						0, 1:  # North/South
							rail.position = post.position - Vector3(fence_post_spacing/2, fence_height/2 - fence_height * rail_height, 0)
						2, 3:  # East/West
							rail.position = post.position - Vector3(0, fence_height/2 - fence_height * rail_height, fence_post_spacing/2)
							rail.rotation.y = PI/2
					
					fence_container.add_child(rail)
	
	add_child(fence_container)


func populate_props() -> void:
	props_container = Node3D.new()
	props_container.name = "Props"
	
	# Add trees
	for i in tree_count:
		create_tree(random_position_on_terrain())
	
	# Add rocks
	for i in rock_count:
		create_rock(random_position_on_terrain())
	
	# Add flower patches
	for i in flower_patch_count:
		create_flower_patch(random_position_on_terrain())
	
	add_child(props_container)


func create_tree(pos: Vector3) -> void:
	var tree = Node3D.new()
	
	# Trunk
	var trunk = MeshInstance3D.new()
	var trunk_mesh = CylinderMesh.new()
	trunk_mesh.height = 4.0 + randf() * 2.0
	trunk_mesh.top_radius = 0.2
	trunk_mesh.bottom_radius = 0.4
	trunk.mesh = trunk_mesh
	
	var trunk_mat = StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.3, 0.2, 0.1)
	trunk.material_override = trunk_mat
	trunk.position.y = trunk_mesh.height / 2
	
	# Foliage (simple sphere for now)
	var foliage = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 2.0 + randf()
	sphere.height = sphere.radius * 2
	foliage.mesh = sphere
	
	var foliage_mat = StandardMaterial3D.new()
	foliage_mat.albedo_color = Color(0.2, 0.4, 0.1)
	foliage_mat.roughness = 1.0
	foliage.material_override = foliage_mat
	foliage.position.y = trunk_mesh.height + sphere.radius * 0.7
	
	tree.add_child(trunk)
	tree.add_child(foliage)
	tree.position = pos
	
	# Random rotation for variety
	tree.rotation.y = randf() * TAU
	
	props_container.add_child(tree)


func create_rock(pos: Vector3) -> void:
	var rock = MeshInstance3D.new()
	
	# Use a deformed sphere for rock shape
	var sphere = SphereMesh.new()
	sphere.radius = 0.3 + randf() * 0.5
	sphere.height = sphere.radius * (1.5 + randf() * 0.5)
	rock.mesh = sphere
	
	var rock_mat = StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.4, 0.4, 0.35)
	rock_mat.roughness = 1.0
	rock.material_override = rock_mat
	
	rock.position = pos
	rock.position.y = sphere.radius * 0.5
	rock.rotation = Vector3(randf() * 0.3, randf() * TAU, randf() * 0.3)
	rock.scale = Vector3(1 + randf() * 0.5, 0.7 + randf() * 0.3, 1 + randf() * 0.5)
	
	props_container.add_child(rock)


func create_flower_patch(pos: Vector3) -> void:
	var patch = Node3D.new()
	var flower_count = 5 + randi() % 10
	
	for i in flower_count:
		var flower = MeshInstance3D.new()
		var flower_mesh = SphereMesh.new()
		flower_mesh.radius = 0.1
		flower_mesh.height = 0.2
		flower.mesh = flower_mesh
		
		var flower_mat = StandardMaterial3D.new()
		var colors = [Color.YELLOW, Color.MAGENTA, Color.WHITE, Color.ORANGE_RED]
		flower_mat.albedo_color = colors[randi() % colors.size()]
		flower_mat.emission_enabled = true
		flower_mat.emission = flower_mat.albedo_color
		flower_mat.emission_energy = 0.2
		flower.material_override = flower_mat
		
		# Scatter flowers in patch
		var offset = Vector3(randf() * 2 - 1, 0.1, randf() * 2 - 1)
		flower.position = offset
		
		patch.add_child(flower)
	
	patch.position = pos
	props_container.add_child(patch)


func setup_lighting() -> void:
	# Sun light with time of day
	var sun = DirectionalLight3D.new()
	sun.name = "Sun"
	
	# Calculate sun angle based on time
	var sun_angle = (time_of_day - 6.0) / 12.0 * PI  # 6am to 6pm arc
	sun.rotation.x = -sun_angle
	sun.rotation.y = -PI/4
	
	# Adjust light color based on time
	if time_of_day < 7 or time_of_day > 19:
		sun.light_color = Color(1.0, 0.7, 0.4)  # Golden hour
		sun.light_energy = 0.6
	else:
		sun.light_color = Color(1.0, 0.98, 0.95)
		sun.light_energy = 1.0
	
	sun.shadow_enabled = true
	add_child(sun)
	
	# Fill light
	var fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(30, 135, 0)
	fill.light_energy = 0.2
	fill.light_color = Color(0.7, 0.8, 1.0)
	add_child(fill)


func random_position_on_terrain() -> Vector3:
	var margin = 5.0  # Keep props away from edges
	var x = randf_range(-terrain_size.x/2 + margin, terrain_size.x/2 - margin)
	var z = randf_range(-terrain_size.y/2 + margin, terrain_size.y/2 - margin)
	return Vector3(x, 0, z)


# Helper to add grazing areas or paths
func create_dirt_patch(pos: Vector3, radius: float = 3.0) -> void:
	var patch = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.height = 0.05
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	patch.mesh = cylinder
	
	var dirt_mat = StandardMaterial3D.new()
	dirt_mat.albedo_color = Color(0.4, 0.3, 0.2)
	dirt_mat.roughness = 1.0
	patch.material_override = dirt_mat
	
	patch.position = pos
	patch.position.y = 0.01  # Slightly above ground
	add_child(patch)
