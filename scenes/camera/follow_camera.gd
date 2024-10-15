extends Node3D

@export var target : NodePath;
@onready var target_node = get_node(target);

@export var snappiness : float;

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta):
	# lerp our position to the target's position
	transform.origin = lerp(transform.origin, target_node.transform.origin, snappiness * delta)
	pass
