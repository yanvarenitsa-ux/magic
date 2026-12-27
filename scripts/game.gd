extends Node2D

const SCREEN := Vector2(960, 540)
const GROUND_Y := 430.0
const GRAVITY := 1500.0
const SPEED := 280.0
const JUMP_FORCE := -590.0

var player_pos := Vector2(150, GROUND_Y - 52)
var player_vel := Vector2.ZERO
var facing := 1
var hp := 5
var mana := 100.0
var fireballs: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var game_over := false
var attack_cooldown := 0.0
var invulnerable := 0.0
var status_text := "Победи слизня и приготовься к большому приключению!"

func _ready() -> void:
	_setup_touch_controls()
	_spawn_slime(Vector2(640, GROUND_Y - 32))
	_spawn_slime(Vector2(810, GROUND_Y - 32))
	queue_redraw()

func _setup_touch_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := HBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.position = Vector2(18, -82)
	panel.add_theme_constant_override("separation", 10)
	layer.add_child(panel)
	_add_touch_button(panel, "◀", "move_left")
	_add_touch_button(panel, "▶", "move_right")
	var jump := _add_touch_button(panel, "ПРЫЖОК", "jump")
	jump.custom_minimum_size = Vector2(112, 58)
	var cast := _add_touch_button(panel, "ОГОНЬ", "cast_spell")
	cast.custom_minimum_size = Vector2(112, 58)

