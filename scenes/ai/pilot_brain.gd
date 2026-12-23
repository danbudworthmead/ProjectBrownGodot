class_name PilotBrain
extends RefCounted
## The trained network: two hidden layers that turn what PilotSenses sees into a choice for
## PilotHands. training/train.py writes the file.

const FILE := "res://scenes/ai/pilot_brain.json"

var is_loaded := false
## How random its choices are. 0 always takes the best one.
var temperature := 0.0

var _mean: PackedFloat32Array
var _spread: PackedFloat32Array
## Per layer: {rows, biases, inputs, outputs}. The weights are packed four at a time, because a
## Vector4's dot product is much faster than four multiplications in GDScript.
var _layers: Array[Dictionary] = []


func _init(path := FILE) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or int(data.get("inputs", 0)) != PilotSenses.SIZE:
		push_warning("%s doesn't fit PilotSenses, so it has to be trained again." % path)
		return
	temperature = data.temperature
	_mean = _floats(data.mean)
	_spread = _floats(data.spread)
	for layer: Dictionary in data.layers:
		_layers.append(_pack(_floats(layer.weights), _floats(layer.biases), int(layer.inputs)))
	is_loaded = true


func choose(senses: PackedFloat32Array) -> int:
	var scores := think(senses)
	if temperature > 0.0:
		for i in scores.size():
			scores[i] = scores[i] / temperature - log(-log(clampf(randf(), 1e-9, 1.0 - 1e-9)))
	var best := 0
	for i in scores.size():
		if scores[i] > scores[best]:
			best = i
	return best


## The network's score for each choice.
func think(senses: PackedFloat32Array) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	values.resize(senses.size())
	for i in senses.size():
		values[i] = clampf((senses[i] - _mean[i]) / _spread[i], -5.0, 5.0)
	for i in _layers.size():
		values = _run(_layers[i], values, i < _layers.size() - 1)
	return values


static func _run(layer: Dictionary, values: PackedFloat32Array, is_hidden: bool) -> PackedFloat32Array:
	var quads := _quads(values)
	var width := quads.size()
	var rows: PackedVector4Array = layer.rows
	var out: PackedFloat32Array = layer.biases.duplicate()
	var at := 0
	for i in out.size():
		var sum := out[i]
		for quad in width:
			sum += rows[at + quad].dot(quads[quad])
		at += width
		out[i] = maxf(sum, 0.0) if is_hidden else sum
	return out


static func _pack(weights: PackedFloat32Array, biases: PackedFloat32Array, inputs: int) -> Dictionary:
	var rows := PackedVector4Array()
	for i in biases.size():
		rows.append_array(_quads(weights.slice(i * inputs, (i + 1) * inputs)))
	return {rows = rows, biases = biases}


static func _quads(values: PackedFloat32Array) -> PackedVector4Array:
	var padded := values.duplicate()
	padded.resize(ceili(values.size() / 4.0) * 4)
	var quads := PackedVector4Array()
	quads.resize(padded.size() / 4)
	for i in quads.size():
		quads[i] = Vector4(padded[i * 4], padded[i * 4 + 1], padded[i * 4 + 2], padded[i * 4 + 3])
	return quads


static func _floats(text: String) -> PackedFloat32Array:
	return Marshalls.base64_to_raw(text).to_float32_array()
