extends Node2D

const SCREEN := Vector2(960, 540)
const GROUND_Y := 430.0
const GRAVITY := 1500.0
const SPEED := 280.0
const JUMP_FORCE := -590.0

const WORLD_NAMES := [
	"Изумрудный лес", "Пещеры лавы", "Ледяные пики", "Пустыня теней",
	"Затонувшее королевство", "Небесные острова", "Земли нежити", "Цитадель хаоса"
]
const WORLD_BOSSES := [
	"Корень-страж", "Лавовый голем", "Ледяной дракон", "Песчаный червь",
	"Кракен", "Грозовой феникс", "Король скелетов", "Повелитель хаоса"
]
const WORLD_SKIES := [
	Color("#17213f"), Color("#3d1c26"), Color("#172c4a"), Color("#49351f"),
	Color("#102e3b"), Color("#26305c"), Color("#201b32"), Color("#351b42")
]
const WORLD_GROUNDS := [
	Color("#354c37"), Color("#63352b"), Color("#547c91"), Color("#8b6636"),
	Color("#28545b"), Color("#68649b"), Color("#484052"), Color("#63335e")
]

var screen_mode := "main"
var selected_world := 0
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
var status_text := "Победи монстров и найди босса этого мира!"
var menu_layer: CanvasLayer
var game_controls: Control
var next_world_button: Button
var effects: Array[Dictionary] = []
var spell_index := 0
var attack_timer := 0.0
var death_timer := 0.0
var elapsed_time := 0.0
var camera_parallax := 0.0
var player_dead := false
const SPELL_NAMES := ["ОГОНЬ", "ЛЁД", "МОЛНИЯ"]
const SPELL_COLORS := [Color("#ffb52e"), Color("#78e7ff"), Color("#d6a0ff")]

func _ready() -> void:
	_build_interface()
	_show_main_menu()
	queue_redraw()

func _build_interface() -> void:
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(root)
	game_controls = root
	var left_controls := HBoxContainer.new()
	left_controls.anchor_left = 0.02
	left_controls.anchor_top = 1.0
	left_controls.anchor_bottom = 1.0
	left_controls.offset_top = -76
	left_controls.offset_bottom = -8
	left_controls.add_theme_constant_override("separation", 8)
	root.add_child(left_controls)
	_add_touch_button(left_controls, "◀", "move_left")
	_add_touch_button(left_controls, "▶", "move_right")
	var right_controls := HBoxContainer.new()
	right_controls.anchor_left = 1.0
	right_controls.anchor_right = 1.0
	right_controls.anchor_top = 1.0
	right_controls.anchor_bottom = 1.0
	right_controls.offset_left = -330
	right_controls.offset_top = -76
	right_controls.offset_bottom = -8
	right_controls.add_theme_constant_override("separation", 8)
	root.add_child(right_controls)
	_add_touch_button(right_controls, "ПРЫЖОК", "jump").custom_minimum_size = Vector2(94, 58)
	_add_touch_button(right_controls, "АТАКА", "cast_spell").custom_minimum_size = Vector2(94, 58)
	var change_button := Button.new()
	change_button.text = "МАГИЯ"
	change_button.custom_minimum_size = Vector2(94, 58)
	change_button.add_theme_font_size_override("font_size", 17)
	right_controls.add_child(change_button)
	change_button.pressed.connect(_cycle_spell)
	next_world_button = Button.new()
	next_world_button.text = "СЛЕДУЮЩИЙ МИР"
	next_world_button.custom_minimum_size = Vector2(260, 58)
	next_world_button.anchor_left = 0.5
	next_world_button.anchor_right = 0.5
	next_world_button.anchor_top = 1.0
	next_world_button.anchor_bottom = 1.0
	next_world_button.offset_left = -130
	next_world_button.offset_right = 130
	next_world_button.offset_top = -145
	next_world_button.offset_bottom = -87
	next_world_button.add_theme_font_size_override("font_size", 22)
	next_world_button.add_theme_color_override("font_color", Color("#fff1c2"))
	next_world_button.pressed.connect(_go_next_world)
	root.add_child(next_world_button)
	next_world_button.hide()
	game_controls.hide()

func _add_touch_button(parent: Control, caption: String, action: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(66, 58)
	button.add_theme_font_size_override("font_size", 17)
	button.modulate = Color(1, 1, 1, 0.92)
	parent.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	button.tree_exiting.connect(func(): Input.action_release(action))
	return button

func _make_menu_background(parent: Control) -> void:
	var bg := ColorRect.new()
	bg.color = Color("#10172d")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)

