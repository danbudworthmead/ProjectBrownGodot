extends CharacterBody3D


@onready var agent: NavigationAgent3D = $NavigationAgent3D


@export var speed: float
@export var brain: Brain


var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var map_ready = false
var node_index = 0


func _ready():
	brain.init(self, agent)


func _physics_process(delta):
	brain.tick(delta)
	
	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	move_and_slide()
