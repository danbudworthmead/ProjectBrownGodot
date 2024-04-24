extends CharacterBody3D

@export var speed : float
@export var path : NodePath

@onready var agent : NavigationAgent3D = $NavigationAgent3D
@onready var walk_path : Node = get_node(path)

var target: Vector3
var map_ready = false

func _ready():
    target = walk_path.get_child(0).global_transform.origin
    updateTargetLocation(target)
    await get_tree().create_timer(0.1).timeout  # Wait for a short time
    map_ready = true  # Set map_ready to true after waiting

func _physics_process(_delta):
    if map_ready:  # Only execute if map is ready

        if target != global_transform.origin:
            look_at(target)
			
        rotation.x = 0
        rotation.z = 0
		
        if position.distance_to(target) > 0.5:
            var curLoc = global_transform.origin
            var nextLoc = agent.get_next_path_position()
            velocity = (nextLoc - curLoc).normalized() * speed
            target.y = 0
            move_and_slide()

func updateTargetLocation(newTarget):
    agent.target_position = newTarget