func _make_title(parent: Control, subtitle: String) -> void:
	var title := Label.new()
	title.text = "M A G I C"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("#f8d879"))
	parent.add_child(title)
	var sub := Label.new()
	sub.text = subtitle
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 19)
	sub.add_theme_color_override("font_color", Color("#c5d6ff"))
	parent.add_child(sub)

func _make_menu_button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(280, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color("#fff1c2"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _clear_menu() -> void:
	if menu_layer.get_child_count() > 1:
		for child in menu_layer.get_children():
			if child != game_controls:
				child.queue_free()

func _show_main_menu() -> void:
	screen_mode = "main"
	game_controls.hide()
	_clear_menu()
	var panel := VBoxContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 18)
	menu_layer.add_child(panel)
	_make_title(panel, "ПИКСЕЛЬНОЕ ПРИКЛЮЧЕНИЕ МАГА")
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 14
	panel.add_child(spacer)
	_make_menu_button(panel, "ИГРАТЬ", _show_world_select)
	_make_menu_button(panel, "ВЫБОР МИРА", _show_world_select)
	_make_menu_button(panel, "МАГАЗИН  —  СКОРО", func(): _show_message("Магазин появится в следующем обновлении."))
	_make_menu_button(panel, "НАСТРОЙКИ  —  СКОРО", func(): _show_message("Настройки появятся в следующем обновлении."))
	var footer := Label.new()
	footer.text = "8 МИРОВ  •  8 БОЛЬШИХ БОССОВ  •  МАГИЯ И ПРИКЛЮЧЕНИЯ"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_color_override("font_color", Color("#8fa5d8"))
	footer.add_theme_font_size_override("font_size", 14)
	panel.add_child(footer)
	queue_redraw()

func _show_message(message: String) -> void:
	_show_main_menu()
	status_text = message

func _show_world_select() -> void:
	screen_mode = "worlds"
	game_controls.hide()
	_clear_menu()
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 12)
	menu_layer.add_child(root)
	_make_title(root, "ВЫБЕРИ СВОЁ ПРИКЛЮЧЕНИЕ")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 9)
	root.add_child(grid)
	for i in range(WORLD_NAMES.size()):
		var world_button := Button.new()
		world_button.text = "%d. %s\nБосс: %s" % [i + 1, WORLD_NAMES[i], WORLD_BOSSES[i]]
		world_button.custom_minimum_size = Vector2(350, 58)
		world_button.add_theme_font_size_override("font_size", 16)
		world_button.add_theme_color_override("font_color", Color("#fff1c2"))
		world_button.pressed.connect(func(): _start_world(i))
		grid.add_child(world_button)
	_make_menu_button(root, "НАЗАД В МЕНЮ", _show_main_menu)
	queue_redraw()

func _start_world(index: int) -> void:
	selected_world = clampi(index, 0, WORLD_NAMES.size() - 1)
	screen_mode = "game"
	_clear_menu()
	game_controls.show()
	next_world_button.hide()
	_reset_level()
	status_text = "Мир: " + WORLD_NAMES[selected_world] + "  |  Цель: " + WORLD_BOSSES[selected_world]
	queue_redraw()

func _reset_level() -> void:
	next_world_button.hide()
	player_pos = Vector2(150, GROUND_Y - 52)
	player_vel = Vector2.ZERO
	hp = 5
	mana = 100.0
	fireballs.clear()
	effects.clear()
	enemies.clear()
	game_over = false
	player_dead = false
	death_timer = 0.0
	attack_timer = 0.0
	invulnerable = 1.0
	_spawn_slime(Vector2(640, GROUND_Y - 32))
	_spawn_slime(Vector2(810, GROUND_Y - 32))
	_spawn_slime(Vector2(500, GROUND_Y - 32))

func _go_next_world() -> void:
	next_world_button.hide()
	if selected_world < WORLD_NAMES.size() - 1:
		_start_world(selected_world + 1)
	else:
		_show_world_select()

func _spawn_slime(at: Vector2) -> void:
	enemies.append({"pos": at, "hp": 3, "speed": 48.0, "hit_flash": 0.0, "knockback": 0.0, "squash": 0.0})