func _add_touch_button(parent: Control, caption: String, action: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(64, 58)
	button.add_theme_font_size_override("font_size", 18)
	button.modulate = Color(1, 1, 1, 0.88)
	parent.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	button.tree_exiting.connect(func(): Input.action_release(action))
	return button

func _spawn_slime(at: Vector2) -> void:
	enemies.append({"pos": at, "hp": 3, "speed": 48.0, "dir": -1, "size": 1.0, "hit_flash": 0.0})

func _physics_process(delta: float) -> void:
	if game_over:
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("cast_spell"):
			_restart()
		return

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	mana = minf(100.0, mana + 13.0 * delta)

	var move := Input.get_axis("move_left", "move_right")
	if move != 0:
		facing = signi(move)
	player_vel.x = move * SPEED
	if Input.is_action_just_pressed("jump") and is_on_floor():
		player_vel.y = JUMP_FORCE
	player_vel.y += GRAVITY * delta
	player_pos += player_vel * delta
	player_pos.x = clampf(player_pos.x, 30.0, SCREEN.x - 30.0)
	if player_pos.y >= GROUND_Y - 52:
		player_pos.y = GROUND_Y - 52
		player_vel.y = 0

	if Input.is_action_just_pressed("cast_spell"):
		_cast_fireball()

	for fireball in fireballs:
		fireball.pos += Vector2(fireball.dir * 520.0 * delta, 0)
	fireballs = fireballs.filter(func(f): return f.pos.x > -30 and f.pos.x < SCREEN.x + 30)

	for enemy in enemies:
		enemy.hit_flash = maxf(0.0, enemy.hit_flash - delta)
		var distance: float = player_pos.x - enemy.pos.x
		if absf(distance) > 24:
			enemy.pos.x += signf(distance) * enemy.speed * delta
		if absf(distance) < 38 and absf(player_pos.y - enemy.pos.y) < 65 and invulnerable <= 0:
			hp -= 1
			invulnerable = 1.0
			player_vel.x = -signf(distance) * 230
			status_text = "Осторожно! Слизень наносит урон."
			if hp <= 0:
				game_over = true
				status_text = "Маг пал в бою. Нажми ПРЫЖОК, чтобы попробовать снова."

	for fireball in fireballs:
		for enemy in enemies:
			if enemy.hp > 0 and fireball.pos.distance_to(enemy.pos) < 38:
				enemy.hp -= 1
				enemy.hit_flash = 0.15
				fireball.pos.x = SCREEN.x + 100
				if enemy.hp <= 0:
					status_text = "Отлично! Монстр побеждён."
				break
	enemies = enemies.filter(func(e): return e.hp > 0)
	queue_redraw()

func is_on_floor() -> bool:
	return player_pos.y >= GROUND_Y - 52

func _cast_fireball() -> void:
	if attack_cooldown > 0 or mana < 20:
		return
	mana -= 20
	attack_cooldown = 0.32
	fireballs.append({"pos": player_pos + Vector2(facing * 28, -29), "dir": facing})
	status_text = "Огненный шар! Попади в монстра."

func _restart() -> void:
	player_pos = Vector2(150, GROUND_Y - 52)
	player_vel = Vector2.ZERO
	hp = 5
	mana = 100
	fireballs.clear()
	enemies.clear()
	_spawn_slime(Vector2(640, GROUND_Y - 32))
	_spawn_slime(Vector2(810, GROUND_Y - 32))
	game_over = false
	invulnerable = 1.0
	status_text = "Снова в бой, маг!"

func _draw() -> void:
	# Pixel-art twilight sky and distant mountains
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color("#17213f"))
	for i in range(13):
		var x := float(i * 86)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 30, 390), Vector2(x + 38, 250 + (i % 3) * 28), Vector2(x + 108, 390)]), Color("#28365b"))
	for i in range(34):
		var sx := float((i * 137 + 41) % 950)
		var sy := float((i * 71 + 19) % 240)
		draw_rect(Rect2(Vector2(sx, sy), Vector2(3, 3)), Color("#f8e6a0"))
	# Ground
	draw_rect(Rect2(0, GROUND_Y, SCREEN.x, 110), Color("#354c37"))
	draw_rect(Rect2(0, GROUND_Y, SCREEN.x, 12), Color("#79a34c"))
	for i in range(40):
		draw_rect(Rect2(Vector2(i * 25, GROUND_Y + 22 + (i % 3) * 18), Vector2(13, 5)), Color("#496846"))
	# Player wizard
	_draw_wizard(player_pos, facing, invulnerable > 0)
	# Slimes
	for enemy in enemies:
		_draw_slime(enemy)
	# Fireballs
	for fireball in fireballs:
		var p: Vector2 = fireball.pos
		draw_rect(Rect2(p + Vector2(-9, -9), Vector2(18, 18)), Color("#ffb52e"))
		draw_rect(Rect2(p + Vector2(-5, -5), Vector2(10, 10)), Color("#fff1a1"))
		draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 4)), Color.WHITE)
	# HUD
	draw_rect(Rect2(18, 16, 275, 76), Color("#10182c", 0.88))
	draw_string(ThemeDB.fallback_font, Vector2(32, 42), "MAGIC  •  УРОВЕНЬ 1", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f8e6a0"))
	draw_string(ThemeDB.fallback_font, Vector2(32, 68), "ЖИЗНЬ", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	for i in range(5):
		draw_rect(Rect2(91 + i * 23, 55, 17, 15), Color("#e34d63") if i < hp else Color("#553b50"))
	draw_string(ThemeDB.fallback_font, Vector2(32, 86), "МАНА", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#9bdcff"))
	draw_rect(Rect2(91, 76, 174, 9), Color("#293858"))
	draw_rect(Rect2(91, 76, 174 * mana / 100.0, 9), Color("#55b9ed"))
	draw_string(ThemeDB.fallback_font, Vector2(320, 38), status_text, HORIZONTAL_ALIGNMENT_LEFT, 570, 16, Color.WHITE)
	if enemies.is_empty() and not game_over:
		draw_string(ThemeDB.fallback_font, Vector2(330, 100), "Победа! Все монстры побеждены!", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ffe28a"))
	if game_over:
		draw_rect(Rect2(230, 190, 500, 140), Color("#10182c", 0.95))
		draw_string(ThemeDB.fallback_font, Vector2(340, 245), "ИГРА ОКОНЧЕНА", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#ff8b8b"))
		draw_string(ThemeDB.fallback_font, Vector2(300, 285), "Нажми ПРЫЖОК для повтора", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(18, 518), "A/D или ◀ ▶ — движение     ПРОБЕЛ — прыжок     F — огненный шар", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#d5def0"))

func _draw_wizard(p: Vector2, dir: int, flashing: bool) -> void:
	var c := Color("#ffffff") if flashing else Color("#e9d8bd")
	# robe and boots
	draw_rect(Rect2(p + Vector2(-17, -34), Vector2(34, 32)), Color("#3d64b5"))
	draw_rect(Rect2(p + Vector2(-15, -5), Vector2(12, 8)), Color("#352a42"))
	draw_rect(Rect2(p + Vector2(4, -5), Vector2(13, 8)), Color("#352a42"))
	# face
	draw_rect(Rect2(p + Vector2(-12, -55), Vector2(24, 22)), c)
	draw_rect(Rect2(p + Vector2(dir * 3, -47), Vector2(4, 4)), Color("#25243b"))
	# hat
	draw_rect(Rect2(p + Vector2(-19, -61), Vector2(38, 7)), Color("#493a86"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -61), p + Vector2(-5, -84), p + Vector2(13, -61)]), Color("#6752b5"))
	draw_rect(Rect2(p + Vector2(-6, -67), Vector2(9, 4)), Color("#f6d66b"))
	# staff
	var sx := p.x + dir * 24
	draw_rect(Rect2(Vector2(sx, p.y - 47), Vector2(5, 48)), Color("#8b603d"))
	draw_rect(Rect2(Vector2(sx - 3, p.y - 53), Vector2(11, 11)), Color("#62d9ff"))
	draw_rect(Rect2(Vector2(sx, p.y - 51), Vector2(4, 7)), Color("#e9fbff"))

func _draw_slime(enemy: Dictionary) -> void:
	var p: Vector2 = enemy.pos
	var body := Color("#a5e65a") if enemy.hit_flash <= 0 else Color.WHITE
	draw_rect(Rect2(p + Vector2(-24, -18), Vector2(48, 18)), body)
	draw_rect(Rect2(p + Vector2(-18, -28), Vector2(36, 12)), body)
	draw_rect(Rect2(p + Vector2(-12, -17), Vector2(5, 6)), Color("#243344"))
	draw_rect(Rect2(p + Vector2(7, -17), Vector2(5, 6)), Color("#243344"))
	draw_rect(Rect2(p + Vector2(-13, -34), Vector2(26, 4)), Color("#26364a"))
	draw_rect(Rect2(p + Vector2(-13, -34), Vector2(26.0 * float(enemy.hp) / 3.0, 4)), Color("#ed6471"))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_A or event.keycode == KEY_LEFT:
			Input.action_press("move_left")
		elif event.keycode == KEY_D or event.keycode == KEY_RIGHT:
			Input.action_press("move_right")
		elif event.keycode == KEY_SPACE or event.keycode == KEY_W or event.keycode == KEY_UP:
			Input.action_press("jump")
		elif event.keycode == KEY_F or event.keycode == KEY_J:
			Input.action_press("cast_spell")
	if event is InputEventKey and not event.pressed:
		if event.keycode == KEY_A or event.keycode == KEY_LEFT:
			Input.action_release("move_left")
		elif event.keycode == KEY_D or event.keycode == KEY_RIGHT:
			Input.action_release("move_right")
		elif event.keycode == KEY_SPACE or event.keycode == KEY_W or event.keycode == KEY_UP:
			Input.action_release("jump")
		elif event.keycode == KEY_F or event.keycode == KEY_J:
			Input.action_release("cast_spell")
