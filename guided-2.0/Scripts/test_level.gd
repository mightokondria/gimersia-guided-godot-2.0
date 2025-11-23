extends Node2D

@onready var player: CharacterBody2D = $player
@onready var start_position = $StartPosition
@onready var transition = $transition
# --- BARIS-BARIS YANG DIPERBARUI ---
@onready var camera_2d = $CameraSystem/Camera2D
@onready var camera_pos_1 = $CameraSystem/CameraPosition1
@onready var camera_pos_2 = $CameraSystem/CameraPosition2
@onready var camera_pos_3 = $CameraSystem/CameraPosition3
# ------------------------------------
@onready var camera_transition_timer = $CameraTransitionTimer
@onready var after_image_container = $AfterImageContainer

var camera_positions = {}
var current_camera_index = 1
var is_transitioning = false

func _ready():
	# Muat semua posisi kamera ke dalam dictionary
	camera_positions[1] = camera_pos_1.global_position
	camera_positions[2] = camera_pos_2.global_position
	camera_positions[3] = camera_pos_3.global_position

	# Atur posisi awal
	player.global_position = start_position.global_position
	camera_2d.global_position = camera_positions[current_camera_index]

# --- Logika Reset ---
func _on_finish_area_body_entered(body):
	if body == player and not is_transitioning:
		transition.start_transition()

func _on_transition_transition_midpoint_reached():
	player.global_position = start_position.global_position
	player.velocity = Vector2.ZERO
	move_camera_to(1)

# --- LOGIKA TRANSISI KAMERA YANG SOLID ---

# Fungsi tunggal ini akan dipanggil oleh SEMUA trigger kamera
func switch_room(body, target_room_index):
	# ATURAN UTAMA: Abaikan jika...
	# 1. Yang masuk bukan pemain.
	# 2. Kita sudah berada di ruangan target.
	# 3. Transisi lain sedang berlangsung.
	if body != player or target_room_index == current_camera_index or is_transitioning:
		return

	# Jika aturan lolos, mulai proses transisi
	is_transitioning = true
	move_camera_to(target_room_index)
	player.freeze()
	camera_transition_timer.start()
	#lorem.start_transition()

# Fungsi bantuan untuk memindahkan kamera
func move_camera_to(room_index):
	if camera_positions.has(room_index):
		camera_2d.global_position = camera_positions[room_index]
		current_camera_index = room_index

# Dipanggil saat jeda pembekuan selesai
func _on_camera_transition_timer_timeout():
	player.unfreeze()
	is_transitioning = false

# FUNGSI BARU: Dipanggil oleh sinyal dari pemain
func _on_player_create_after_image(texture, spawn_pos, is_flipped):
	# 1. Buat node Sprite2D baru dari kode
	var after_image = Sprite2D.new()

	# 2. Atur propertinya berdasarkan data dari pemain
	after_image.texture = texture
	after_image.global_position = spawn_pos
	after_image.flip_h = is_flipped
	
	# 3. Tambahkan ke adegan di dalam kontainer
	after_image_container.add_child(after_image)
	
	# 4. Atur warna awal (biru semi-transparan seperti Celeste)
	after_image.modulate = Color(0.5, 0.7, 1, 0.7)
	
	# 5. Buat Tween untuk memudarkannya
	var tween = create_tween()
	# Animasikan properti 'modulate' dari warna saat ini ke warna transparan total
	tween.tween_property(after_image, "modulate", Color(0.5, 0.7, 1, 0), 0.4)
	
	# 6. Setelah animasi pudar selesai, hapus node tersebut
	tween.tween_callback(after_image.queue_free)