func _physics_process(delta: float) -> void:
	elapsed_time += delta
	camera_parallax = lerpf(camera_parallax, player_pos.x * 0.12, delta * 2.0)
	if screen_mode != "game":
		queue_redraw()
		return
	if game_over:
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("cast_spell"):
			_reset_level()
		queue_redraw()
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	mana = minf(100.0, mana + 13.0 * delta)
	if player_dead:
		death_timer += delta
		if death_timer > 1.15:
			game_over = true
			status_text = "Маг пал в бою. Нажми ПРЫЖОК, чтобы попробовать снова."
		_update_effects(delta)
		queue_redraw()
		return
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
		_cast_spell()
	for projectile in fireballs:
		projectile.pos += projectile.velocity * delta
		projectile.life -= delta
	fireballs = fireballs.filter(func(f): return f.life > 0.0 and f.pos.x > -60 and f.pos.x < SCREEN.x + 60 and f.pos.y > -60 and f.pos.y < SCREEN.y + 60)
	for enemy in enemies:
		enemy.hit_flash = maxf(0.0, enemy.hit_flash - delta)
		enemy.squash = move_toward(enemy.squash, 0.0, delta * 3.0)
		if absf(enemy.knockback) > 4.0:
			enemy.pos.x += enemy.knockback * delta
			enemy.knockback = move_toward(enemy.knockback, 0.0, 620.0 * delta)
		else:
			var distance: float = player_pos.x - enemy.pos.x
			if absf(distance) > 24:
				enemy.pos.x += signf(distance) * enemy.speed * delta
		enemy.pos.x = clampf(enemy.pos.x, 35.0, SCREEN.x - 35.0)
		var distance_to_player: float = player_pos.x - enemy.pos.x
		if absf(distance_to_player) < 38 and absf(player_pos.y - enemy.pos.y) < 65 and invulnerable <= 0:
			hp -= 1
			invulnerable = 1.0
			player_vel.x = -signf(distance_to_player) * 230
			status_text = "Осторожно! Монстр наносит урон."
			_spawn_burst(player_pos + Vector2(0, -25), Color("#ff6688"), 9)
			if hp <= 0:
				player_dead = true
				death_timer = 0.0
				player_vel = Vector2.ZERO
				status_text = "Маг погибает..."
				_spawn_burst(player_pos + Vector2(0, -35), Color("#bca0ff"), 20)
	for projectile in fireballs:
		for enemy in enemies:
			if enemy.hp > 0 and projectile.pos.distance_to(enemy.pos + Vector2(0, -13)) < 42:
				enemy.hp -= projectile.damage
				enemy.hit_flash = 0.22
				enemy.squash = 0.8
				enemy.knockback = projectile.velocity.x * 0.48 + signf(projectile.velocity.x) * 150.0
				_spawn_burst(projectile.pos, projectile.color, 8)
				projectile.life = 0.0
				if enemy.hp <= 0:
					status_text = "Монстр побеждён!"
					_spawn_burst(enemy.pos + Vector2(0, -15), Color("#a5e65a"), 18)
					_spawn_burst(enemy.pos + Vector2(0, -15), projectile.color, 10)
				else:
					status_text = "Попадание! Монстр отброшен назад."
				break
	enemies = enemies.filter(func(e): return e.hp > 0)
	if enemies.is_empty() and not player_dead and not game_over:
		next_world_button.show()
		status_text = "Победа! Мир очищен. Переходи дальше!" if selected_world < WORLD_NAMES.size() - 1 else "Победа! Ты прошёл все миры!"
		if selected_world == WORLD_NAMES.size() - 1:
			next_world_button.text = "ВЫБРАТЬ МИРЫ"
	_update_effects(delta)
	queue_redraw()

func _update_effects(delta: float) -> void:
	for effect in effects:
		effect.time += delta
		effect.pos += effect.velocity * delta
		effect.velocity.y += 280.0 * delta
	effects = effects.filter(func(e): return e.time < e.duration)

func is_on_floor() -> bool:
	return player_pos.y >= GROUND_Y - 52

func _cycle_spell() -> void:
	spell_index = (spell_index + 1) % SPELL_NAMES.size()
	status_text = "Выбрана магия: " + SPELL_NAMES[spell_index]

