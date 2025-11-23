extends CharacterBody2D

# Sinyal ini akan memberitahu level untuk membuat sebuah after-image.
signal create_after_image

# --- Variabel Gerakan ---
const SPEED = 100.0
const JUMP_VELOCITY = -220.0

# --- Variabel Dash ---
const DASH_SPEED = 400.0
const DASH_DURATION = 0.15

var can_dash = true
var is_dashing = false
var has_dash = true

# --- Variabel Status ---
var controls_enabled = true
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var was_on_floor = false

# --- Referensi Node Anak (@onready) ---
@onready var animated_sprite = $AnimatedSprite2D
@onready var coyote_timer = $CoyoteTimer
@onready var jump_buffer_timer = $JumpBufferTimer
@onready var dash_timer = $DashTimer
@onready var dash_orb = $DashOrb
@onready var after_image_timer = $AfterImageTimer


# ##############################################################################
# PROSES FISIKA UTAMA
# ##############################################################################

func _physics_process(delta):
	var on_floor = is_on_floor()

	# --- Logika Gerakan Normal (Berjalan, Lompat, Gravitasi) ---
	if not is_dashing:
		# Hanya proses input jika kontrol diaktifkan
		if controls_enabled:
			# 1. Terapkan gravitasi
			if not on_floor:
				velocity.y += gravity * delta

			# 2. Tangani input lompat (termasuk buffer)
			if Input.is_action_just_pressed("jump"):
				if on_floor or not coyote_timer.is_stopped():
					jump()
				else:
					jump_buffer_timer.start()

			# 3. Tangani gerakan kiri/kanan dan balikkan karakter/orb
			var direction = Input.get_axis("ui_left", "ui_right")
			if direction:
				velocity.x = direction * SPEED
				if direction < 0:
					animated_sprite.flip_h = true
					dash_orb.orbit_offset.x = abs(dash_orb.orbit_offset.x)
				else:
					animated_sprite.flip_h = false
					dash_orb.orbit_offset.x = -abs(dash_orb.orbit_offset.x)
			else:
				velocity.x = move_toward(velocity.x, 0, SPEED)

	# --- Logika Dash ---
	# Selalu periksa input dash, bahkan saat 'frozen'
	if Input.is_action_just_pressed("dash") and can_dash and not is_dashing and has_dash:
		start_dash()
	
	# --- Pindahkan Karakter ---
	move_and_slide()

	# --- Logika Pasca-Gerakan (Reset & Coyote Time) ---
	# Periksa jika baru saja mendarat
	if is_on_floor() and not was_on_floor:
		has_dash = true
		dash_orb.reset_dash()
		if not jump_buffer_timer.is_stopped():
			jump()

	# Periksa jika baru saja meninggalkan lantai untuk Coyote Time
	if was_on_floor and not is_on_floor() and not is_dashing:
		coyote_timer.start()

	# Simpan status lantai untuk frame berikutnya
	was_on_floor = is_on_floor()

	# Perbarui animasi visual
	update_animation()


# ##############################################################################
# FUNGSI-FUNGSI BANTUAN
# ##############################################################################

# --- Fungsi untuk Kontrol Eksternal ---
func freeze():
	controls_enabled = false
	velocity = Vector2.ZERO

func unfreeze():
	controls_enabled = true

# --- Fungsi Gerakan ---
func jump():
	velocity.y = JUMP_VELOCITY
	coyote_timer.stop()
	jump_buffer_timer.stop()

func start_dash():
	is_dashing = true
	has_dash = false
	velocity.y = 0
	
	var dash_direction = 1 if not animated_sprite.flip_h else -1
	velocity.x = dash_direction * DASH_SPEED
	
	dash_timer.start(DASH_DURATION)
	dash_orb.use_dash()
	after_image_timer.start() # Mulai membuat after-image

# --- Fungsi yang Terhubung ke Sinyal Timer ---
func _on_dash_timer_timeout():
	is_dashing = false
	velocity.x = move_toward(velocity.x, 0, DASH_SPEED)
	after_image_timer.stop() # Berhenti membuat after-image
	
	if is_on_floor():
		has_dash = true
		dash_orb.reset_dash()

func _on_after_image_timer_timeout():
	# Pancarkan sinyal dengan data yang dibutuhkan untuk membuat after-image
	emit_signal("create_after_image", animated_sprite.sprite_frames.get_frame_texture(animated_sprite.animation, animated_sprite.frame), global_position, animated_sprite.flip_h)

# --- Fungsi Animasi ---
func update_animation():
	if is_dashing:
		if animated_sprite.animation != "dash":
			animated_sprite.play("dash")
		return

	if not is_on_floor():
		if velocity.y < 0:
			if animated_sprite.animation != "jump":
				animated_sprite.play("jump")
		else:
			if animated_sprite.animation != "fall":
				animated_sprite.play("fall")
	else:
		if velocity.x != 0:
			if animated_sprite.animation != "walk":
				animated_sprite.play("walk")
		else:
			if animated_sprite.animation != "idle":
				animated_sprite.play("idle")
