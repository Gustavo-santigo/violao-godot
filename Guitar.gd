extends Node2D

@export var sample_paths: Array[String] = [
	"res://string_6_E2.wav",
	"res://string_5_A2.wav",
	"res://string_4_D3.wav",
	"res://string_3_G3.wav",
	"res://string_2_B3.wav",
	"res://string_1_E4.wav"
]
var number: Array = [0, 1, 2, 3, 4, 5]
var chord_tabs: Array = [
	{
		"C":[0,3,2,0,1,0],
		"G":[3,2,0,0,0,3],
		"D":[0,0,0,2,3,2],
		"A":[0,0,2,2,2,0],
		"E":[0,2,2,1,0,0],
		"F":[1,3,3,2,1,1]
	},
	{
		"Am":[0,0,2,2,1,0],
		"Em":[0,2,2,0,0,0],
		"Dm":[0,0,0,2,3,1],
		"Bm":[2,2,4,4,3,2],
		"F#m":[2,4,4,2,2,2]
	},
	{
		"A7":[0,0,2,0,2,0],
		"E7":[0,2,0,1,0,0],
		"C7":[0,3,2,3,1,0],
		"B7":[2,1,2,0,2,0],
		"D7":[0,0,0,2,1,2]
	},
	{
		"C5":[0,3,5,5,0,0],
		"G5":[3,5,5,0,0,0],
		"D5":[0,0,0,2,3,5],
		"A5":[0,0,2,2,0,0],
		"E5":[0,2,2,0,0,0]
	}
]

var current_tab: int = 0
var chords: Dictionary
var current_chord: String

signal chord_changed(chord_name: String)

var players: Array[AudioStreamPlayer2D] = []


func _ready():
	randomize()
	_initialize_tab()
	_initialize_players()
	emit_signal("chord_changed", current_chord)


func _initialize_tab():
	chords = chord_tabs[current_tab]
	current_chord = chords.keys()[0]


func _initialize_players():
	for i in range(6):
		var player := get_node("StringPlayers/String" + str(i)) as AudioStreamPlayer2D
		players.append(player)

	for i in range(min(sample_paths.size(), players.size())):
		var stream := load(sample_paths[i])
		if stream:
			players[i].stream = stream


func change_tab(direction: int):
	current_tab = wrapi(current_tab + direction, 0, chord_tabs.size())
	_initialize_tab()
	emit_signal("chord_changed", current_chord)


func set_chord(name: String):
	if not chords.has(name):
		return
	current_chord = name
	emit_signal("chord_changed", name)


func semitone_to_pitch(semitones: float) -> float:
	return pow(2.0, semitones / 12.0)


func play_string(index: int, fret: int, velocity: float = 1.0):
	if index < 0 or index >= players.size():
		return

	var player := players[index]
	if player.stream == null:
		return

	var pitch := semitone_to_pitch(fret)
	pitch *= randf_range(0.997, 1.003)

	player.stop()
	player.pitch_scale = pitch
	player.volume_db = linear_to_db(clamp(velocity, 0.01, 1.0))
	player.play()


func play_open_string(index: int):
	play_string(index, 0, 1.0)


func strum(direction: String = "down", velocity: float = 1.0, spacing: float = 0.025):
	if not chords.has(current_chord):
		return

	var frets: Array = chords[current_chord]
	var order := range(6)

	if direction == "up":
		order.reverse()

	_strum_sequence(frets, order, velocity, spacing)


func _strum_sequence(frets: Array, order: Array, velocity: float, spacing: float) -> void:
	for i in order:
		var fret: int = frets[i]
		if fret >= 0:
			play_string(i, fret, velocity)
		await get_tree().create_timer(spacing).timeout

var i = 0
func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_T:
			if i >= 5:
				i = 0
			i += 1
			play_open_string(number[i])
		if event.keycode == KEY_Z:
			play_open_string(0)
		if event.keycode == KEY_X:
			play_open_string(1)
		if event.keycode == KEY_C:
			play_open_string(2)
		if event.keycode == KEY_V:
			play_open_string(3)
		if event.keycode == KEY_B:
			play_open_string(4)
		if event.keycode == KEY_N:
			play_open_string(5)
		if event.keycode == KEY_SPACE:
			strum("down", 1.0, 0.03)