func _cast_spell() -> void:
	if attack_cooldown > 0 or mana < [20.0, 26.0, 34.0][spell_index]:
		return
	var target: Dictionary = {}
	var best_distance := 100000.0
	for enemy in enemies:
		var dx: float = enemy.pos.x - player_pos.x
		if signf(dx) == float(facing) or absf(dx) < 60:
			var d: float = player_pos.distance_to(enemy.pos)
			if d < best_distance:
				best_distance = d
				target = enemy
	var origin := player_pos + Vector2(facing * 28, -43)
	var aim := Vector2(facing, -0.08)
	if not target.is_empty():
		aim = (target.pos + Vector2(0, -13) - origin).normalized()
	var costs := [20.0, 26.0, 34.0]
	var speeds := [540.0, 430.0, 760.0]
	var damages := [1, 2, 1]
	var colors := [Color("#ffb52e"), Color("#78e7ff"), Color("#d6a0ff")]
	var names := ["Огненный шар!", "Ледяной снаряд!", "Молния!"]
	mana -= costs[spell_index]
	attack_cooldown = 0.34 if spell_index == 0 else 0.48
	attack_timer = 0.24
	fireballs.append({"pos": origin, "velocity": aim * speeds[spell_index], "damage": damages[spell_index], "color": colors[spell_index], "type": spell_index, "life": 2.2})
	_spawn_burst(origin, colors[spell_index], 5)
	status_text = names[spell_index]

func _spawn_burst(at: Vector2, color: Color, amount: int) -> void:
	for i in range(amount):
		var angle := TAU * float(i) / float(amount) + randf_range(-0.2, 0.2)
		var speed := randf_range(55.0, 190.0)
		effects.append({"pos": at, "velocity": Vector2(cos(angle), sin(angle)) * speed, "color": color, "time": 0.0, "duration": randf_range(0.25, 0.58), "size": randf_range(2.0, 6.0)})

func _draw() -> void:
	var sky: Color = WORLD_SKIES[selected_world]
	var ground: Color = WORLD_GROUNDS[selected_world]
	draw_rect(Rect2(Vector2.ZERO, SCREEN), sky)
	# Несколько слоёв гор с разной скоростью создают параллакс.
	for layer in range(3):
		var parallax := camera_parallax * (0.12 + layer * 0.13)
		var tint := sky.lightened(0.10 + layer * 0.07)
		for i in range(9):
			var x := fposmod(float(i * 155) - parallax, 1250.0) - 120.0
			var h := 115.0 + float((i * 43 + layer * 31) % 95)
			draw_colored_polygon(PackedVector2Array([Vector2(x, 390), Vector2(x + 78, 390 - h), Vector2(x + 165, 390)]), tint)
	for i in range(6):
		var cx := fposmod(float(i * 210) - camera_parallax * 0.22 + elapsed_time * (5.0 + float(i % 3) * 2.0), 1160.0) - 100.0
		var cy := 80.0 + float((i * 47) % 110)
		var cloud := Color(0.78, 0.86, 1.0, 0.10)
		draw_circle(Vector2(cx, cy), 19, cloud)
		draw_circle(Vector2(cx + 18, cy + 3), 24, cloud)
		draw_circle(Vector2(cx + 40, cy), 17, cloud)
	for i in range(34):
		var sx := float((i * 137 + 41) % 950)
		var sy := float((i * 71 + 19) % 240)
		draw_circle(Vector2(sx, sy), 1.5 + float(i % 2), Color("#f8e6a0"))
	draw_rect(Rect2(0, GROUND_Y, SCREEN.x, 110), ground)
	draw_rect(Rect2(0, GROUND_Y, SCREEN.x, 12), ground.lightened(0.45))
	for i in range(40):
		var gx := fposmod(float(i * 42) - camera_parallax * 0.75, 1000.0)
		draw_rect(Rect2(Vector2(gx, GROUND_Y + 22 + (i % 3) * 18), Vector2(13, 5)), ground.lightened(0.12))
	if screen_mode != "game":
		draw_string(ThemeDB.fallback_font, Vector2(20, 510), "ВЫБЕРИ МИР И ОТПРАВЛЯЙСЯ НА ПОИСК ПРИКЛЮЧЕНИЙ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#d5def0"))
		return
	for enemy in enemies:
		_draw_slime(enemy)
	for projectile in fireballs:
		var p: Vector2 = projectile.pos
		var color: Color = projectile.color
		var radius := 10.0 if projectile.type == 0 else (12.0 if projectile.type == 1 else 7.0)
		draw_circle(p, radius + 7.0, Color(color.r, color.g, color.b, 0.18))
		draw_circle(p, radius, color)
		draw_circle(p - Vector2(3, 3), radius * 0.48, Color.WHITE)
		if projectile.type == 2:
			draw_line(p - projectile.velocity.normalized() * 18, p, color.lightened(0.4), 4.0, true)
	for effect in effects:
		var fade: float = 1.0 - effect.time / effect.duration
		draw_circle(effect.pos, float(effect.size) * fade, Color(effect.color.r, effect.color.g, effect.color.b, fade))
	var death_progress := clampf(death_timer / 1.15, 0.0, 1.0) if player_dead else 0.0
	var player_draw_pos := player_pos
	if player_dead:
		player_draw_pos.y -= sin(death_progress * PI) * 18.0
	_draw_wizard(player_draw_pos, facing, invulnerable > 0, attack_timer, death_progress)
	draw_rect(Rect2(18, 16, 275, 76), Color("#10182c", 0.88))
	draw_string(ThemeDB.fallback_font, Vector2(32, 42), "MAGIC  •  " + WORLD_NAMES[selected_world], HORIZONTAL_ALIGNMENT_LEFT, 260, 17, Color("#f8e6a0"))
	draw_string(ThemeDB.fallback_font, Vector2(32, 68), "ЖИЗНЬ", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	for i in range(5):
		draw_rect(Rect2(91 + i * 23, 55, 17, 15), Color("#e34d63") if i < hp else Color("#553b50"))
	draw_string(ThemeDB.fallback_font, Vector2(32, 86), "МАНА", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#9bdcff"))
	draw_rect(Rect2(91, 76, 174, 9), Color("#293858"))
	draw_rect(Rect2(91, 76, 174 * mana / 100.0, 9), Color("#55b9ed"))
	draw_string(ThemeDB.fallback_font, Vector2(320, 38), status_text, HORIZONTAL_ALIGNMENT_LEFT, 570, 15, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(320, 63), "МАГИЯ: " + SPELL_NAMES[spell_index] + "  [Q]", HORIZONTAL_ALIGNMENT_LEFT, 300, 14, SPELL_COLORS[spell_index])
	if enemies.is_empty() and not game_over and not player_dead:
		draw_string(ThemeDB.fallback_font, Vector2(330, 100), "Победа! Нажми «СЛЕДУЮЩИЙ МИР».", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ffe28a"))
	if game_over:
		draw_rect(Rect2(230, 190, 500, 140), Color("#10182c", 0.95))
		draw_string(ThemeDB.fallback_font, Vector2(340, 245), "ИГРА ОКОНЧЕНА", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#ff8b8b"))
		draw_string(ThemeDB.fallback_font, Vector2(300, 285), "Нажми ПРЫЖОК для повтора", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(18, 518), "A/D или ◀ ▶ — движение     ПРОБЕЛ — прыжок     F — атака     Q — смена магии", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#d5def0"))

func _draw_wizard(p: Vector2, dir: int, flashing: bool, attacking: float = 0.0, dying: float = 0.0) -> void:
	var alpha := 1.0 - dying * 0.8
	var bob := sin(elapsed_time * 10.0) * 2.0 if absf(player_vel.x) > 5.0 and not is_on_floor() else sin(elapsed_time * 3.0) * 1.2
	var base := p + Vector2(0, bob)
	var skin := Color("#fff4df") if flashing else Color("#e9b995")
	var robe := Color("#526fd1")
	draw_colored_polygon(PackedVector2Array([base + Vector2(-17, -35), base + Vector2(17, -35), base + Vector2(23, -5), base + Vector2(-23, -5)]), Color(0.15, 0.20, 0.43, alpha))
	draw_colored_polygon(PackedVector2Array([base + Vector2(-15, -37), base + Vector2(15, -37), base + Vector2(17, -7), base + Vector2(-18, -7)]), Color(robe.r, robe.g, robe.b, alpha))
	draw_line(base + Vector2(-14, -10), base + Vector2(14, -10), Color(0.96, 0.83, 0.46, alpha), 3.0)
	draw_rect(Rect2(base + Vector2(-14, -5), Vector2(11, 8)), Color(0.22, 0.17, 0.28, alpha))
	draw_rect(Rect2(base + Vector2(4, -5), Vector2(12, 8)), Color(0.22, 0.17, 0.28, alpha))
	draw_rect(Rect2(base + Vector2(-12, -57), Vector2(24, 23)), Color(skin.r, skin.g, skin.b, alpha))
	draw_rect(Rect2(base + Vector2(-14, -59), Vector2(28, 8)), Color(0.29, 0.19, 0.12, alpha))
	draw_rect(Rect2(base + Vector2(dir * 3, -48), Vector2(4, 5)), Color(0.14, 0.13, 0.24, alpha))
	draw_rect(Rect2(base + Vector2(dir * 4, -48), Vector2(2, 2)), Color(1, 1, 1, alpha))
	draw_line(base + Vector2(-7, -39), base + Vector2(5, -39), Color(0.62, 0.32, 0.39, alpha), 2.0)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-19, -58), base + Vector2(-7, -84), base + Vector2(10, -85), base + Vector2(19, -58)]), Color(0.36, 0.29, 0.65, alpha))
	draw_rect(Rect2(base + Vector2(-22, -61), Vector2(44, 7)), Color(0.21, 0.17, 0.44, alpha))
	draw_rect(Rect2(base + Vector2(-5, -72), Vector2(10, 4)), Color(0.96, 0.84, 0.42, alpha))
	var attack_pose := attacking > 0.0
	var hand := base + Vector2(dir * (24 if attack_pose else 19), -31 - (10 if attack_pose else 0))
	var staff_end := hand + Vector2(dir * (14 if attack_pose else 3), -24)
	draw_line(base + Vector2(dir * 9, -29), hand, Color(0.86, 0.68, 0.57, alpha), 7.0, true)
	draw_line(hand, staff_end, Color(0.55, 0.38, 0.24, alpha), 5.0, true)
	draw_circle(staff_end, 8.0 + (3.0 if attack_pose else 0.0), Color(SPELL_COLORS[spell_index].r, SPELL_COLORS[spell_index].g, SPELL_COLORS[spell_index].b, alpha))
	draw_circle(staff_end, 3.5, Color(1, 0.97, 0.85, alpha))
	if attack_pose:
		draw_arc(staff_end, 25.0, -1.2, 1.2, 20, Color(SPELL_COLORS[spell_index].r, SPELL_COLORS[spell_index].g, SPELL_COLORS[spell_index].b, alpha), 3.0, true)

func _draw_slime(enemy: Dictionary) -> void:
	var p: Vector2 = enemy.pos
	var squash: float = float(enemy.squash)
	var body := Color("#ffffff") if enemy.hit_flash > 0 else Color("#a5e65a")
	var scale_y := 1.0 - squash * 0.25
	draw_circle(p + Vector2(0, -12), 24.0, Color("#314b35", 0.35))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-25, -5), p + Vector2(-22, -23 * scale_y), p + Vector2(-10, -31 * scale_y), p + Vector2(12, -30 * scale_y), p + Vector2(23, -19 * scale_y), p + Vector2(25, -5)]), body)
	draw_arc(p + Vector2(0, -14), 20.0, PI, TAU, 24, Color("#d8ff9b"), 3.0, true)
	draw_circle(p + Vector2(-9, -18), 3.5, Color("#243344"))
	draw_circle(p + Vector2(9, -18), 3.5, Color("#243344"))
	draw_circle(p + Vector2(-8, -19), 1.2, Color.WHITE)
	draw_circle(p + Vector2(10, -19), 1.2, Color.WHITE)
	draw_line(p + Vector2(-6, -8), p + Vector2(6, -8), Color("#416b39"), 2.0)
	draw_rect(Rect2(p + Vector2(-14, -39), Vector2(28, 4)), Color("#26364a"))
	draw_rect(Rect2(p + Vector2(-14, -39), Vector2(28.0 * float(enemy.hp) / 3.0, 4)), Color("#ed6471"))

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
		elif event.keycode == KEY_Q:
			_cycle_spell()
	if event is InputEventKey and not event.pressed:
		if event.keycode == KEY_A or event.keycode == KEY_LEFT:
			Input.action_release("move_left")
		elif event.keycode == KEY_D or event.keycode == KEY_RIGHT:
			Input.action_release("move_right")
		elif event.keycode == KEY_SPACE or event.keycode == KEY_W or event.keycode == KEY_UP:
			Input.action_release("jump")
		elif event.keycode == KEY_F or event.keycode == KEY_J:
			Input.action_release("cast_spell")
